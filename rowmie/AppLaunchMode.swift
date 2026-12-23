import Foundation

/// Why the process is running. Unit tests are hosted by the app, and must never reach Firebase or saved data.
enum AppLaunchMode: Equatable {
    case app, tests

    static let current = AppLaunchMode(environment: ProcessInfo.processInfo.environment)

    init(environment: [String: String]) {
        self = environment["XCTestConfigurationFilePath"] == nil ? .app : .tests
    }
}
