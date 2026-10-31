import SwiftUI

/// Root navigation: four tabs (Today, Plan, Progress, Settings).
struct RootView: View {
    @Binding var appearance: SettingsAppearance

    var body: some View {
        TabView {
            Tab("Hoje", systemImage: "figure.rower") {
                NavigationStack { TodayView() }
            }
            Tab("Plano", systemImage: "calendar") {
                NavigationStack { PlanView() }
            }
            Tab("Progresso", systemImage: "chart.line.uptrend.xyaxis") {
                ProgressTabView() // already hosts its own NavigationStack
            }
            Tab("Ajustes", systemImage: "gearshape") {
                NavigationStack { SettingsView(appearance: $appearance) }
            }
        }
    }
}

#Preview("Dark") {
    RootView(appearance: .constant(.dark)).preferredColorScheme(.dark)
}
#Preview("Light") {
    RootView(appearance: .constant(.light)).preferredColorScheme(.light)
}
