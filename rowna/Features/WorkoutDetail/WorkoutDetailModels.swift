import SwiftUI

enum WorkoutDetailVariant: CaseIterable {
    case standard, free, noHeartRate, healthFailure
}

enum WorkoutDetailResult {
    case onTarget, slow, fast

    var label: String {
        switch self { case .onTarget: "No alvo"; case .slow: "Lento"; case .fast: "Rápido" }
    }
    var icon: String {
        switch self { case .onTarget: "checkmark"; case .slow: "arrow.up"; case .fast: "arrow.down" }
    }
    var color: Color {
        switch self { case .onTarget: RW.Palette.positive; case .slow: RW.Palette.caution; case .fast: RW.Palette.info }
    }
}

enum WorkoutDetailBlockKind {
    case warmup, work, rest, cooldown

    var label: String {
        switch self {
        case .warmup: "Aquecimento"; case .work: "Trabalho"
        case .rest: "Descanso"; case .cooldown: "Desaquecimento"
        }
    }
    var color: Color {
        switch self {
        case .warmup: RW.Palette.blockWarmup; case .work: RW.Palette.blockWork
        case .rest: RW.Palette.blockRest; case .cooldown: RW.Palette.blockCooldown
        }
    }
}

struct WorkoutDetailMetric: Identifiable {
    let id = UUID()
    let label: String
    let value: String
    var unit: String?
}

/// Chart background band: one Block on the time axis (seconds).
struct WorkoutDetailBand: Identifiable {
    let id = UUID()
    let kind: WorkoutDetailBlockKind
    let start: Double
    let end: Double
}

struct WorkoutDetailBlock: Identifiable {
    let id = UUID()
    let name: String
    let time: String
    let target: String
    /// nil = Block without a Target (warm-up, rest…).
    let result: WorkoutDetailResult?
    let detail: String
}

struct WorkoutDetailPoint: Identifiable {
    let id = UUID()
    let second: Double
    let value: Double
}

struct WorkoutDetailZone: Identifiable {
    let id: Int
    let range: String
    let time: String
    let fraction: Double
    var color: Color {
        [RW.Palette.zone1, RW.Palette.zone2, RW.Palette.zone3, RW.Palette.zone4, RW.Palette.zone5][id - 1]
    }
}

enum WorkoutDetailHealth {
    case saved, failed
}

struct WorkoutDetailData {
    var date = "Sábado, 25 de out. · 18:05"
    var session = "Intervalos 4 × 1000 m"
    var statusLabel = "Realizada"
    var health: WorkoutDetailHealth = .saved
    var metrics: [WorkoutDetailMetric] = [
        .init(label: "Tempo", value: "44:12"),
        .init(label: "Distância", value: "7.640", unit: "m"),
        .init(label: "Pace médio", value: "2:12,4"),
        .init(label: "FC média", value: "148", unit: "bpm"),
        .init(label: "Stroke rate", value: "24", unit: "spm"),
        .init(label: "Energia", value: "512", unit: "kcal"),
    ]
    var bands: [WorkoutDetailBand] = [
        .init(kind: .warmup, start: 0, end: 240),
        .init(kind: .work, start: 240, end: 500),
        .init(kind: .rest, start: 500, end: 620),
        .init(kind: .work, start: 620, end: 880),
        .init(kind: .rest, start: 880, end: 1000),
        .init(kind: .work, start: 1000, end: 1260),
        .init(kind: .rest, start: 1260, end: 1380),
        .init(kind: .work, start: 1380, end: 1630),
        .init(kind: .cooldown, start: 1630, end: 1900),
    ]
    var paceTargetLower = 126.0
    var paceTargetUpper = 128.0
    var pace = WorkoutDetailData.series(
        [0, 120, 240, 300, 420, 500, 560, 620, 700, 800, 880, 940, 1000, 1100, 1200, 1260, 1320, 1380, 1480, 1600, 1630, 1760, 1900],
        [140, 136, 128, 126.5, 127, 150, 150, 128.5, 127, 127.6, 150, 150, 129, 130, 129.5, 150, 150, 125.5, 125, 125.3, 142, 146, 150])
    var strokeRate = WorkoutDetailData.series(
        [0, 120, 240, 300, 420, 500, 620, 800, 880, 1000, 1200, 1260, 1380, 1600, 1630, 1900],
        [20, 21, 26, 27, 27, 18, 27, 28, 18, 28, 27, 18, 29, 29, 20, 18])
    var heartRate: [WorkoutDetailPoint]? = WorkoutDetailData.series(
        [0, 120, 240, 420, 500, 620, 800, 880, 1000, 1200, 1260, 1380, 1600, 1630, 1900],
        [105, 128, 150, 164, 150, 160, 168, 152, 166, 170, 154, 174, 178, 150, 118])
    var blocks: [WorkoutDetailBlock] = [
        .init(name: "Tiro 1", time: "4:13,6", target: "2:06–2:08", result: .onTarget, detail: "2:06,8"),
        .init(name: "Tiro 2", time: "4:14,8", target: "2:06–2:08", result: .onTarget, detail: "2:07,4"),
        .init(name: "Tiro 3", time: "4:17,8", target: "2:06–2:08", result: .slow, detail: "+0,9 s"),
        .init(name: "Tiro 4", time: "4:10,2", target: "2:06–2:08", result: .fast, detail: "−0,9 s"),
    ]
    var zones: [WorkoutDetailZone] = [
        .init(id: 1, range: "< 120", time: "6:10", fraction: 0.14),
        .init(id: 2, range: "120–139", time: "14:40", fraction: 0.33),
        .init(id: 3, range: "140–159", time: "11:20", fraction: 0.26),
        .init(id: 4, range: "160–174", time: "9:50", fraction: 0.22),
        .init(id: 5, range: "≥ 175", time: "2:12", fraction: 0.05),
    ]
    var showsTargets = true
    var onTargetSummary = "2 de 4 tiros no alvo"

