import SwiftUI

enum SessionDetailBlockKind {
    case warmup, work, rest, cooldown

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
    /// Already formatted title, e.g. "Trabalho · 1000 m".
    let title: String
    /// Absolute Target, e.g. "Pace 2:06–2:08 · 24–26 spm".
    let target: String?
    /// Formatted duration (with "≈" when by distance).
    let duration: String
    /// Estimated duration in seconds, for the Session Profile.
    let seconds: Double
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
        case .pending: "Pendente"
        case .done: "Realizada"
        case .partial: "Parcial"
        case .skipped: "Pulada"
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
                "\(n) vezes " + blocks.map { $0.title.lowercased() }.joined(separator: " e ")
            }
        }.joined(separator: ", ")
    }

    /// The Test Session can only be removed if a Reference Pace already exists.
    var canRemove: Bool { isTest && paceReference != nil }
    var canStart: Bool { status == .pending }
    var hasWorkout: Bool { status == .done || status == .partial }
}

// MARK: - Mock

extension SessionDetailDate {
    private static func block(_ kind: SessionDetailBlockKind, _ title: String, _ target: String?, _ duration: String, _ secs: Double) -> SessionDetailBlock {
        SessionDetailBlock(kind: kind, title: title, target: target, duration: duration, seconds: secs)
    }

    static let intervals = SessionDetailDate(
        date: "sábado, 31 out", week: "Semana 3", title: "Intervalos 4 × 1000 m",
        status: .pending, isTest: false,
        duration: "≈ 44 min", distance: "7.600 m", distanceWork: "4.000 m",
        paceReference: "2:04,0 /500 m",
        items: [
            .block(block(.warmup, "Aquecimento", "Pace 2:24 · ref +20 s", "10:00", 600)),
            .repeatGroup(times: 4, blocks: [
                block(.work, "Trabalho · 1000 m", "Pace 2:06–2:08 · 24–26 spm", "≈ 4:14", 254),
                block(.rest, "Descanso · 3:00", "Remada leve", "3:00", 180),
            ]),
            .block(block(.cooldown, "Desaquecimento", "FC Z1–Z2", "8:00", 480)),
        ],
        instructions: "Remadora na resistência 6. Nos tiros, mantenha o mesmo pace do primeiro ao último.")

    static let done = { var d = intervals; d.status = .done; return d }()
    static let partial = { var d = intervals; d.status = .partial; return d }()
    static let skipped = { var d = intervals; d.status = .skipped; return d }()

    static let test = SessionDetailDate(
        date: "segunda, 2 nov", week: "Semana 1", title: "Sessão de teste 2000 m",
        status: .pending, isTest: true,
        duration: "≈ 28 min", distance: "3.500 m", distanceWork: "2.000 m",
        paceReference: "2:04,0 /500 m",
        items: [
            .block(block(.warmup, "Aquecimento", "FC Z1–Z2", "12:00", 720)),
            .block(block(.rest, "Descanso · 3:00", "Remada leve", "3:00", 180)),
            .block(block(.work, "Trabalho · 2000 m", "Esforço máximo", "≈ 8:20", 500)),
            .block(block(.cooldown, "Desaquecimento", "FC Z1", "6:00", 360)),
        ],
        instructions: "Remadora na resistência 5. Comece controlado e acelere nos últimos 500 m.")

    static let testNoReference = { var d = test; d.paceReference = nil; return d }()
}
