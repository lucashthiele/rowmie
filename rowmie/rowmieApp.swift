import SwiftUI

@main
struct rowmieApp: App {
    /// Reads the theme / onboarding flag from a synchronous UserDefaults cache, so there is no flash before loading.
    /// nil while the app hosts the unit tests, which must not read saved preferences.
    @State private var athlete: AthleteStore?
    @State private var cloud = CloudSession()

    init() {
        // Must run before any Firebase API; no-op (local-only mode) when GoogleService-Info.plist is absent.
        guard AppLaunchMode.current == .app else { return }
        _ = CloudSession.configureFirebaseIfPossible()
        _athlete = State(initialValue: AthleteStore())
    }

    var body: some Scene {
        WindowGroup {
            if let athlete {
                // Shown immediately: tabs render skeletons until `CloudSession` is ready and the stores have restored.
                RootView()
                    .environment(cloud)
                    .environment(athlete)
                    .preferredColorScheme(scheme)
                    .task { await cloud.bootstrap() }
            }
        }
    }

    private var scheme: ColorScheme? {
        switch athlete?.appearance {
        case .dark: .dark
        case .light: .light
        case .system, nil: nil
        }
    }
}
