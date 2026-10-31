import SwiftUI

struct TodayView: View {
    private let content: TodayContent
    @State private var suggestionDismissed = false
    @State private var interruptedDismissed = false
    var onStartWorkout: () -> Void = {}
    var onFreeWorkout: () -> Void = {}
    var onOpenSession: () -> Void = {}
    var onOpenWorkout: () -> Void = {}
    var onCreatePlan: () -> Void = {}
    var onResumeInterrupted: (InterruptedWorkoutInfo) -> Void = { _ in }
    /// Called when the user ends the interrupted Workout from the banner (after it is saved).
    var onEndInterrupted: () -> Void = {}
    @State private var interruptedModel: InterruptedWorkoutViewModel?

    init(content: TodayContent = TodayMock.pending,
         onStartWorkout: @escaping () -> Void = {},
         onFreeWorkout: @escaping () -> Void = {},
         onOpenSession: @escaping () -> Void = {},
         onOpenWorkout: @escaping () -> Void = {},
         onCreatePlan: @escaping () -> Void = {},
         onResumeInterrupted: @escaping (InterruptedWorkoutInfo) -> Void = { _ in },
         onEndInterrupted: @escaping () -> Void = {}) {
        self.content = content
        self.onResumeInterrupted = onResumeInterrupted
        self.onEndInterrupted = onEndInterrupted
        self.onStartWorkout = onStartWorkout
        self.onFreeWorkout = onFreeWorkout
        self.onOpenSession = onOpenSession
        self.onOpenWorkout = onOpenWorkout
        self.onCreatePlan = onCreatePlan
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RW.Space.s5) {
                header
                // At most one banner, oldest first: the interrupted Workout wins over suggestions.
                if let vm = interruptedModel {
                    InterruptedWorkoutBanner(viewModel: vm)
                } else if let s = content.suggestion, !suggestionDismissed {
                    TodaySuggestionBanner(suggestion: s, onPrimary: dismissSuggestion, onSecondary: dismissSuggestion)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
                mainCard
                if content.showsWeek { weekSection }
                freeWorkoutButton
            }
            .padding(.horizontal, RW.Space.s4)
            .padding(.top, RW.Space.s2)
            .padding(.bottom, RW.Space.s6)
        }
        .background(RW.Palette.bg.ignoresSafeArea())
        .animation(.default, value: interruptedModel?.phase)
        .task(id: content.interrupted) { setUpInterruptedBanner() }
    }

    private func setUpInterruptedBanner() {
        guard interruptedModel == nil, !interruptedDismissed, let info = content.interrupted else { return }
        let vm = InterruptedWorkoutViewModel(info: info, saveToHealth: {
            try? await Task.sleep(for: .milliseconds(600))  // mock Apple Health write
            return true
        })
        vm.onResume = { hideInterrupted(); onResumeInterrupted(info) }
        vm.onEnded = {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(1200))  // let "Treino encerrado" show
                hideInterrupted()
                onEndInterrupted()
            }
        }
        interruptedModel = vm
    }

    private func hideInterrupted() {
        withAnimation { interruptedModel = nil; interruptedDismissed = true }
    }

    private func dismissSuggestion() {
        withAnimation { suggestionDismissed = true }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(content.dateText).font(.subheadline).foregroundStyle(RW.Palette.ink2)
            Text("Hoje").font(.largeTitle.bold()).foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
        }
    }

    // MARK: Main card

    @ViewBuilder private var mainCard: some View {
        switch content.state {
        case .pending(let s): sessionCard(s, done: false)
        case .test(let s): sessionCard(s, done: false)
        case .done(let s): sessionCard(s, done: true)
        case .rest(let next): restCard(next)
        case .noPlan: noPlanCard
        case .planCompleted(let p): completedCard(p)
        }
    }

    private func sessionCard(_ s: TodaySession, done: Bool) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s4) {
            Button(action: onOpenSession) {
                VStack(alignment: .leading, spacing: RW.Space.s4) {
                    if done {
                        TodayStatusBadge(kind: .done)
                    } else if s.isTest {
                        TodayStatusBadge(kind: .test)
                    } else {
                        Text(s.eyebrow).font(.footnote.weight(.semibold)).textCase(.uppercase)
                            .foregroundStyle(RW.Palette.accent)
                    }
                    VStack(alignment: .leading, spacing: RW.Space.s1) {
                        Text(s.title).font(.title2.bold()).foregroundStyle(RW.Palette.ink)
                            .multilineTextAlignment(.leading)
                        Text("\(s.duration) · \(s.distance)").font(.subheadline).foregroundStyle(RW.Palette.ink2)
                    }
                    TodaySessionProfile(blocks: s.blocks)
                        .opacity(done ? 0.5 : 1)
                    FlowRow(spacing: RW.Space.s2) {
                        ForEach(s.targets) { TodayTargetChip(target: $0) }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Abre o detalhe da Sessão")

            if done {
                Button(action: onOpenWorkout) {
                    Label("Ver Treino", systemImage: "chevron.right")
                        .labelStyle(TrailingIconLabelStyle())
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: RW.Size.tap, alignment: .leading)
                }
                .tint(RW.Palette.accent)
            } else {
                Button(action: onStartWorkout) {
                    Label("Começar treino", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent).controlSize(.extraLarge)
                .buttonBorderShape(.capsule).tint(RW.Palette.accent)
            }
        }
        .rwCard(RW.Radius.lg, padding: RW.Space.s5)
    }

    private func restCard(_ next: TodayNextSession) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Label("Dia de descanso", systemImage: "moon.zzz")
                .font(.footnote.weight(.semibold)).textCase(.uppercase)
                .foregroundStyle(RW.Palette.ink3)
            Text("Hoje não há Sessão").font(.title2.bold()).foregroundStyle(RW.Palette.ink2)
            Text("Próxima Sessão: \(next.title), \(next.when).")
                .font(.subheadline).foregroundStyle(RW.Palette.ink3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard(RW.Radius.lg, padding: RW.Space.s5)
        .accessibilityElement(children: .combine)
    }

    private var noPlanCard: some View {
        VStack(alignment: .leading, spacing: RW.Space.s4) {
            Image(systemName: "calendar.badge.plus").font(.largeTitle)
                .foregroundStyle(RW.Palette.ink3).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: RW.Space.s1) {
                Text("Sem Plano ativo").font(.title2.bold()).foregroundStyle(RW.Palette.ink)
                Text("Crie um Plano para ver a Sessão de hoje, ou faça um Treino livre.")
                    .font(.subheadline).foregroundStyle(RW.Palette.ink2)
            }
            Button(action: onCreatePlan) {
                Text("Criar Plano").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.extraLarge)
            .buttonBorderShape(.capsule).tint(RW.Palette.accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard(RW.Radius.lg, padding: RW.Space.s5)
    }

    private func completedCard(_ p: TodayPlanSummary) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s4) {
            Label("Plano concluído", systemImage: "flag.checkered")
                .font(.footnote.weight(.semibold)).textCase(.uppercase)
                .foregroundStyle(RW.Palette.positive)
            VStack(alignment: .leading, spacing: RW.Space.s1) {
                Text(p.name).font(.title2.bold()).foregroundStyle(RW.Palette.ink)
                Text("\(p.weeks) semanas · Aderência: \(p.adherence)")
                    .font(.subheadline).foregroundStyle(RW.Palette.ink2)
            }
            Button(action: onCreatePlan) {
                Text("Criar novo Plano").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.extraLarge)
            .buttonBorderShape(.capsule).tint(RW.Palette.accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard(RW.Radius.lg, padding: RW.Space.s5)
    }

    // MARK: Week

    private var weekSection: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) { weekTitle; Spacer(); adherenceText }
                VStack(alignment: .leading, spacing: RW.Space.s1) { weekTitle; adherenceText }
            }
            TodayWeekStrip(days: content.week)
                .rwCard(RW.Radius.md, padding: RW.Space.s2)
        }
    }

    private var weekTitle: some View {
        Text("Esta semana").font(.title3.weight(.semibold)).foregroundStyle(RW.Palette.ink)
            .accessibilityAddTraits(.isHeader)
    }
    private var adherenceText: some View {
        Text(content.adherence).font(.footnote).foregroundStyle(RW.Palette.ink2)
    }

    private var freeWorkoutButton: some View {
        Button(action: onFreeWorkout) {
            Label("Treino livre", systemImage: "infinity").frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered).controlSize(.extraLarge)
        .buttonBorderShape(.capsule).tint(RW.Palette.ink)
    }
}

