import SwiftUI

enum SessionDetailBlockKind {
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
    /// Relative height (design-system/components/SessionProfile).
    var intensity: CGFloat {
        switch self {
        case .warmup: 0.45
        case .work: 1.0
        case .rest: 0.22
        case .cooldown: 0.35
        }
    }
}

struct SessionDetailBlock: Identifiable {
    let id = UUID()
    let kind: SessionDetailBlockKind
    /// Already formatted title, e.g. "Work · 1000 m".
    let title: String
    let targets: [SessionDetailTarget]
    /// Absolute Target, e.g. "Pace 2:06–2:08 · 24–26 spm".
    var target: String? { targets.isEmpty ? nil : targets.map(\.text).joined(separator: " · ") }
    /// Formatted duration (with "≈" when by distance).
    let duration: String
    /// Estimated duration in seconds, for the Session Profile.
    let seconds: Double
}

/// One Target of a Block, with its texts for the Block list (`text`) and for the Today chips (`name` and `value`).
struct SessionDetailTarget {
    enum Kind { case pace, heartRate, strokeRate, effort }
    let kind: Kind
    let value: String
    let text: String

    var name: String {
        switch kind {
        case .pace: String(localized: "Pace")
        case .heartRate: String(localized: "HR")
        case .strokeRate: String(localized: "Stroke rate")
        case .effort: String(localized: "Effort")
        }
    }

    static func pace(_ v: String) -> Self { .init(kind: .pace, value: v, text: String(localized: "Pace \(v)")) }
    static func heartRate(_ v: String) -> Self { .init(kind: .heartRate, value: v, text: String(localized: "HR \(v)")) }
    static func strokeRate(_ v: String) -> Self { .init(kind: .strokeRate, value: "\(v) spm", text: "\(v) spm") }
    static func effort(_ v: String) -> Self { .init(kind: .effort, value: v.lowercased(), text: v) }
}

extension SessionDetailTarget {
    init(_ t: SessionEditorTarget, reference: Double) {
        let text = SessionEditorFormat.target(t, reference: reference)
        let kind: Kind = switch t {
        case .pace: .pace
        case .strokeRate: .strokeRate
        case .heartRateZone: .heartRate
        }
        self.init(kind: kind, value: text, text: text)
    }
}

enum SessionDetailItem: Identifiable {
    case block(SessionDetailBlock)
    case repeatGroup(times: Int, blocks: [SessionDetailBlock])

    var id: UUID {
        switch self {
        case .block(let b): b.id
        case .repeatGroup(_, let blocks): blocks.first?.id ?? UUID()
        }
    }
}

enum SessionDetailStatus {
    case pending, done, partial, skipped

    var name: String {
        switch self {
        case .pending: String(localized: "Pending")
        case .done: String(localized: "Completed")
        case .partial: String(localized: "Partial")
        case .skipped: String(localized: "Skipped")
        }
    }
    var symbol: String {
        switch self {
        case .pending: "circle"
        case .done: "checkmark"
        case .partial: "circle.lefthalf.filled"
        case .skipped: "minus"
        }
    }
    var color: Color {
        switch self {
        case .pending: RW.Palette.ink3
        case .done: RW.Palette.positive
        case .partial: RW.Palette.caution
        case .skipped: RW.Palette.ink3
        }
    }
    var colorBackground: Color {
        switch self {
        case .pending, .skipped: RW.Palette.surface2
        case .done: RW.Palette.positiveSoft
        case .partial: RW.Palette.cautionSoft
        }
    }
}

struct SessionDetailDate {
    var date: String
    var week: String
    var title: String
    var status: SessionDetailStatus
    var isTest: Bool
    var duration: String
    var distance: String
    var distanceWork: String
    /// nil = no Reference Pace yet.
    var paceReference: String?
    var items: [SessionDetailItem]
    var instructions: String?

    /// Blocks with Repeats unrolled.
    var blocksExpanded: [SessionDetailBlock] {
        items.flatMap { item -> [SessionDetailBlock] in
            switch item {
            case .block(let b): [b]
            case .repeatGroup(let n, let blocks): Array(repeating: blocks, count: n).flatMap { $0 }
            }
        }
    }

    /// Text description for VoiceOver.
    var descriptionProfile: String {
        items.map { item -> String in
            switch item {
            case .block(let b): "\(b.title.lowercased())"
            case .repeatGroup(let n, let blocks):
                String(localized: "\(n) times \(RWFormat.list(blocks.map { $0.title.lowercased() }))")
            }
        }.joined(separator: ", ")
    }

    /// The Test Session can only be removed if a Reference Pace already exists.
    var canRemove: Bool { isTest && paceReference != nil }
    var canStart: Bool { status == .pending }
    var hasWorkout: Bool { status == .done || status == .partial }
}

// MARK: - Default content by Session shape

extension SessionDetailDate {
    private static func block(_ kind: SessionDetailBlockKind, _ measure: String?, _ targets: [SessionDetailTarget],
                              _ duration: String, _ secs: Double) -> SessionDetailBlock {
        SessionDetailBlock(kind: kind, title: measure.map { "\(kind.name) · \($0)" } ?? kind.name,
                           targets: targets, duration: duration, seconds: secs)
    }

    private static var easy: SessionDetailTarget { .effort(String(localized: "Easy rowing")) }
    private static var warmupPace: [SessionDetailTarget] { [.pace("2:24"), .effort("ref +20 s")] }
    private static var workPace: [SessionDetailTarget] { [.pace("2:06–2:08"), .strokeRate("24–26")] }

