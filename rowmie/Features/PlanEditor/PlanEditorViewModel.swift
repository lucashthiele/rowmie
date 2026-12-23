import SwiftUI

@MainActor
@Observable
final class PlanEditorViewModel {
    static let weeksLimit = 24

    var name: String
    var goal: String
    var weeks: [PlanEditorWeek]
    var saveState: PlanEditorSaveState = .idle
    var triedSave = false
    /// Mock switch: the next save fails once.
    var simulateError: Bool

    var onSaved: () -> Void = {}
    /// Commits the edited Plan (wired to `PlanStore.applyEdit`).
    var onSave: (PlanEditorViewModel) -> Void = { _ in }

    init(name: String, goal: String, weeks: [PlanEditorWeek], saveState: PlanEditorSaveState = .idle,
         simulateError: Bool = false) {
        self.name = name; self.goal = goal; self.weeks = weeks
        self.saveState = saveState; self.simulateError = simulateError
    }

    /// Plan has completed Sessions: Targets are frozen, only text is editable.
    var hasDoneSessions: Bool { weeks.contains { $0.sessions.contains { $0.done } } }
    var nameValid: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }
    var hasSession: Bool { weeks.contains { !$0.sessions.isEmpty } }
    var canSave: Bool { saveState != .saving }

    // MARK: Weeks

    func addWeek() {
        guard weeks.count < Self.weeksLimit else { return }
        weeks.append(PlanEditorWeek())
    }

    func duplicate(week id: UUID) {
        guard weeks.count < Self.weeksLimit, let i = weeks.firstIndex(where: { $0.id == id }) else { return }
        let copy = PlanEditorWeek(sessions: weeks[i].sessions.map {
            PlanEditorSession(name: $0.name, day: $0.day)
        })
        weeks.insert(copy, at: i + 1)
    }

    func remove(week id: UUID) {
        guard weeks.count > 1 else { return }
        weeks.removeAll { $0.id == id }
    }

    func isLocked(week: PlanEditorWeek) -> Bool { week.sessions.contains { $0.done } }

    // MARK: Sessions

    func addSession(week id: UUID, day: Int) {
        guard let i = weeks.firstIndex(where: { $0.id == id }) else { return }
        weeks[i].sessions.append(PlanEditorSession(name: String(localized: "New Session"), day: day))
    }

    func copy(session: PlanEditorSession, week id: UUID, toDay day: Int) {
        guard let i = weeks.firstIndex(where: { $0.id == id }) else { return }
        weeks[i].sessions.append(PlanEditorSession(name: session.name, day: day))
    }

    func remove(session: UUID, week id: UUID) {
        guard let i = weeks.firstIndex(where: { $0.id == id }) else { return }
        weeks[i].sessions.removeAll { $0.id == session && !$0.done }
    }

    // MARK: Save

    func save() async {
        triedSave = true
        guard nameValid, canSave else { return }
        saveState = .saving
        try? await Task.sleep(for: .milliseconds(700))
        if simulateError {
            simulateError = false
            saveState = .error
        } else {
            saveState = .idle
            onSave(self)
            onSaved()
        }
    }

    static var mock: PlanEditorViewModel {
        PlanEditorViewModel(
            name: "2000 m in 8 weeks", goal: "Bring down the 2000 m time",
            weeks: (0..<3).map { _ in PlanEditorWeek(sessions: [
                PlanEditorSession(name: "Aerobic base", day: 0),
                PlanEditorSession(name: "Intervals 4×500 m", day: 2),
                PlanEditorSession(name: "Long continuous", day: 5)]) })
    }

    static var mockWithDone: PlanEditorViewModel {
        let vm = mock
        vm.weeks[0].sessions[0].done = true
        vm.weeks[0].sessions[1].done = true
        return vm
    }
}
