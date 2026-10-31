import SwiftUI

enum SessionEditorKind: String, CaseIterable, Identifiable, Codable {
    case warmup, work, rest, cooldown
    var id: String { rawValue }

    var name: String {
        switch self {
        case .warmup: "Aquecimento"
        case .work: "Trabalho"
        case .rest: "Descanso"
        case .cooldown: "Desaquecimento"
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
    /// Fixed relative height in the Session Profile.
    var intensity: CGFloat {
        switch self {
        case .warmup: 0.45
        case .work: 1.0
        case .rest: 0.22
        case .cooldown: 0.35
        }
    }
}

enum SessionEditorDuration: Equatable, Codable {
    case time(seconds: Int)
    case distance(meters: Int)

    /// Estimated duration in seconds (distance at ~2:10/500 m).
    var secondsEstimated: Int {
        switch self {
        case .time(let s): s
        case .distance(let m): m * 130 / 500
        }
    }
    var text: String {
        switch self {
        case .time(let s): SessionEditorFormat.time(s)
        case .distance(let m): "\(m) m"
        }
    }
    var byDistance: Bool { if case .distance = self { true } else { false } }
}

enum SessionEditorTarget: Equatable, Codable {
    /// Offset in seconds per 500 m over the Reference Pace (range).
    case pace(from: Double, to: Double)
    case strokeRate(from: Int, to: Int)
    case heartRateZone(Int)
}

struct SessionEditorBlock: Identifiable, Equatable, Codable {
    var id = UUID()
    var kind: SessionEditorKind
    var duration: SessionEditorDuration
    var target: SessionEditorTarget?
    var text: String = ""
}

/// List item: standalone Block or "N×" Repeat of Blocks.
enum SessionEditorItem: Identifiable, Equatable, Codable {
    case block(SessionEditorBlock)
    case repeatGroup(id: UUID, times: Int, blocks: [SessionEditorBlock])

    var id: UUID {
        switch self {
        case .block(let b): b.id
        case .repeatGroup(let id, _, _): id
        }
    }
    var expanded: [SessionEditorBlock] {
        switch self {
        case .block(let b): [b]
        case .repeatGroup(_, let n, let blocks): Array(repeating: blocks, count: n).flatMap { $0 }
        }
    }
}

enum SessionEditorPhase: Equatable {
    case loading
    case editing
    case saving
    case errorSave
}

enum SessionEditorFormat {
    static func time(_ s: Int) -> String {
        s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s % 3600 / 60, s % 60)
                  : String(format: "%d:%02d", s / 60, s % 60)
    }
    static func pace(_ s: Double) -> String {
        let total = (s * 10).rounded() / 10
        let m = Int(total) / 60
        let remainder = total - Double(m * 60)
        return String(format: "%d:%04.1f", m, remainder).replacingOccurrences(of: ".", with: ",")
    }
    static func offset(_ d: Double) -> String {
        (d >= 0 ? "+" : "−") + String(format: "%g", abs(d))
    }
    /// Absolute Target derived from the Reference Pace (s/500 m).
    static func target(_ a: SessionEditorTarget, reference: Double) -> String {
        switch a {
        case .pace(let from, let to): "\(pace(reference + from))–\(pace(reference + to)) /500 m"
        case .strokeRate(let from, let to): "\(from)–\(to) spm"
        case .heartRateZone(let z): "Zona \(z)"
        }
    }
    static func targetRelative(_ a: SessionEditorTarget) -> String? {
        if case .pace(let from, let to) = a { return "ref \(offset(from)) a \(offset(to)) s" }
        return nil
    }
}

struct SessionEditorDraft: Equatable, Codable {
    var name: String
    var date: Date
    var timeOfDay: Date
    var instruction: String
    var items: [SessionEditorItem]
    /// Already completed Session: only text is editable, Targets stay frozen.
    var done: Bool
    var paceReference: Double
}
