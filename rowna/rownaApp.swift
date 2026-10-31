import SwiftUI

@main
struct rownaApp: App {
    /// Reads the theme / onboarding flag from a synchronous UserDefaults cache, so there is no flash before loading.
    @State private var athlete = AthleteStore()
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
                    RootView()
                        .environment(cloud)
                        .environment(athlete)
                }
            }
            .preferredColorScheme(scheme)
            .task { await cloud.bootstrap() }
        }
    }

    private var scheme: ColorScheme? {
        switch athlete.appearance {
        case .dark: .dark
        case .light: .light
        case .system: nil
        }
    }
}
