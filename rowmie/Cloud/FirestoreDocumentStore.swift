import Foundation
import FirebaseFirestore

/// Firestore-backed store. All data lives under `users/{uid}`; the local cache keeps the app usable offline.
@MainActor
final class FirestoreDocumentStore: DocumentStore {
    private let userRoot: DocumentReference

    init(uid: String, firestore: Firestore = .firestore()) {
        self.userRoot = firestore.collection("users").document(uid)
    }

    private func doc(_ ref: DocumentRef) -> DocumentReference {
        userRoot.collection(ref.collection).document(ref.id)
    }

    func load<T: Codable>(_ type: T.Type, from ref: DocumentRef) async throws -> T? {
        let snap = try await doc(ref).getDocument()
        guard snap.exists else { return nil }
        return try snap.data(as: T.self)
    }

    func save<T: Codable>(_ value: T, to ref: DocumentRef) async throws {
        // Writes are queued by the SDK while offline; this call returns once the server (or, offline, the cache) accepts it.
        try doc(ref).setData(from: value)
    }

    func delete(_ ref: DocumentRef) async throws {
        try await doc(ref).delete()
    }

    func loadAll<T: Codable>(_ type: T.Type, in collection: String) async throws -> [T] {
        let snap = try await userRoot.collection(collection).getDocuments()
        return try snap.documents.map { try $0.data(as: T.self) }
    }
}
