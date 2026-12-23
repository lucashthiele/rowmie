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
        case .intervals: String(localized: "Intervals")
        case .steady: String(localized: "Steady Row")
        case .test: String(localized: "Test Session")
        case .rest: String(localized: "Rest")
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
    var fullName: String { summary.isEmpty ? title : "\(title) \(summary)" }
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
    /// Only in Plans saved before `raceDate` existed.
    var raceText: String?
    var daysPerWeek: Int
    /// Calendar weekday numbers (Sunday = 1 ... Saturday = 7).
    var weekdays: Set<Int>
    var phases: [PlanPhase]
    var reference: PlanReferencePace
    /// Reference Pace in seconds per 500 m when known (nil: the Plan starts with a test Session).
    var referenceSeconds: Int? = nil
    /// Catalog template the name and goal come from (nil: written by the athlete).
    var templateID: String? = nil
    var raceDate: Date? = nil

    func phase(ofWeek n: Int) -> PlanPhase {
        phases.isEmpty ? .base : phases[min(max(n, 1), phases.count) - 1]
    }
}

// MARK: - Texts in the app's language

extension PlanActionsPlan {
    private var template: CreatePlanCatalogTemplate? {
        templateID.flatMap { id in CreatePlanCatalogTemplate.catalog.first { $0.id == id } }
    }
    var displayName: String { template?.planName ?? name }
    var displayGoal: String { template?.goal ?? goal }
    var displayRace: String? { raceDate.map { String(localized: "race \(RWFormat.shortDate($0))") } ?? raceText }
    var displayReference: PlanReferencePace {
        referenceSeconds != nil || reference.pace == PlanFactory.noPace ? PlanFactory.reference(seconds: referenceSeconds) : reference
    }

    /// Name and goal the Catalog wrote, in Portuguese, before the app was translated.
    private static let legacyTexts = [
        "iniciante": ("Iniciante — primeiros 5000 m", "Primeiros 5000 m"), // pt-legacy
        "2000": ("2000 m — melhorar o tempo", "Melhorar o tempo"), // pt-legacy
        "resistencia": ("Resistência — condicionamento contínuo", "Condicionamento contínuo"), // pt-legacy
    ]

    /// Recognizes the texts of a Plan saved before the translation, so they follow the app's language too.
    mutating func adoptGeneratedTexts() {
        if templateID == nil {
            templateID = Self.legacyTexts.first { $0.value == (name, goal) }?.key
        }
        let cal = PlanActionsCalendar.cal
        if raceDate == nil, let raceText, let end = cal.date(byAdding: .weekOfYear, value: totalWeeks, to: start),
           raceText.hasPrefix("prova \(cal.component(.day, from: end)) ") { // pt-legacy
            raceDate = end
        }
    }
}

enum PlanActionsCalendar {
    static var cal: Calendar { RWFormat.calendar }

    static func date(_ y: Int, _ m: Int, _ d: Int) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d))!
    }
    static func weekStart(of d: Date) -> Date { cal.dateInterval(of: .weekOfYear, for: d)!.start }
    /// Position of a Calendar weekday in the region's week (0...6).
    static func position(ofWeekday w: Int) -> Int { RWFormat.position(ofWeekday: w) }

    static func short(_ d: Date) -> String { RWFormat.weekdayShort(cal.component(.weekday, from: d)) }
    static func long(_ d: Date) -> String { RWFormat.weekdayLong(cal.component(.weekday, from: d)) }
}

enum PlanActionsMock {
    private static func d(_ day: Int, _ month: Int = 10) -> Date { PlanActionsCalendar.date(2026, month, day) }

    /// "Today" for the mock data: Saturday, 31 Oct 2026.
    static let today = d(31)

    static let plan = PlanActionsPlan(
        name: "2000 m — improve your time",
        goal: "2000 m — improve your time",
        start: d(12), totalWeeks: 8, raceText: "race Dec 21", daysPerWeek: 3,
        weekdays: [3, 5, 7],
        phases: [.base, .base, .build, .recovery, .build, .peak, .peak, .taper],
        reference: PlanReferencePace(pace: "2:04.0 /500 m", detail: "2000 m in 8:16.0 · Oct 12"))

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
