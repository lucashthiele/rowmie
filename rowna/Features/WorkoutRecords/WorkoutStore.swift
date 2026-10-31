import Foundation
import Observation

/// Source of truth for completed Workouts (one document per Workout at `workouts/{id}`)
/// and for the checkpoint of a Workout in progress (`athlete/activeWorkout`).
@MainActor
@Observable
final class WorkoutStore {
    /// Newest first.
    private(set) var records: [WorkoutRecord] = []
    /// Checkpoint left by a Workout interrupted before the last launch (drives the Today banner).
    private(set) var interrupted: WorkoutCheckpoint?
    @ObservationIgnored private var hasLiveCheckpoint = false
    /// Bumped on every change; lets views that snapshot state at init (Progress) rebuild.
    private(set) var revision = 0
    /// False until saved Workouts have been restored (drives the skeleton loaders).
    private(set) var isLoaded = false
    var saveError: String?

    @ObservationIgnored var persistence: (any DocumentStore)?
    @ObservationIgnored var isRestoring = false
    @ObservationIgnored private var lastCheckpointWrite: Date = .distantPast

    static let checkpointRef = DocumentRef(collection: CloudCollection.athlete, id: "activeWorkout")

    init(records: [WorkoutRecord] = []) {
        self.records = records.sorted { $0.date > $1.date }
    }

    func record(_ id: UUID) -> WorkoutRecord? { records.first { $0.id == id } }

    // MARK: Persistence

    /// Connects the store to persistence and loads every saved Workout. Nothing is written while restoring.
    func attach(_ store: any DocumentStore) async {
        persistence = store
        isRestoring = true
        defer { isRestoring = false; revision += 1; isLoaded = true }
        do {
            let loaded = try await store.loadAll(WorkoutRecord.self, in: CloudCollection.workouts)
            // Keep anything recorded while loading was in flight.
            let known = Set(records.map(\.id))
            records = (records + loaded.filter { !known.contains($0.id) }).sorted { $0.date > $1.date }
            if !hasLiveCheckpoint { interrupted = try await store.load(WorkoutCheckpoint.self, from: Self.checkpointRef) }
            saveError = nil
        } catch {
            saveError = error.localizedDescription
        }
    }

    /// Stores a finished Workout (stamping the Personal Records it broke) and clears the checkpoint.
    @discardableResult
    func add(_ record: WorkoutRecord) -> WorkoutRecord {
        var r = record
        r.recordsBroken = recordsBroken(by: r)
        records.insert(r, at: 0)
        records.sort { $0.date > $1.date }
        revision += 1
        persist { try await $0.save(r, to: DocumentRef(collection: CloudCollection.workouts, id: r.id.uuidString)) }
        clearCheckpoint()
        return r
    }

    func delete(_ id: UUID) {
        records.removeAll { $0.id == id }
        revision += 1
        persist { try await $0.delete(DocumentRef(collection: CloudCollection.workouts, id: id.uuidString)) }
    }

    // MARK: Checkpoint

    /// Throttled write (at most once every 4 s) of the Workout in progress.
    func saveCheckpoint(_ c: WorkoutCheckpoint) {
        hasLiveCheckpoint = true
        interrupted = nil
        guard !isRestoring, Date().timeIntervalSince(lastCheckpointWrite) >= 4 else { return }
        lastCheckpointWrite = Date()
        persist { try await $0.save(c, to: Self.checkpointRef) }
    }

    /// The athlete resumed the interrupted Workout: the banner goes away, the document stays until it ends.
    func markResumed() { hasLiveCheckpoint = true; interrupted = nil }

    func clearCheckpoint() {
        hasLiveCheckpoint = false
        interrupted = nil
        lastCheckpointWrite = .distantPast
        persist { try await $0.delete(Self.checkpointRef) }
    }

    private func persist(_ op: @escaping @MainActor (any DocumentStore) async throws -> Void) {
        guard !isRestoring, let persistence else { return }
        Task { [weak self] in
            do { try await op(persistence); self?.saveError = nil }
            catch { self?.saveError = error.localizedDescription }
        }
    }
}
