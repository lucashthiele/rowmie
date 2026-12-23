import SwiftUI

enum CreatePlanCustomKindBlock: String, CaseIterable {
    case warmup, work, rest, cooldown

    var name: String {
        switch self {
        case .warmup: String(localized: "Warm-up")
        case .work: String(localized: "Work")
        case .rest: String(localized: "Rest")
        case .cooldown: String(localized: "Cool-down")
        }
    }
    var color: Color {
        switch self {
        case .warmup: RW.Palette.blockWarmup
        case .work: RW.Palette.blockWork
        case .rest: RW.Palette.blockRest
        case .cooldown: RW.Palette.blockCooldown
        }
    }
    var intensity: CGFloat {
        switch self {
        case .warmup: 0.45
        case .work: 1.0
        case .rest: 0.22
        case .cooldown: 0.35
        }
    }
}

struct CreatePlanCustomBlock: Identifiable, Hashable {
    let id = UUID()
    var kind: CreatePlanCustomKindBlock
    var minutes: Double
}

struct CreatePlanCustomSession: Identifiable, Hashable {
    let id = UUID()
    var name: String
    /// Position in the region's week (0...6).
    var day: Int
    var blocks: [CreatePlanCustomBlock] = []
    var isTest = false

    var durationMinutes: Int { Int(blocks.reduce(0) { $0 + $1.minutes }) }

    /// Copy with a new id (id is `let`, so we rebuild).
    func copy(day newDay: Int) -> CreatePlanCustomSession {
        var c = CreatePlanCustomSession(name: name, day: newDay, blocks: blocks.map {
            CreatePlanCustomBlock(kind: $0.kind, minutes: $0.minutes)
        })
        c.isTest = false
        return c
    }
}

struct CreatePlanCustomWeek: Identifiable, Hashable {
    let id = UUID()
    var sessions: [CreatePlanCustomSession] = []
}

enum CreatePlanCustomDay {
    static var short: [String] { RWFormat.weekdays.map { RWFormat.capitalizedFirst(RWFormat.weekdayShort($0)) } }
    static var longo: [String] { RWFormat.weekdays.map { RWFormat.capitalizedFirst(RWFormat.weekdayLong($0)) } }
}

enum CreatePlanCustomState: Equatable {
    case editing, saving, error(String)
}

@Observable
final class CreatePlanCustomViewModel {
    var name = ""
    var goal = ""
    var weeks: [CreatePlanCustomWeek] = [CreatePlanCustomWeek()]
    var start = Calendar.current.startOfDay(for: .now)
    var includeTest = true
    var state: CreatePlanCustomState = .editing
    var showConfirmationEnd = false
    var triedSave = false

    let hasPlanActive: Bool
    let paceReferenceSeconds: Int?
    /// To preview the error state.
    let simulateError: Bool

    static let limitWeeks = 24

    /// Commits the Plan to the PlanStore (wired by the host); called before `onFinish`.
    var onCreate: (CreatePlanCustomViewModel) -> Void = { _ in }

    init(hasPlanActive: Bool = false, paceReferenceSeconds: Int? = nil, simulateError: Bool = false) {
        self.hasPlanActive = hasPlanActive
        self.paceReferenceSeconds = paceReferenceSeconds
        self.simulateError = simulateError
        self.includeTest = paceReferenceSeconds == nil
    }

    var testRequired: Bool { paceReferenceSeconds == nil }
    var testActive: Bool { testRequired || includeTest }
    var totalSessions: Int { weeks.reduce(0) { $0 + $1.sessions.count } }
    var nameValid: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }
    var hasSession: Bool { totalSessions > 0 }
    var canSave: Bool { nameValid && hasSession && state != .saving }

    var end: Date {
        Calendar.current.date(byAdding: .day, value: weeks.count * 7 - 1, to: start) ?? start
    }

    var paceText: String? {
        paceReferenceSeconds.map { String(format: "%d:%02d /500 m", $0 / 60, $0 % 60) }
    }

    // MARK: Weeks

    func definirWeeks(_ n: Int) {
        let target = min(max(n, 1), Self.limitWeeks)
        if target > weeks.count {
            weeks += (weeks.count..<target).map { _ in CreatePlanCustomWeek() }
        } else if target < weeks.count {
            weeks.removeLast(weeks.count - target)
        }
    }

    func duplicateWeek(_ id: UUID) {
        guard weeks.count < Self.limitWeeks, let i = weeks.firstIndex(where: { $0.id == id }) else { return }
        let copy = CreatePlanCustomWeek(sessions: weeks[i].sessions.map { $0.copy(day: $0.day) })
        weeks.insert(copy, at: i + 1)
    }

    func clearWeek(_ id: UUID) {
        guard let i = weeks.firstIndex(where: { $0.id == id }) else { return }
        weeks[i].sessions.removeAll()
    }

    func removeWeek(_ id: UUID) {
        guard weeks.count > 1 else { return }
        weeks.removeAll { $0.id == id }
    }

    // MARK: Sessions

    func daysFree(_ week: CreatePlanCustomWeek) -> [Int] {
        (0..<7).filter { d in !week.sessions.contains { $0.day == d } }
    }

    func addSession(week id: UUID, day: Int) {
        guard let i = weeks.firstIndex(where: { $0.id == id }) else { return }
        weeks[i].sessions.append(.init(name: String(localized: "New Session"), day: day))
        weeks[i].sessions.sort { $0.day < $1.day }
    }

    func copySession(_ session: CreatePlanCustomSession, week id: UUID, forDay day: Int) {
        guard let i = weeks.firstIndex(where: { $0.id == id }) else { return }
        weeks[i].sessions.append(session.copy(day: day))
        weeks[i].sessions.sort { $0.day < $1.day }
    }

    func deleteSession(_ session: UUID, week id: UUID) {
        guard let i = weeks.firstIndex(where: { $0.id == id }) else { return }
        weeks[i].sessions.removeAll { $0.id == session }
    }

    // MARK: Save

    func save(onFinish: () -> Void) async {
        triedSave = true
        guard canSave else { return }
        state = .saving
        try? await Task.sleep(for: .milliseconds(900))
        if simulateError {
            state = .error(String(localized: "Could not save the Plan. Your data is still here — try again."))
        } else {
            state = .editing
            onCreate(self)
            onFinish()
        }
    }

    static func mock() -> CreatePlanCustomViewModel {
        let vm = CreatePlanCustomViewModel(hasPlanActive: true, paceReferenceSeconds: 127)
        vm.name = "Road to 2000 m"
        vm.goal = "Take 10 s off the 2000 m by December"
        let intervals: [CreatePlanCustomBlock] = [
            .init(kind: .warmup, minutes: 10), .init(kind: .work, minutes: 4), .init(kind: .rest, minutes: 2),
            .init(kind: .work, minutes: 4), .init(kind: .rest, minutes: 2), .init(kind: .work, minutes: 4),
            .init(kind: .cooldown, minutes: 8),
        ]
        let easy: [CreatePlanCustomBlock] = [
            .init(kind: .warmup, minutes: 8), .init(kind: .work, minutes: 30), .init(kind: .cooldown, minutes: 6),
        ]
        vm.weeks = [
            .init(sessions: [.init(name: "Intervals", day: 1, blocks: intervals), .init(name: "Easy base", day: 4, blocks: easy)]),
            .init(sessions: [.init(name: "Easy base", day: 1, blocks: easy), .init(name: "New Session", day: 5)]),
            .init(),
        ]
        return vm
    }
}
