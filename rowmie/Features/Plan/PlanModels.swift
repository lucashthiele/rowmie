import SwiftUI

// MARK: - Local models for the Plan screen (Plan prefix to avoid collisions)

enum PlanPhase: String, CaseIterable, Codable {
    case base, build, recovery, peak, taper

    var name: String {
        switch self {
        case .base: String(localized: "Base")
        case .build: String(localized: "Build")
        case .recovery: String(localized: "Recovery")
        case .peak: String(localized: "Peak")
        case .taper: String(localized: "Taper")
        }
    }
    var color: Color {
        switch self {
        case .base: RW.Palette.blockCooldown
        case .build: RW.Palette.accent
        case .recovery: RW.Palette.blockRest
        case .peak: RW.Palette.zone5
        case .taper: RW.Palette.blockWarmup
        }
    }
    var intensity: CGFloat {
        switch self {
        case .base: 0.4
        case .build: 0.7
        case .recovery: 0.3
        case .peak: 1.0
        case .taper: 0.5
        }
    }
}

enum PlanBlockKind {
    case warmup, work, rest, cooldown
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

struct PlanBlock: Identifiable {
    let id = UUID()
    let kind: PlanBlockKind
    let weight: Double
}

enum PlanStatus {
    case done, pending, today, test, partial, skipped

    var text: String {
        switch self {
        case .done: String(localized: "Completed")
        case .pending: String(localized: "Pending")
        case .today: String(localized: "Today")
        case .test: String(localized: "Test Session")
        case .partial: String(localized: "Partial")
        case .skipped: String(localized: "Skipped")
        }
    }
    var symbol: String {
        switch self {
        case .done: "checkmark"
        case .pending: "circle.dashed"
        case .today: "circle.fill"
        case .test: "stopwatch"
        case .partial: "circle.lefthalf.filled"
        case .skipped: "minus"
        }
    }
    var fg: Color {
        switch self {
        case .done: RW.Palette.positive
        case .pending: RW.Palette.ink2
        case .today: RW.Palette.accent
        case .test: RW.Palette.lake
        case .partial: RW.Palette.caution
        case .skipped: RW.Palette.ink3
        }
    }
    var bg: Color {
        switch self {
        case .done: RW.Palette.positiveSoft
        case .pending: RW.Palette.surface2
        case .today: RW.Palette.accentSoft
        case .test: RW.Palette.lakeSoft
        case .partial: RW.Palette.cautionSoft
        case .skipped: RW.Palette.surface2
        }
    }
}

struct PlanSessionRow: Identifiable {
    var id = UUID()
    let dayNumber: Int
    let weekday: String      // "Tue"
    let title: String
    let summary: String      // "6 × 500 m"
    let blocks: [PlanBlock]
    let status: PlanStatus
    /// Rest day: no Session, shown in ink-3.
    var isRest: Bool = false
    /// What the Session Detail is built from (nil in mock rows).
    var shape: PlanActionsShape? = nil
}

struct PlanWeekGroup: Identifiable {
    let id = UUID()
    let number: Int
    let phase: PlanPhase
    let countText: String    // count label, e.g. "1 of 3"
    let rows: [PlanSessionRow]
    let isCurrent: Bool
}

struct PlanWeekChip: Identifiable {
    let id: Int              // week number
    let phase: PlanPhase
    let isCurrent: Bool
    let isPast: Bool
}

struct PlanReferencePace: Codable {
    let pace: String
    let detail: String
}

struct PlanActive {
    let subtitle: String
    let progressTitle: String   // e.g. "Week 3 of 8" or "Week 3"
    let progressTrailing: String? // e.g. "race Dec 21"; nil if continuous
    let weeks: [PlanWeekChip] // empty on a continuous Plan
    let reference: PlanReferencePace
    let groups: [PlanWeekGroup]
}

enum PlanState {
    case active(PlanActive)
    case empty
}

enum PlanMock {
    private static func b(_ k: PlanBlockKind, _ w: Double) -> PlanBlock { .init(kind: k, weight: w) }
    private static let intervals: [PlanBlock] = [b(.warmup, 2), b(.work, 1), b(.rest, 0.5), b(.work, 1), b(.rest, 0.5), b(.work, 1), b(.cooldown, 1.5)]
    private static let steady: [PlanBlock] = [b(.warmup, 1), b(.work, 4), b(.cooldown, 1)]

    private static let reference = PlanReferencePace(pace: "2:04.0 /500 m", detail: "2000 m in 8:16.0 · Oct 12")

    static let active = PlanState.active(PlanActive(
        subtitle: "2000 m — improve your time · 3 days per week",
        progressTitle: "Week 3 of 8",
        progressTrailing: "race Dec 21",
        weeks: (1...8).map { n in
            let phase: PlanPhase = [.base, .base, .build, .recovery, .build, .peak, .peak, .taper][n - 1]
            return PlanWeekChip(id: n, phase: phase, isCurrent: n == 3, isPast: n < 3)
        },
        reference: reference,
        groups: [
            PlanWeekGroup(number: 3, phase: .build, countText: "1 of 3", rows: [
                .init(dayNumber: 27, weekday: "Tue", title: "Intervals", summary: "6 × 500 m", blocks: intervals, status: .done),
                .init(dayNumber: 28, weekday: "Wed", title: "Rest", summary: "", blocks: [], status: .pending, isRest: true),
                .init(dayNumber: 29, weekday: "Thu", title: "Steady Row", summary: "30 min", blocks: steady, status: .pending),
                .init(dayNumber: 31, weekday: "Sat", title: "Intervals", summary: "4 × 1000 m", blocks: intervals, status: .today),
            ], isCurrent: true),
            PlanWeekGroup(number: 4, phase: .recovery, countText: "3 Sessions", rows: [
                .init(dayNumber: 3, weekday: "Tue", title: "Steady Row", summary: "25 min", blocks: steady, status: .pending),
                .init(dayNumber: 5, weekday: "Thu", title: "Steady Row", summary: "20 min", blocks: steady, status: .pending),
                .init(dayNumber: 7, weekday: "Sat", title: "Intervals", summary: "3 × 500 m", blocks: intervals, status: .pending),
            ], isCurrent: false),
        ]))

    /// Continuous-duration Plan (Endurance): no race, only the current and upcoming weeks.
    static let continuous = PlanState.active(PlanActive(
        subtitle: "Endurance — conditioning · 3 days per week",
        progressTitle: "Week 5",
        progressTrailing: nil,
        weeks: [],
        reference: reference,
        groups: [
            PlanWeekGroup(number: 5, phase: .base, countText: "1 of 3", rows: [
                .init(dayNumber: 27, weekday: "Tue", title: "Steady Row", summary: "40 min", blocks: steady, status: .done),
                .init(dayNumber: 29, weekday: "Thu", title: "Steady Row", summary: "45 min", blocks: steady, status: .pending),
                .init(dayNumber: 31, weekday: "Sat", title: "Steady Row", summary: "50 min", blocks: steady, status: .today),
            ], isCurrent: true),
            PlanWeekGroup(number: 6, phase: .base, countText: "3 Sessions", rows: [
                .init(dayNumber: 3, weekday: "Tue", title: "Steady Row", summary: "45 min", blocks: steady, status: .pending),
            ], isCurrent: false),
        ]))
}
