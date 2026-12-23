import Foundation

// MARK: - In-memory models for the Plan actions (PlanActions prefix to avoid collisions)

/// Shape of a Session: drives the Session Profile, summary and default Blocks.
enum PlanActionsShape: Equatable, Codable {
    case intervals(reps: Int, meters: Int)
    case steady(minutes: Int)
    case test
    case rest

    var title: String {
        switch self {
        case .intervals: "Intervalos"
        case .steady: "Rodagem"
        case .test: "Sessão de teste"
        case .rest: "Descanso"
        }
    }
    var summary: String {
        switch self {
        case .intervals(let reps, let meters): "\(reps) × \(meters) m"
        case .steady(let minutes): "\(minutes) min"
        case .test: "2000 m"
        case .rest: ""
        }
    }
}

enum PlanActionsStatus: String, Equatable, Codable {
    case pending, done, partial, skipped
}

struct PlanActionsSession: Identifiable, Equatable, Codable {
    let id: UUID
    var date: Date
    var shape: PlanActionsShape
    var status: PlanActionsStatus = .pending
    /// Draft saved from the Session Editor; overrides name, Blocks and instructions.
    var draft: SessionEditorDraft?

    init(id: UUID = UUID(), date: Date, shape: PlanActionsShape, status: PlanActionsStatus = .pending) {
        self.id = id; self.date = date; self.shape = shape; self.status = status
    }

    var isRest: Bool { shape == .rest }
    var isTest: Bool { shape == .test }
    var title: String { draft?.name ?? shape.title }
    var summary: String { draft == nil ? shape.summary : "" }
    var fullName: String { summary.isEmpty ? title : "\(title) \(summary)" }
}

struct PlanActionsPlan: Codable {
    var name: String
    var goal: String
    var start: Date
    var totalWeeks: Int
    var raceText: String?
    var daysPerWeek: Int
    /// Calendar weekday numbers (Sunday = 1 ... Saturday = 7).
    var weekdays: Set<Int>
    var phases: [PlanPhase]
    var reference: PlanReferencePace
    /// Reference Pace in seconds per 500 m when known (nil: the Plan starts with a test Session).
    var referenceSeconds: Int? = nil

    func phase(ofWeek n: Int) -> PlanPhase {
        phases.isEmpty ? .base : phases[min(max(n, 1), phases.count) - 1]
    }
}

enum PlanActionsCalendar {
    static let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "pt_BR"); c.firstWeekday = 2
        return c
    }()

    static func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d))!
    }
    static func weekStart(of d: Date) -> Date { cal.dateInterval(of: .weekOfYear, for: d)!.start }
    /// Position of a Calendar weekday in a Monday-first week (0...6).
    static func position(ofWeekday w: Int) -> Int { (w + 5) % 7 }

    static let weekdayShort = ["dom", "seg", "ter", "qua", "qui", "sex", "sáb"]
    static let weekdayLong = ["domingo", "segunda", "terça", "quarta", "quinta", "sexta", "sábado"]
    static let monthShort = ["jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez"]

    static func short(_ d: Date) -> String { weekdayShort[cal.component(.weekday, from: d) - 1] }
    static func long(_ d: Date) -> String { weekdayLong[cal.component(.weekday, from: d) - 1] }
    static func month(_ d: Date) -> String { monthShort[cal.component(.month, from: d) - 1] }

    static let fullFormatter: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "pt_BR")
        f.dateFormat = "EEEE, d 'de' MMMM"; return f
    }()
}

enum PlanActionsMock {
    private static func d(_ day: Int, _ month: Int = 10) -> Date { PlanActionsCalendar.date(2026, month, day) }

    /// "Today" for the mock data: Saturday, 31 Oct 2026.
    static let today = d(31)

    static let plan = PlanActionsPlan(
        name: "2000 m — melhorar o tempo",
        goal: "2000 m — melhorar o tempo",
        start: d(12), totalWeeks: 8, raceText: "prova 21 dez", daysPerWeek: 3,
        weekdays: [3, 5, 7],
        phases: [.base, .base, .build, .recovery, .build, .peak, .peak, .taper],
        reference: PlanReferencePace(pace: "2:04,0 /500 m", detail: "2000 m em 8:16,0 · 12 out"))

    static var sessions: [PlanActionsSession] {
        [
            .init(date: d(27), shape: .intervals(reps: 6, meters: 500), status: .done),
            .init(date: d(28), shape: .rest),
            .init(date: d(29), shape: .steady(minutes: 30)),
            .init(date: d(31), shape: .intervals(reps: 4, meters: 1000)),
            .init(date: d(3, 11), shape: .steady(minutes: 25)),
            .init(date: d(5, 11), shape: .steady(minutes: 20)),
            .init(date: d(7, 11), shape: .intervals(reps: 3, meters: 500)),
        ]
    }
}
