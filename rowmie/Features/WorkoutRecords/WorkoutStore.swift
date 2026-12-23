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
    /// True while the saved Workouts could not be read (drives the error message on Progress).
    private(set) var loadFailed = false
    /// True while the saved checkpoint could not be read. It is not written or deleted then, so it is never lost.
    private(set) var checkpointLoadFailed = false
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

    /// Connects the store to persistence and loads every saved Workout and the checkpoint, each on its own:
    /// one failing does not hide the other. Nothing is written while restoring.
    func attach(_ store: any DocumentStore) async {
        persistence = store
        isRestoring = true
        isLoaded = false
        defer { isRestoring = false; revision += 1; isLoaded = true }
        var failure: (any Error)?
        do {
            let loaded = try await store.loadAll(WorkoutRecord.self, in: CloudCollection.workouts)
            // Keep anything recorded while loading was in flight.
            let known = Set(records.map(\.id))
            records = (records + loaded.filter { !known.contains($0.id) }).sorted { $0.date > $1.date }
            loadFailed = false
        } catch {
            loadFailed = true
            failure = error
        }
        if !hasLiveCheckpoint {
            do {
                interrupted = try await store.load(WorkoutCheckpoint.self, from: Self.checkpointRef)
                checkpointLoadFailed = false
            } catch {
                checkpointLoadFailed = true
                failure = error
            }
        }
        saveError = failure?.localizedDescription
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
        guard !isRestoring, !checkpointLoadFailed, Date().timeIntervalSince(lastCheckpointWrite) >= 4 else { return }
        lastCheckpointWrite = Date()
        persist { try await $0.save(c, to: Self.checkpointRef) }
    }

    /// The athlete resumed the interrupted Workout: the banner goes away, the document stays until it ends.
    func markResumed() { hasLiveCheckpoint = true; interrupted = nil }

    func clearCheckpoint() {
        hasLiveCheckpoint = false
        interrupted = nil
        lastCheckpointWrite = .distantPast
        guard !checkpointLoadFailed else { return }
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
