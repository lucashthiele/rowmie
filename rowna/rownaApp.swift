import SwiftUI

@main
struct rownaApp: App {
    @AppStorage("appearance") private var appearance: SettingsAppearance = .dark
    @State private var cloud = CloudSession()

    init() {
        // Must run before any Firebase API; no-op (local-only mode) when GoogleService-Info.plist is absent.
        _ = CloudSession.configureFirebaseIfPossible()
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if cloud.mode == .connecting {
                    ProgressView().controlSize(.large).frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(RW.Palette.bg)
                } else {
                    RootView(appearance: $appearance)
                        .environment(cloud)
                }
            }
            .preferredColorScheme(scheme)
            .task { await cloud.bootstrap() }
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
