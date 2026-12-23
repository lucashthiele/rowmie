import SwiftUI

/// Screen 9. Create Plan — Catalog. Local types (prefix `CreatePlanCatalog`).

enum CreatePlanCatalogBlockKind {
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
    var name: String {
        switch self {
        case .warmup: String(localized: "warm-up")
        case .work: String(localized: "work")
        case .rest: String(localized: "rest")
        case .cooldown: String(localized: "cool-down")
        }
    }
}

struct CreatePlanCatalogBlock: Hashable {
    let kind: CreatePlanCatalogBlockKind
    let minutes: Double
}

enum CreatePlanCatalogDateKind { case start, race }

enum CreatePlanCatalogPhase: String, CaseIterable {
    case base, development, specific, taper

    var name: String {
        switch self {
        case .base: String(localized: "Base")
        case .development: String(localized: "Development")
        case .specific: String(localized: "Specific")
        case .taper: String(localized: "Taper")
        }
    }

    var color: Color {
        switch self {
        case .base: RW.Palette.blockWarmup
        case .development: RW.Palette.accent
        case .specific: RW.Palette.lake
        case .taper: RW.Palette.positive
        }
    }
}

struct CreatePlanCatalogTemplate: Identifiable, Hashable {
    let id: String
    let name: String
    let goal: String
    let description: String
    let weeks: Int
    let dateKind: CreatePlanCatalogDateKind
    let frequencies: [Int]
    let frequencyDefault: Int
    let profile: [CreatePlanCatalogBlock]
    let sessionTypical: String
    let phases: [CreatePlanCatalogPhase]   // one per week

    var planName: String { goal.isEmpty ? name : "\(name) — \(goal.lowercased())" }
    var durationText: String { String(localized: "\(weeks) wk") }

    static let catalog: [CreatePlanCatalogTemplate] = [
        .init(id: "iniciante", name: String(localized: "Beginner"), goal: String(localized: "First 5000 m"),
              description: String(localized: "Builds the habit and the aerobic base. Sessions at a comfortable pace, with short Repeats that grow every week up to a continuous 5000 m."),
              weeks: 6, dateKind: .start, frequencies: [2, 3], frequencyDefault: 3,
              profile: [.init(kind: .warmup, minutes: 5), .init(kind: .work, minutes: 4), .init(kind: .rest, minutes: 2),
                       .init(kind: .work, minutes: 4), .init(kind: .rest, minutes: 2), .init(kind: .work, minutes: 4),
                       .init(kind: .cooldown, minutes: 5)],
              sessionTypical: String(localized: "3 × 4 min with 2 min rest"),
              phases: [.base, .base, .development, .development, .specific, .taper]),
        .init(id: "2000", name: "2000 m", goal: String(localized: "Improve your time"),
              description: String(localized: "Prepares you for a 2000 m race with Repeats at race Target, threshold work and a final Test Session. The Plan is worked out backwards from the race date."),
              weeks: 8, dateKind: .race, frequencies: [3, 4], frequencyDefault: 3,
              profile: [.init(kind: .warmup, minutes: 10), .init(kind: .work, minutes: 4), .init(kind: .rest, minutes: 3),
                       .init(kind: .work, minutes: 4), .init(kind: .rest, minutes: 3), .init(kind: .work, minutes: 4),
                       .init(kind: .rest, minutes: 3), .init(kind: .work, minutes: 4), .init(kind: .cooldown, minutes: 8)],
              sessionTypical: String(localized: "4 × 1000 m with 3 min rest"),
              phases: [.base, .base, .development, .development, .specific, .specific, .taper, .taper]),
        .init(id: "resistencia", name: String(localized: "Endurance"), goal: String(localized: "Continuous conditioning"),
              description: String(localized: "Long zone 2 Sessions to build your conditioning, with one harder day a week. No race: the Plan starts on the date you choose."),
              weeks: 8, dateKind: .start, frequencies: [2, 3, 4], frequencyDefault: 3,
              profile: [.init(kind: .warmup, minutes: 8), .init(kind: .work, minutes: 30), .init(kind: .cooldown, minutes: 7)],
              sessionTypical: String(localized: "30 min continuous in zone 2"),
              phases: [.base, .base, .base, .development, .development, .development, .specific, .taper]),
    ]
}

enum CreatePlanCatalogStep: Hashable, CaseIterable {
    case template, frequency, dates, pace, previa, calendar

    var title: String {
        switch self {
        case .template: String(localized: "Choose a template")
        case .frequency: String(localized: "Frequency and days")
        case .dates: String(localized: "Dates")
        case .pace: String(localized: "Reference Pace")
        case .previa: String(localized: "Preview")
        case .calendar: String(localized: "Calendar")
        }
    }
}

enum CreatePlanCatalogCreation: Equatable {
    case idle, creating, failed(String)
}

enum CreatePlanCatalogFormat {
    static func date(_ d: Date) -> String { RWFormat.longDate(d) }
    static func dayShort(_ weekday: Int) -> String { RWFormat.weekdayShort(weekday) }
    static func dayLongo(_ weekday: Int) -> String { RWFormat.weekdayLong(weekday) }
    static func pace(_ seconds: Int) -> String {
        String(format: "%d:%02d /500 m", seconds / 60, seconds % 60)
    }
}
