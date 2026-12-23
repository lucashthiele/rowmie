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
    /// First launch (nothing saved yet) keeps the empty state (no active Plan); the first change saves it.
    func attach(_ store: any DocumentStore) async {
        persistence = store
        isRestoring = true
        defer { isRestoring = false; setLoaded() }
        do {
            if let snapshot = try await store.load(PlanSnapshot.self, from: Self.snapshotRef) {
                restore(snapshot)
            }
            saveError = nil
        } catch {
            saveError = error.localizedDescription
        }
    }

    private func restore(_ s: PlanSnapshot) {
        // Assigning below triggers didSet -> scheduleSave; `isRestoring` suppresses it.
        replaceAll(plan: s.plan, sessions: s.sessions, closedPlans: s.closedPlans)
    }

    /// Debounced write of the whole snapshot (one document; a personal Plan is a few KB).
    func scheduleSave() {
        guard !isRestoring, let persistence else { return }
        saveTask?.cancel()
        let snapshot = PlanSnapshot(plan: plan, sessions: sessions, closedPlans: closedPlans)
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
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
