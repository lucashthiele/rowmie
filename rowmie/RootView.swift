import SwiftUI

/// Root navigation: four tabs, each with its own NavigationStack, plus the shared modal flows.
struct RootView: View {
    @State private var router = AppRouter()
    @State private var store = PlanStore()
    @State private var workouts = WorkoutStore()
    @Environment(CloudSession.self) private var cloud
    @Environment(AthleteStore.self) private var athlete

    var body: some View {
        @Bindable var router = router
        @Bindable var athlete = athlete
        TabView(selection: $router.tab) {
            Tab("Today", systemImage: "figure.rower", value: AppTab.today) {
                NavigationStack(path: $router.todayPath) {
                    if !store.isLoaded { TodaySkeleton() } else if store.loadFailed {
                        LoadFailedView(title: String(localized: "Today"), onRetry: retryLoading,
                                       onFreeWorkout: { router.startWorkoutFlow(free: true) })
                    } else {
                    TodayView(
                        content: todayContent(),
                        onStartWorkout: { router.startWorkoutFlow(free: false) },
                        onFreeWorkout: { router.startWorkoutFlow(free: true) },
                        onOpenSession: { router.push(.sessionDetail(store.todaySessionID ?? SessionDetailDate.todayID)) },
                        onOpenWorkout: { if let id = workouts.records.first?.id { router.push(.workoutDetail(id)) } },
                        onCreatePlan: { router.present(.createPlanCatalog) },
                        onResumeInterrupted: { _ in resumeInterrupted() },
                        onEndInterrupted: { endInterrupted() })
                    .navigationDestination(for: AppRoute.self) { destination($0) }
                    }
                }
            }
            Tab("Plan", systemImage: "calendar", value: AppTab.plan) {
                NavigationStack(path: $router.planPath) {
                    if !(store.isLoaded && athlete.isLoaded) { PlanSkeleton() } else if store.loadFailed || athlete.loadFailed {
                        LoadFailedView(title: String(localized: "Plan"), onRetry: retryLoading)
                    } else {
                    PlanView(
                        state: athlete.applyingReference(to: store.planState),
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
            }
            Tab("Progress", systemImage: "chart.line.uptrend.xyaxis", value: AppTab.progress) {
                NavigationStack(path: $router.progressPath) {
                    if !(store.isLoaded && workouts.isLoaded) { ProgressSkeleton() } else if store.loadFailed || workouts.loadFailed {
                        LoadFailedView(title: String(localized: "Progress"), onRetry: retryLoading)
                    } else {
                    ProgressTabView(
                        viewModel: ProgressTabViewModel(state: workouts.progressState(plan: store.sessions)),
                        onOpenPersonalBest: { router.push(.personalBest($0)) },
                        onSeeAllWorkouts: { router.push(.workoutHistory) })
                    .id(workouts.revision)
                    .navigationDestination(for: AppRoute.self) { destination($0) }
                    }
                }
            }
            Tab("Settings", systemImage: "gearshape", value: AppTab.settings) {
                NavigationStack(path: $router.settingsPath) {
                    if !athlete.isLoaded { SettingsSkeleton() } else if athlete.loadFailed {
                        LoadFailedView(title: String(localized: "Settings"), onRetry: retryLoading)
                    } else {
                    SettingsView(state: athlete.settingsState(), appearance: $athlete.appearance, weightUnit: $athlete.weightUnit,
                                 onOpen: { open(setting: $0) })
                    .navigationDestination(for: AppRoute.self) { destination($0) }
                    }
                }
            }
        }
        .task(id: cloud.mode == .connecting) {
            // Wait for sign-in (or the local fallback) to decide which store backs the app.
            guard cloud.mode != .connecting else { return }
            wireWorkoutFlow()
            // Load the three stores concurrently so the skeletons are shown for one round trip, not three.
            async let plan: Void = store.attach(cloud.store)
            async let profile: Void = athlete.attach(cloud.store)
            async let history: Void = workouts.attach(cloud.store)
            _ = await (plan, profile, history)
        }
        .sheet(item: $router.sheet, onDismiss: { store.clearTransient() }) { sheetContent($0) }
        .environment(store)
        .environment(workouts)
        .fullScreenCover(isPresented: $router.showWorkout) {
            WorkoutView(model: router.workout).preferredColorScheme(.dark)
        }
        .fullScreenCover(isPresented: .init(get: { athlete.isLoaded && !athlete.loadFailed && !athlete.didFinishOnboarding }, set: { _ in })) {
            OnboardingView(onFinish: {
                router.chain { router.present(.createPlanCatalog) }
            })
        }
    }

    /// Reads again only what failed: the other stores may still have changes waiting to be written.
    private func retryLoading() {
        if store.loadFailed { Task { await store.attach(cloud.store) } }
        if athlete.loadFailed { Task { await athlete.attach(cloud.store) } }
        if workouts.loadFailed || workouts.checkpointLoadFailed { Task { await workouts.attach(cloud.store) } }
    }

    // MARK: Workouts

    private func todayContent() -> TodayContent {
        var c = store.todayContent
        c.interrupted = workouts.interrupted?.interruptedInfo
        return c
    }

    /// Connects the Workout flow (router) to the stores. Runs before any Workout can start.
    private func wireWorkoutFlow() {
        router.saveCheckpoint = { workouts.saveCheckpoint($0) }
        router.finishWorkout = { vm in
            let saved = workouts.add(WorkoutRecord.make(from: vm, sessionID: vm.sessionID, sessionName: vm.sessionName))
            if let sid = saved.sessionID { store.completeSession(sid, partial: saved.status == .partial) }
            return saved.id
        }
    }

    private func resumeInterrupted() {
        guard let checkpoint = workouts.interrupted else { return }
        workouts.markResumed()
        router.resumeWorkout(from: checkpoint)
    }

    private func endInterrupted() {
        guard let checkpoint = workouts.interrupted else { return }
        let vm = WorkoutViewModel.resumed(from: checkpoint)
        if let id = router.finishWorkout(vm) { router.presentSummary(recordID: id) }
    }

    @ViewBuilder private func workoutDetail(_ id: UUID) -> some View {
        if let record = workouts.record(id) {
            WorkoutDetailView(data: record.detailData())
        } else {
            ContentUnavailableView("Workout not found", systemImage: "figure.rower",
                                   description: Text("This Workout is no longer available."))
        }
    }

    // MARK: Push destinations

    @ViewBuilder private func destination(_ route: AppRoute) -> some View {
        switch route {
        case .sessionDetail(let id):
            SessionDetailView(
                date: store.detail(for: id) ?? .mock(for: id),
                onStart: { router.startWorkoutFlow(free: false) },
                onViewWorkout: { router.push(.workoutDetail(workouts.records.first { $0.sessionID == id }?.id ?? id)) },
                onReschedule: { store.reschedulingSessionID = id; router.present(.reschedule) },
                onEdit: { store.editingSessionID = id; router.present(.sessionEditor) },
                onSkip: { store.skip(id); router.pop() },
                onRemove: { store.remove(id); router.pop() })
        case .workoutDetail(let id):
            workoutDetail(id)
        case .workoutHistory:
            WorkoutHistoryView(state: .ready(workouts.historyItems), onSelect: { router.push(.workoutDetail($0.id)) })
        case .personalBest(let distance):
            PersonalBestDetailView(
                title: distance.rawValue,
                state: workouts.personalBestState(for: distance),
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
        case .profileZones:
            ProfileHRZonesView(
                state: .ready(health: athlete.profile == nil ? .denied : .authorized, profile: athlete.profileForEditing),
                weightUnit: athlete.weightUnit,
                onSave: { athlete.saveProfile($0); router.pop() })
        case .rower: RowerView()
        case .voiceCues: VoiceCuesView(state: athlete.voiceCues, onChange: { athlete.voiceCues = $0 })
        case .calendar: CalendarScheduleView(state: athlete.calendar.state, onChange: { athlete.setCalendar($0) })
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
                onStart: { router.beginWorkout(free: free, sessionID: free ? nil : store.todaySessionID, sessionName: free ? nil : store.todaySessionID.flatMap { store.session($0)?.fullName }) },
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
                data: router.summaryRecordID.flatMap { workouts.record($0) }?.summaryData() ?? WorkoutSummaryData.empty,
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
        let athlete = athlete
        let vm = ReferencePaceViewModel(current: athlete.referencePaceCurrent, history: athlete.referencePaceHistory,
                                        save: { await athlete.saveReferencePace(time2000: $0) })
        vm.onClose = { router.dismissSheet() }
        vm.onScheduleTest = { router.dismissSheet() }
        return vm
    }
}

#Preview("Dark") {
    RootView().environment(CloudSession()).environment(AthleteStore()).preferredColorScheme(.dark)
}
#Preview("Light") {
    RootView().environment(CloudSession()).environment(AthleteStore()).preferredColorScheme(.light)
}
