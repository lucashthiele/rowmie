import SwiftUI

/// Replaces a tab's content when its saved data could not be read. Editing stays out of reach until a retry works,
/// so nothing the athlete does here can be lost or replace what is saved.
struct LoadFailedView: View {
    let title: String
    let onRetry: () -> Void
    /// When set, a "Free Workout" button stays available (Today).
    var onFreeWorkout: (() -> Void)?

    var body: some View {
        // Scrolls only when the text does not fit (large Dynamic Type).
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
        .background(RW.Palette.bg.ignoresSafeArea())
        .navigationTitle(title)
    }

    private var content: some View {
        VStack(spacing: 0) {
            ClosedPlansMessage(icon: "exclamationmark.triangle", title: String(localized: "Could not load"),
                               message: String(localized: "Your saved data was not changed. Check your connection and try again."),
                               retryTitle: String(localized: "Try again"), onRetry: onRetry)
            if let onFreeWorkout {
                Button(action: onFreeWorkout) {
                    Label("Free Workout", systemImage: "infinity").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered).controlSize(.extraLarge)
                .buttonBorderShape(.capsule).tint(RW.Palette.ink)
                .padding(.horizontal, RW.Space.s4).padding(.bottom, RW.Space.s6)
            }
        }
    }
}

#Preview("Today · dark") {
    NavigationStack { LoadFailedView(title: String(localized: "Today"), onRetry: {}, onFreeWorkout: {}) }.preferredColorScheme(.dark)
}
#Preview("Plan · light") {
    NavigationStack { LoadFailedView(title: String(localized: "Plan"), onRetry: {}) }.preferredColorScheme(.light)
}
#Preview("Dynamic Type XXXL · dark") {
    NavigationStack { LoadFailedView(title: String(localized: "Today"), onRetry: {}, onFreeWorkout: {}) }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
