import SwiftUI

/// Root navigation: four tabs, each with its own NavigationStack, plus the shared modal flows.
struct RootView: View {
    @Binding var appearance: SettingsAppearance
    @State private var router = AppRouter()
    @State private var store = PlanStore()
    @Environment(CloudSession.self) private var cloud
    @AppStorage("didFinishOnboarding") private var didFinishOnboarding = false

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.tab) {
            Tab("Hoje", systemImage: "figure.rower", value: AppTab.today) {
                NavigationStack(path: $router.todayPath) {
                    TodayView(
                        content: store.todayContent,
                        onStartWorkout: { router.startWorkoutFlow(free: false) },
                        onFreeWorkout: { router.startWorkoutFlow(free: true) },
                        onOpenSession: { router.push(.sessionDetail(store.todaySessionID ?? SessionDetailDate.todayID)) },
                        onOpenWorkout: { router.push(.workoutDetail(WorkoutDetailData.todayID)) },
                        onCreatePlan: { router.present(.createPlanCatalog) },
                        onResumeInterrupted: { router.resumeInterruptedWorkout($0) })
                    .navigationDestination(for: AppRoute.self) { destination($0) }
                }
            }
            Tab("Plano", systemImage: "calendar", value: AppTab.plan) {
                NavigationStack(path: $router.planPath) {
                    PlanView(
                        state: store.planState,
                        onEditPlan: { router.push(.planEditor) },
                        onChangeDays: { router.present(.changeDays) },
                        onEndPlan: { store.endPlan() },
                        onClosedPlans: { router.push(.closedPlans) },
                        onOpenReference: { router.present(.referencePace) },
                        onOpenSession: { router.push(.sessionDetail($0)) },
                        onCreatePlan: { router.present(.createPlanCatalog) })
                    .navigationDestination(for: AppRoute.self) { destination($0) }
                }
            }
            Tab("Progresso", systemImage: "chart.line.uptrend.xyaxis", value: AppTab.progress) {
                NavigationStack(path: $router.progressPath) {
                    ProgressTabView(
                        onOpenPersonalBest: { router.push(.personalBest($0)) },
                        onSeeAllWorkouts: { router.push(.workoutHistory) })
                    .navigationDestination(for: AppRoute.self) { destination($0) }
                }
            }
            Tab("Ajustes", systemImage: "gearshape", value: AppTab.settings) {
                NavigationStack(path: $router.settingsPath) {
                    SettingsView(appearance: $appearance,
                                 onOpen: { open(setting: $0) })
                    .navigationDestination(for: AppRoute.self) { destination($0) }
                }
            }
        }
        .task { await store.attach(cloud.store) }
        .sheet(item: $router.sheet, onDismiss: { store.clearTransient() }) { sheetContent($0) }
        .environment(store)
        .fullScreenCover(isPresented: $router.showWorkout) {
            WorkoutView(model: router.workout).preferredColorScheme(.dark)
        }
        .fullScreenCover(isPresented: .init(get: { !didFinishOnboarding }, set: { _ in })) {
            OnboardingView(onFinish: {
                didFinishOnboarding = true
                router.chain { router.present(.createPlanCatalog) }
            })
        }
    }

    // MARK: Push destinations

    @ViewBuilder private func destination(_ route: AppRoute) -> some View {
        switch route {
        case .sessionDetail(let id):
            SessionDetailView(
                date: store.detail(for: id) ?? .mock(for: id),
                onStart: { router.startWorkoutFlow(free: false) },
                onViewWorkout: { router.push(.workoutDetail(WorkoutDetailData.todayID)) },
                onReschedule: { store.reschedulingSessionID = id; router.present(.reschedule) },
                onEdit: { store.editingSessionID = id; router.present(.sessionEditor) },
                onSkip: { store.skip(id); router.pop() },
                onRemove: { store.remove(id); router.pop() })
        case .workoutDetail(let id):
            WorkoutDetailView(data: .mock(for: id))
        case .workoutHistory:
            WorkoutHistoryView(onSelect: { router.push(.workoutDetail($0.id)) })
        case .personalBest(let distance):
            PersonalBestDetailView(
                title: distance.rawValue,
                state: .withHistory(current: PersonalBestDetailMock.current, previous: PersonalBestDetailMock.previous),
                onOpenWorkout: { router.push(.workoutDetail($0.id)) })
        case .closedPlans:
            ClosedPlansView(state: .ready(store.closedPlans))
        case .planEditor:
            PlanEditorView(
                viewModel: store.planEditorModel(),
                onEditSession: { _ in router.present(.sessionEditor) },
                onSaved: { router.pop() })
        case .settings(let setting):
            settingsDestination(setting)
        }
    }

    @ViewBuilder private func settingsDestination(_ setting: SettingsDestination) -> some View {
        switch setting {
        case .profileZones: ProfileHRZonesView()
        case .rower: RowerView()
        case .voiceCues: VoiceCuesView()
        case .calendar: CalendarScheduleView()
        case .backup, .exportImport: BackupView()
        case .watch: WatchPairingView()
        case .referencePace, .healthPermissions: EmptyView() // handled in `open(setting:)`
        }
    }

    private func open(setting: SettingsDestination) {
        switch setting {
        case .referencePace: router.present(.referencePace)
        case .healthPermissions:
            if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
        default: router.push(.settings(setting))
        }
    }

    // MARK: Sheets

    @ViewBuilder private func sheetContent(_ sheet: AppSheet) -> some View {
        switch sheet {
        case .workoutPrep(let free):
            WorkoutPrepView(
                viewModel: WorkoutPrepViewModel(session: free ? nil : .mock, rower: .connected, watch: .connected(bpm: 62)),
                onStart: { router.beginWorkout(free: free) },
                onCancel: { router.dismissSheet() })
            .presentationDetents([.large])
        case .reschedule:
            rescheduleSheet()
        case .changeDays:
            PlanActionsChangeDaysView(onClose: { router.dismissSheet() })
                .environment(store)
        case .sessionEditor:
            SessionEditorView(viewModel: editorModel())
        case .referencePace:
            ReferencePaceView(viewModel: referencePaceModel())
        case .createPlanCatalog:
            CreatePlanCatalogView(
                hasPlanActive: store.plan != nil,
                paceReferenceSeconds: store.referencePaceSeconds,
                onCreate: { vm in
                    guard let template = vm.template else { return }
                    store.createCatalogPlan(template: template, weekdays: vm.days, date: vm.date,
                                            referenceSeconds: vm.paceEffective, startsWithTest: vm.startsWithSessionTest)
                },
                onClose: { router.dismissSheet() },
                onFinish: { router.dismissSheet(); router.tab = .plan })
        case .createPlanCustom:
            CreatePlanCustomView(
                hasPlanActive: store.plan != nil,
                paceReferenceSeconds: store.referencePaceSeconds,
                onCreate: { vm in
                    store.createCustomPlan(name: vm.name, goal: vm.goal, start: vm.start, weeks: vm.weeks,
                                           referenceSeconds: vm.paceReferenceSeconds, includeTest: vm.testActive)
                },
                onClose: { router.dismissSheet() },
                onFinish: { router.dismissSheet(); router.tab = .plan },
                onEditSession: { _ in router.chain { router.present(.sessionEditor) } })
        case .workoutSummary:
            WorkoutSummaryView(
                onDone: { router.dismissSheet() },
                onUpdateReferencePace: { router.chain { router.present(.referencePace) } })
        }
    }

    @ViewBuilder private func rescheduleSheet() -> some View {
        let id = store.reschedulingSessionID
        if let id, let session = store.rescheduleSession(for: id) {
            RescheduleSessionView(
                session: session,
                busy: store.busyDays(excluding: id),
                onMove: { store.move(id, to: $0); router.dismissSheet() },
                onSkip: { store.skip(id); router.dismissSheet() },
                onCancel: { router.dismissSheet() })
        } else {
            RescheduleSessionView(
                onMove: { _ in router.dismissSheet() },
                onSkip: { router.dismissSheet() },
                onCancel: { router.dismissSheet() })
        }
    }

    private func editorModel() -> SessionEditorViewModel {
        let id = store.editingSessionID
        let vm = id.flatMap { store.editorDraft(for: $0) }.map { SessionEditorViewModel(draft: $0) } ?? .mock
        vm.onClose = { router.dismissSheet() }
        vm.onSave = { draft in
            if let id { store.apply(draft, to: id) }
            router.dismissSheet()
        }
        return vm
    }

    private func referencePaceModel() -> ReferencePaceViewModel {
        let vm = ReferencePaceViewModel(current: .mock, history: .mock)
        vm.onClose = { router.dismissSheet() }
        vm.onScheduleTest = { router.dismissSheet() }
        return vm
    }
}

#Preview("Dark") {
    RootView(appearance: .constant(.dark)).environment(CloudSession()).preferredColorScheme(.dark)
}
#Preview("Light") {
    RootView(appearance: .constant(.light)).environment(CloudSession()).preferredColorScheme(.light)
}
