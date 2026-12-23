import Foundation

/// A Session placed on a weekday inside the Plan Editor.
struct PlanEditorSession: Identifiable, Hashable {
    let id: UUID
    var name: String
    var day: Int // position in the region's week (0...6)
    var done: Bool

    init(id: UUID = UUID(), name: String, day: Int, done: Bool = false) {
        self.id = id; self.name = name; self.day = day; self.done = done
    }
}

struct PlanEditorWeek: Identifiable, Hashable {
    let id: UUID
    var sessions: [PlanEditorSession]

    init(id: UUID = UUID(), sessions: [PlanEditorSession] = []) {
        self.id = id; self.sessions = sessions
    }
}

enum PlanEditorSaveState: Equatable { case idle, saving, error }

enum PlanEditorDay {
    static var names: [String] { RWFormat.weekdays.map { RWFormat.capitalizedFirst(RWFormat.weekdayLong($0)) } }
}