// MARK: - Private helpers

private struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack { configuration.title; Spacer(); configuration.icon }
    }
}

/// Wraps items onto new lines when they do not fit (large Dynamic Type).
private struct FlowRow: Layout {
    var spacing: CGFloat
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(width: proposal.width ?? .infinity, subviews: subviews).size
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let r = arrange(width: bounds.width, subviews: subviews)
        for (i, p) in r.points.enumerated() {
            subviews[i].place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), proposal: .unspecified)
        }
    }
    private func arrange(width: CGFloat, subviews: Subviews) -> (size: CGSize, points: [CGPoint]) {
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, maxW: CGFloat = 0
        var pts: [CGPoint] = []
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x > 0, x + sz.width > width { x = 0; y += rowH + spacing; rowH = 0 }
            pts.append(CGPoint(x: x, y: y))
            x += sz.width + spacing; rowH = max(rowH, sz.height); maxW = max(maxW, x - spacing)
        }
        return (CGSize(width: maxW, height: y + rowH), pts)
    }
}

// MARK: - Previews

#Preview("Pending · dark") { TodayView(content: TodayMock.pending).preferredColorScheme(.dark) }
#Preview("Pending · light") { TodayView(content: TodayMock.pending).preferredColorScheme(.light) }
#Preview("Test Session · dark") { TodayView(content: TodayMock.test).preferredColorScheme(.dark) }
#Preview("Rest · dark") { TodayView(content: TodayMock.rest).preferredColorScheme(.dark) }
#Preview("Done · light") { TodayView(content: TodayMock.done).preferredColorScheme(.light) }
#Preview("No Plan · dark") { TodayView(content: TodayMock.noPlan).preferredColorScheme(.dark) }
#Preview("Plan completed · light") { TodayView(content: TodayMock.completed).preferredColorScheme(.light) }
#Preview("Dynamic Type XXXL · dark") {
    TodayView(content: TodayMock.pending).preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
