import SwiftUI

enum WorkoutSummaryVariant: CaseIterable {
    case standard, test, free, partial, healthFailure
}

enum WorkoutSummaryResult {
    case onTarget, slow, fast

    var label: String {
        switch self { case .onTarget: String(localized: "On target"); case .slow: String(localized: "Slow"); case .fast: String(localized: "Fast") }
    }
    var icon: String {
        switch self { case .onTarget: "checkmark"; case .slow: "arrow.up"; case .fast: "arrow.down" }
    }
    var color: Color {
        switch self { case .onTarget: RW.Palette.positive; case .slow: RW.Palette.caution; case .fast: RW.Palette.info }
    }
}

struct WorkoutSummaryMetric: Identifiable {
    let id = UUID()
    let label: String
    let value: String
    var unit: String?
}

struct WorkoutSummaryBlock: Identifiable {
    let id = UUID()
    let name: String
    let time: String
    let result: WorkoutSummaryResult
    let detail: String
}

struct WorkoutSummaryPoint: Identifiable {
    let id = UUID()
    let second: Double
    /// Pace in seconds per 500 m.
    let pace: Double
}

struct WorkoutSummaryZone: Identifiable {
    let id: Int
    let time: String
    let fraction: Double
    var color: Color {
        [RW.Palette.zone1, RW.Palette.zone2, RW.Palette.zone3, RW.Palette.zone4, RW.Palette.zone5][id - 1]
    }
}

struct WorkoutSummaryData {
    var title = String(localized: "Workout completed")
    var statusLabel = String(localized: "Completed")
    var session = "Intervals 4 × 1000 m · 18:05"
    var metrics: [WorkoutSummaryMetric] = [
        .init(label: "Time", value: "44:12"),
        .init(label: "Distance", value: "7,640", unit: "m"),
        .init(label: "Avg pace", value: "2:12.4"),
        .init(label: "Avg HR", value: "148", unit: "bpm"),
        .init(label: "Stroke rate", value: "24", unit: "spm"),
        .init(label: "Energy", value: "512", unit: "kcal"),
    ]
    var targetLower = 126.0   // 2:06
    var targetUpper = 128.0   // 2:08
    var series: [WorkoutSummaryPoint] = zip(
        [0, 60, 120, 180, 240, 300, 420, 480, 540, 600, 660, 780, 840, 900, 960],
        [138, 130, 127, 126.5, 127, 140, 129, 126.5, 127.4, 140, 129, 128.9, 129.5, 140, 125.1]
    ).map { WorkoutSummaryPoint(second: $0, pace: $1) }
    var blocks: [WorkoutSummaryBlock] = [
        .init(name: "Interval 1", time: "4:13.6", result: .onTarget, detail: "2:06.8"),
        .init(name: "Interval 2", time: "4:14.8", result: .onTarget, detail: "2:07.4"),
        .init(name: "Interval 3", time: "4:17.8", result: .slow, detail: "+0.9 s"),
        .init(name: "Interval 4", time: "4:10.2", result: .fast, detail: "−0.9 s"),
    ]
    var zones: [WorkoutSummaryZone] = [
        .init(id: 1, time: "6:10", fraction: 0.14), .init(id: 2, time: "14:40", fraction: 0.33),
        .init(id: 3, time: "11:20", fraction: 0.26), .init(id: 4, time: "9:50", fraction: 0.22),
        .init(id: 5, time: "2:12", fraction: 0.05),
    ]
    var personalBest: String? = "Best 1000 m: 3:58.2"
    var showsTargets = true
    var onTargetSummary = "3 of 4 intervals on target"
    var partialInfo: String?
    var testTime: String?
    var healthFailure = false

    static func mock(_ v: WorkoutSummaryVariant) -> WorkoutSummaryData {
        var d = WorkoutSummaryData()
        switch v {
        case .standard: break
        case .test:
            d.session = "2000 m test · 07:48"
            d.testTime = "8:16.0"
            d.personalBest = nil
        case .free:
            d.session = "Free Workout · 30:00"
            d.showsTargets = false
            d.blocks = []
        case .partial:
            d.statusLabel = "Partial"
            d.partialInfo = "2 of 4 work Blocks completed"
            d.blocks = Array(d.blocks.prefix(2))
            d.onTargetSummary = "2 of 2 intervals on target"
            d.personalBest = nil
        case .healthFailure:
            d.healthFailure = true
        }
        return d
    }
}
