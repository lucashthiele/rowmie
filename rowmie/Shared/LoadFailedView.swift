import SwiftUI

/// Replaces a tab's content when its saved data could not be read. Editing stays out of reach until a retry works,
/// so nothing the athlete does here can be lost or replace what is saved.
struct LoadFailedView: View {
    let title: String
    let onRetry: () -> Void
    /// When set, a "Treino livre" button stays available (Today).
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
            ClosedPlansMessage(icon: "exclamationmark.triangle", title: "Não foi possível carregar",
                               message: "Seus dados salvos não foram alterados. Verifique a conexão e tente de novo.",
                               retryTitle: "Tentar de novo", onRetry: onRetry)
            if let onFreeWorkout {
                Button(action: onFreeWorkout) {
                    Label("Treino livre", systemImage: "infinity").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered).controlSize(.extraLarge)
                .buttonBorderShape(.capsule).tint(RW.Palette.ink)
                .padding(.horizontal, RW.Space.s4).padding(.bottom, RW.Space.s6)
            }
        }
    }
}

#Preview("Today · dark") {
    NavigationStack { LoadFailedView(title: "Hoje", onRetry: {}, onFreeWorkout: {}) }.preferredColorScheme(.dark)
}
#Preview("Plan · light") {
    NavigationStack { LoadFailedView(title: "Plano", onRetry: {}) }.preferredColorScheme(.light)
}
#Preview("Dynamic Type XXXL · dark") {
    NavigationStack { LoadFailedView(title: "Hoje", onRetry: {}, onFreeWorkout: {}) }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
