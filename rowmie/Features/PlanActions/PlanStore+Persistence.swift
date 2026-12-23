import Foundation

/// What is stored at `plan/current`. Bump `version` on breaking schema changes.
struct PlanSnapshot: Codable {
    var version: Int = 1
    var plan: PlanActionsPlan?
    var sessions: [PlanActionsSession]
    var closedPlans: [ClosedPlansPlan]
    var updatedAt: Date = .now
}

extension PlanStore {
    static let snapshotRef = DocumentRef(collection: CloudCollection.plan, id: "current")

    /// Connects the store to persistence and restores the saved state.
    /// First launch (nothing saved yet) keeps the empty state (no active Plan) and persists it.
    /// When reading fails, nothing is written until a later `attach` succeeds.
    func attach(_ store: any DocumentStore) async {
        persistence = store
        isRestoring = true
        isLoaded = false
        defer { isRestoring = false; isLoaded = true }
        do {
            if let snapshot = try await store.load(PlanSnapshot.self, from: Self.snapshotRef) {
                restore(snapshot)
            } else {
                scheduleSave(immediately: true)
            }
            loadFailed = false
            saveError = nil
        } catch {
            loadFailed = true
            saveError = error.localizedDescription
        }
    }

    private func restore(_ s: PlanSnapshot) {
        // Assigning below triggers didSet -> scheduleSave; `isRestoring` suppresses it.
        replaceAll(plan: s.plan, sessions: s.sessions, closedPlans: s.closedPlans)
    }

    /// Debounced write of the whole snapshot (one document; a personal Plan is a few KB).
    func scheduleSave(immediately: Bool = false) {
        guard !isRestoring, !loadFailed, let persistence else { return }
        saveTask?.cancel()
        let snapshot = PlanSnapshot(plan: plan, sessions: sessions, closedPlans: closedPlans)
        saveTask = Task { [weak self] in
            if !immediately { try? await Task.sleep(for: .milliseconds(400)) }
            guard !Task.isCancelled else { return }
            do {
                try await persistence.save(snapshot, to: Self.snapshotRef)
                self?.saveError = nil
            } catch {
                self?.saveError = error.localizedDescription
            }
        }
    }
}