    static var intervals: SessionDetailDate {
        SessionDetailDate(
            date: RWFormat.fullDate(PlanActionsCalendar.date(2026, 10, 31)), week: String(localized: "Week \(3)"),
            title: PlanActionsShape.intervals(reps: 4, meters: 1000).fullName,
            status: .pending, isTest: false,
            duration: "≈ 44 min", distance: RWFormat.meters(7600), distanceWork: RWFormat.meters(4000),
            paceReference: "\(RWFormat.pace(124)) /500 m",
            items: [
                .block(block(.warmup, nil, warmupPace, "10:00", 600)),
                .repeatGroup(times: 4, blocks: [
                    block(.work, "1000 m", workPace, "≈ 4:14", 254),
                    block(.rest, "3:00", [easy], "3:00", 180),
                ]),
                .block(block(.cooldown, nil, [.heartRate("Z1–Z2")], "8:00", 480)),
            ],
            instructions: String(localized: "Rower at resistance 6. Hold the same pace from the first interval to the last."))
    }

    static var done: SessionDetailDate { with(.done) }
    static var partial: SessionDetailDate { with(.partial) }
    static var skipped: SessionDetailDate { with(.skipped) }
    private static func with(_ status: SessionDetailStatus) -> SessionDetailDate { var d = intervals; d.status = status; return d }

    static var test: SessionDetailDate {
        SessionDetailDate(
            date: RWFormat.fullDate(PlanActionsCalendar.date(2026, 11, 2)), week: String(localized: "Week \(1)"),
            title: PlanActionsShape.test.fullName,
            status: .pending, isTest: true,
            duration: "≈ 28 min", distance: RWFormat.meters(3500), distanceWork: RWFormat.meters(2000),
            paceReference: "\(RWFormat.pace(124)) /500 m",
            items: [
                .block(block(.warmup, nil, [.heartRate("Z1–Z2")], "12:00", 720)),
                .block(block(.rest, "3:00", [easy], "3:00", 180)),
                .block(block(.work, "2000 m", [.effort(String(localized: "Maximum effort"))], "≈ 8:20", 500)),
                .block(block(.cooldown, nil, [.heartRate("Z1")], "6:00", 360)),
            ],
            instructions: String(localized: "Rower at resistance 5. Start controlled and speed up over the last 500 m."))
    }

    static var testNoReference: SessionDetailDate { var d = test; d.paceReference = nil; return d }
}

// MARK: - Lookup by identity (mock)

extension SessionDetailDate {
    /// Well-known id for the Session shown on Today.
    static let todayID = UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!

    /// Mock Session for a tapped item: a Plan row id, or `todayID`. Unknown ids fall back to `.intervals`.
    static func mock(for id: UUID) -> SessionDetailDate {
        if id == todayID { return .intervals }
        let groups = [PlanMock.active, PlanMock.continuous].flatMap { state -> [PlanWeekGroup] in
            if case .active(let plan) = state { plan.groups } else { [] }
        }
        for group in groups {
            guard let row = group.rows.first(where: { $0.id == id }) else { continue }
            return fromPlanRow(row, week: group.number)
        }
        return .intervals
    }

    static func fromPlanRow(_ row: PlanSessionRow, week: Int) -> SessionDetailDate {
        var d: SessionDetailDate = row.status == .test ? .test : .intervals
        d.date = "\(row.weekday), \(row.dayNumber)"
        d.week = String(localized: "Week \(week)")
        d.title = row.summary.isEmpty ? row.title : "\(row.title) \(row.summary)"
        switch row.status {
        case .done: d.status = .done
        case .partial: d.status = .partial
        case .skipped: d.status = .skipped
        default: d.status = .pending
        }
        guard row.status != .test else { return d }
        switch row.shape {
        case .steady(let minutes):
            d.items = [
                .block(block(.warmup, nil, [.heartRate("Z1")], "5:00", 300)),
                .block(block(.work, "\(minutes) min", [.heartRate("Z2"), .strokeRate("18–20")], "\(minutes):00", Double(minutes * 60))),
                .block(block(.cooldown, nil, [.heartRate("Z1")], "5:00", 300)),
            ]
            d.duration = "≈ \(minutes + 10) min"
            d.distance = RWFormat.meters((minutes + 10) * 150)
            d.distanceWork = RWFormat.meters(minutes * 150)
        case .intervals(let reps, let meters):
            let workSeconds = Double(meters) / 500 * 127
            d.items = [
                .block(block(.warmup, nil, warmupPace, "10:00", 600)),
                .repeatGroup(times: reps, blocks: [
                    block(.work, "\(meters) m", workPace, "≈ \(clock(workSeconds))", workSeconds),
                    block(.rest, "2:00", [easy], "2:00", 120),
                ]),
                .block(block(.cooldown, nil, [.heartRate("Z1–Z2")], "8:00", 480)),
            ]
            let total = 1080 + Double(reps) * (workSeconds + 120)
            d.duration = "≈ \(Int(total / 60)) min"
            d.distance = RWFormat.meters(reps * meters + 3000)
            d.distanceWork = RWFormat.meters(reps * meters)
        case .test, .rest, nil:
            break
        }
        return d
    }

    private static func clock(_ seconds: Double) -> String {
        String(format: "%d:%02d", Int(seconds) / 60, Int(seconds) % 60)
    }
}
