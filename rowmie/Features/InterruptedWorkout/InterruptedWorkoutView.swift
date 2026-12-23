import SwiftUI

/// Screen 5 — Interrupted Workout (resume). Banner on Today at the next launch.
struct InterruptedWorkoutView: View {
    @State private var viewModel: InterruptedWorkoutViewModel

    init(viewModel: InterruptedWorkoutViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        InterruptedWorkoutBanner(viewModel: viewModel)
            .padding(.horizontal, RW.Space.s4)
            .padding(.top, RW.Space.s4)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(RW.Palette.bg)
            .animation(.default, value: viewModel.phase)
    }
}

struct InterruptedWorkoutBanner: View {
    let viewModel: InterruptedWorkoutViewModel

    private var phase: InterruptedWorkoutPhase { viewModel.phase }
    private var isError: Bool { phase == .healthError }
    private var fg: Color { isError ? RW.Palette.danger : phase == .ended ? RW.Palette.positive : RW.Palette.caution }
    private var bg: Color { isError ? RW.Palette.dangerSoft : phase == .ended ? RW.Palette.positiveSoft : RW.Palette.cautionSoft }
    private var icon: String {
        switch phase {
        case .healthError: "exclamationmark.triangle.fill"
        case .ended: "checkmark"
        default: "figure.rower"
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: icon)
                .font(.body.weight(.semibold)).foregroundStyle(fg)
                .frame(width: 36, height: 36).background(bg, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: RW.Space.s1) {
                Text(title).font(.callout.weight(.semibold)).foregroundStyle(RW.Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(message).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                actions.padding(.top, RW.Space.s2)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .contain)
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private var title: String {
        switch phase {
        case .confirmingEnd: String(localized: "End this Workout?")
        case .saving: String(localized: "Saving to Apple Health…")
        case .resuming: String(localized: "Resuming…")
        case .ended: String(localized: "Workout ended")
        case .healthError: String(localized: "Could not save to Health")
        case .awaiting: viewModel.info.title
        }
    }

    private var message: String {
        switch phase {
        case .awaiting: viewModel.info.body
        case .confirmingEnd: String(localized: "What you did up to \(viewModel.info.elapsed) will be saved to Apple Health and you will see the Summary.")
        case .saving: String(localized: "Just a moment.")
        case .resuming: String(localized: "Opening the Workout Prep.")
        case .ended: String(localized: "Saved to Apple Health. Opening the Summary.")
        case .healthError: String(localized: "The Workout is still saved in the app. Try again.")
        }
    }

    @ViewBuilder private var actions: some View {
        switch phase {
        case .awaiting:
            ViewThatFits(in: .horizontal) {
                HStack(spacing: RW.Space.s2) { primaryActions }
                VStack(alignment: .leading, spacing: RW.Space.s2) { primaryActions }
            }
        case .confirmingEnd:
            ViewThatFits(in: .horizontal) {
                HStack(spacing: RW.Space.s2) { confirmation }
                VStack(alignment: .leading, spacing: RW.Space.s2) { confirmation }
            }
        case .saving, .resuming:
            ProgressView().accessibilityLabel(title)
        case .healthError:
            Button("Try again") { Task { await viewModel.confirmEnd() } }
                .buttonStyle(.bordered).tint(RW.Palette.accent)
                .buttonBorderShape(.capsule).controlSize(.small)
        case .ended:
            EmptyView()
        }
    }

    @ViewBuilder private var primaryActions: some View {
        Button("Resume") { viewModel.resume() }
            .buttonStyle(.bordered).tint(RW.Palette.accent)
            .buttonBorderShape(.capsule).controlSize(.small)
        Button("End") { viewModel.requestEnd() }
            .buttonStyle(.bordered).tint(RW.Palette.ink2)
            .buttonBorderShape(.capsule).controlSize(.small)
    }

    @ViewBuilder private var confirmation: some View {
        Button("End Workout", role: .destructive) { Task { await viewModel.confirmEnd() } }
            .buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.small)
        Button("Back") { viewModel.cancelEnd() }
            .buttonStyle(.bordered).tint(RW.Palette.ink2)
            .buttonBorderShape(.capsule).controlSize(.small)
    }
}

#Preview("Dark") {
    InterruptedWorkoutView(viewModel: .init(info: .mock)).preferredColorScheme(.dark)
}
#Preview("Light") {
    InterruptedWorkoutView(viewModel: .init(info: .mock)).preferredColorScheme(.light)
}
#Preview("Free Workout · XXXL") {
    InterruptedWorkoutView(viewModel: .init(info: .mockFree)).preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility3)
}
#Preview("Confirm") {
    InterruptedWorkoutView(viewModel: .init(info: .mock, phase: .confirmingEnd)).preferredColorScheme(.dark)
}
#Preview("Saving") {
    InterruptedWorkoutView(viewModel: .init(info: .mock, phase: .saving)).preferredColorScheme(.dark)
}
#Preview("Health error") {
    InterruptedWorkoutView(viewModel: .init(info: .mock, phase: .healthError)).preferredColorScheme(.dark)
}
#Preview("Ended") {
    InterruptedWorkoutView(viewModel: .init(info: .mock, phase: .ended)).preferredColorScheme(.light)
}
