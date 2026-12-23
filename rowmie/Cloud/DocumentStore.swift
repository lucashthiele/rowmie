import Foundation

/// Where a document lives: `users/{uid}/{collection}/{id}` in Firestore, `{collection}/{id}.json` on disk.
struct DocumentRef: Hashable {
    let collection: String
    let id: String
}

/// Persistence port. Features depend on this protocol, never on Firebase directly.
@MainActor
protocol DocumentStore {
    func load<T: Codable>(_ type: T.Type, from ref: DocumentRef) async throws -> T?
    func save<T: Codable>(_ value: T, to ref: DocumentRef) async throws
    func delete(_ ref: DocumentRef) async throws
    func loadAll<T: Codable>(_ type: T.Type, in collection: String) async throws -> [T]
}

/// Well-known collections (single source of truth for names; mirrored in `firestore.rules`).
enum CloudCollection {
    static let plan = "plan"           // "current": PlanSnapshot
    static let workouts = "workouts"   // one document per completed Workout
    static let athlete = "athlete"     // "profile", "referencePace", "settings"
}

/// Offline / unconfigured fallback: JSON files in Application Support.
@MainActor
final class LocalDocumentStore: DocumentStore {
    private let root: URL
    private let encoder: JSONEncoder = {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; e.outputFormatting = [.sortedKeys]; return e
    }()
    private let decoder: JSONDecoder = {
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d
    }()

    init(root: URL? = nil) {
        self.root = root ?? URL.applicationSupportDirectory.appending(path: "RowmieStore", directoryHint: .isDirectory)
    }

    private func url(_ ref: DocumentRef) -> URL {
        root.appending(path: ref.collection, directoryHint: .isDirectory).appending(path: "\(ref.id).json")
    }

    func load<T: Codable>(_ type: T.Type, from ref: DocumentRef) async throws -> T? {
        let u = url(ref)
        guard FileManager.default.fileExists(atPath: u.path) else { return nil }
        return try decoder.decode(T.self, from: Data(contentsOf: u))
    }

    func save<T: Codable>(_ value: T, to ref: DocumentRef) async throws {
        let u = url(ref)
        try FileManager.default.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
        try encoder.encode(value).write(to: u, options: .atomic)
    }

    func delete(_ ref: DocumentRef) async throws {
        try? FileManager.default.removeItem(at: url(ref))
    }

    func loadAll<T: Codable>(_ type: T.Type, in collection: String) async throws -> [T] {
        let dir = root.appending(path: collection, directoryHint: .isDirectory)
        let files = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        return try files.filter { $0.pathExtension == "json" }.map { try decoder.decode(T.self, from: Data(contentsOf: $0)) }
    }
}
