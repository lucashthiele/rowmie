import Testing
import Foundation
import FirebaseCore
@testable import rowmie

@Suite("App hosting the tests")
struct AppLaunchModeTests {
    @Test("The test process is recognized, so the app does not start Firebase")
    func hostedTestsNeverStartFirebase() {
        #expect(AppLaunchMode.current == .tests)
        #expect(FirebaseApp.app() == nil)
    }

    @Test("Outside the tests the app starts normally")
    func regularLaunch() {
        #expect(AppLaunchMode(environment: ["HOME": "/"]) == .app)
    }
}
