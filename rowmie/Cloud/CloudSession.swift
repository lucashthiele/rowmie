import Foundation
import Observation
import FirebaseCore
import FirebaseAuth

/// Where the app's data is persisted right now.
enum CloudMode: Equatable {
    case connecting
    case firebase(uid: String)
    /// Firebase not configured or unreachable: data stays on this device only.
    case localOnly(reason: String)
}

/// Boots Firebase (when `GoogleService-Info.plist` is bundled), signs in anonymously and exposes the `DocumentStore`.
@MainActor
@Observable
final class CloudSession {
    private(set) var mode: CloudMode = .connecting
    private(set) var store: any DocumentStore = LocalDocumentStore()

    var isSyncing: Bool { if case .firebase = mode { true } else { false } }

    /// Call once at launch, before any Firebase API is used.
    static func configureFirebaseIfPossible() -> Bool {
        guard FirebaseApp.app() == nil else { return true }
        guard Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil else { return false }
        FirebaseApp.configure()
        return true
    }

    /// Resolves the store. Never throws: any failure degrades to the local store so the app always launches.
    func bootstrap(timeout: Duration = .seconds(5)) async {
        guard Self.configureFirebaseIfPossible() else {
            mode = .localOnly(reason: String(localized: "GoogleService-Info.plist not found"))
            return
        }
        do {
            let uid = try await withThrowingTaskGroup(of: String.self) { group in
                group.addTask { try await Self.signInAnonymously() }
                group.addTask { try await Task.sleep(for: timeout); throw CloudError.timeout }
                defer { group.cancelAll() }
                return try await group.next()!
            }
            store = FirestoreDocumentStore(uid: uid)
            mode = .firebase(uid: uid)
        } catch {
            mode = .localOnly(reason: error.localizedDescription)
        }
    }

    private nonisolated static func signInAnonymously() async throws -> String {
        if let user = Auth.auth().currentUser { return user.uid }
        return try await Auth.auth().signInAnonymously().user.uid
    }

    enum CloudError: LocalizedError {
        case timeout
        var errorDescription: String? { String(localized: "Timed out connecting to Firebase") }
    }
}