    private static func series(_ x: [Double], _ y: [Double]) -> [WorkoutDetailPoint] {
        zip(x, y).map { WorkoutDetailPoint(second: $0, value: $1) }
    }

    static func mock(_ v: WorkoutDetailVariant) -> WorkoutDetailData {
        var d = WorkoutDetailData()
        switch v {
        case .standard: break
        case .free:
            d.session = "Treino livre"
            d.statusLabel = "Treino livre"
            d.showsTargets = false
            d.blocks = []
            d.bands = []
        case .noHeartRate:
            d.heartRate = nil
            d.zones = []
            d.metrics[3] = .init(label: "FC média", value: "—")
        case .healthFailure:
            d.health = .failed
        }
        return d
    }
}

// MARK: - Lookup by identity (mock)

extension WorkoutDetailData {
    /// Well-known id for the Workout shown on Today.
    static let todayID = UUID(uuidString: "00000000-0000-0000-0000-0000000000B1")!

    /// Mock Workout for a tapped item: a history item id, a Personal Best mark id, or `todayID`.
    static func mock(for id: UUID) -> WorkoutDetailData {
        if id == todayID { return .mock(.standard) }
        if let item = WorkoutHistoryMock.items.first(where: { $0.id == id }) {
            var d = named(item.sessionName, date: item.date)
            d.metrics[0] = .init(label: "Tempo", value: WorkoutHistoryFormat.duration(item.durationSeconds))
            d.metrics[1] = .init(label: "Distância", value: String(item.distanceMeters), unit: "m")
            d.metrics[2] = .init(label: "Pace médio", value: String(format: "%d:%02d", item.paceSeconds / 60, item.paceSeconds % 60))
            if item.status == .partial { d.statusLabel = "Parcial" }
            return d
        }
        let marks = [PersonalBestDetailMock.current] + PersonalBestDetailMock.previous
        if let mark = marks.first(where: { $0.id == id }) {
            return named(mark.sourceWorkout, date: mark.date)
        }
        return .mock(.standard)
    }

    private static func named(_ name: String?, date: Date) -> WorkoutDetailData {
        var d = WorkoutDetailData.mock(name == nil ? .free : .standard)
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_BR")
        f.dateFormat = "EEEE, d 'de' MMM. · HH:mm"
        d.date = f.string(from: date).capitalized
        guard let name else { return d }
        d.session = name
        if !name.localizedCaseInsensitiveContains("interval") {
            d.blocks = []
            d.showsTargets = false
        }
        return d
    }
}
