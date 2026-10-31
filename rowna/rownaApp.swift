import SwiftUI

@main
struct rownaApp: App {
    @AppStorage("appearance") private var appearance: SettingsAppearance = .dark

    var body: some Scene {
        WindowGroup {
            RootView(appearance: $appearance)
                .preferredColorScheme(scheme)
        }
    }

    private var scheme: ColorScheme? {
        switch appearance {
        case .dark: .dark
        case .light: .light
        case .system: nil
        }
    }
}
