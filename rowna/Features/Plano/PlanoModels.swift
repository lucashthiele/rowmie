import SwiftUI

// MARK: - Modelos locais da tela Plano (prefixo Plano para evitar colisão)

enum PlanoPhase: CaseIterable {
    case base, construcao, recuperacao, pico, polimento

    var name: String {
        switch self {
        case .base: "Base"
        case .construcao: "Construção"
        case .recuperacao: "Recuperação"
        case .pico: "Pico"
        case .polimento: "Polimento"
        }
    }
    var color: Color {
        switch self {
        case .base: RW.Palette.blockCooldown
        case .construcao: RW.Palette.accent
        case .recuperacao: RW.Palette.blockRest
        case .pico: RW.Palette.zone5
        case .polimento: RW.Palette.blockWarmup
        }
    }
    var intensity: CGFloat {
        switch self {
        case .base: 0.4
        case .construcao: 0.7
        case .recuperacao: 0.3
        case .pico: 1.0
        case .polimento: 0.5
        }
    }
}

enum PlanoBlockKind {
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

struct PlanoBlock: Identifiable {
    let id = UUID()
    let kind: PlanoBlockKind
    let weight: Double
}

enum PlanoStatus {
    case done, pending, today, test, partial, skipped

    var text: String {
        switch self {
        case .done: "Realizada"
        case .pending: "Pendente"
        case .today: "Hoje"
        case .test: "Sessão de teste"
        case .partial: "Parcial"
        case .skipped: "Pulada"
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

struct PlanoSessionRow: Identifiable {
    let id = UUID()
    let dayNumber: Int
    let weekday: String      // "ter"
    let title: String
    let summary: String      // "6 × 500 m"
    let blocks: [PlanoBlock]
    let status: PlanoStatus
    /// Dia de descanso: sem Sessão, exibido em ink-3.
    var isRest: Bool = false
}

struct PlanoWeekGroup: Identifiable {
    let id = UUID()
    let number: Int
    let phase: PlanoPhase
    let countText: String    // "1 de 3" / "3 Sessões"
    let rows: [PlanoSessionRow]
    let isCurrent: Bool
}

struct PlanoWeekChip: Identifiable {
    let id: Int              // número da semana
    let phase: PlanoPhase
    let isCurrent: Bool
    let isPast: Bool
}

struct PlanoReferencePace {
    let pace: String
    let detail: String
}

struct PlanoActive {
    let subtitle: String
    let progressTitle: String   // "Semana 3 de 8" ou "Semana 3"
    let progressTrailing: String? // "prova 21 dez"; nil se contínuo
    let weeks: [PlanoWeekChip] // vazio no Plano contínuo
    let reference: PlanoReferencePace
    let groups: [PlanoWeekGroup]
}

enum PlanoState {
    case active(PlanoActive)
    case empty
}

enum PlanoMock {
    private static func b(_ k: PlanoBlockKind, _ w: Double) -> PlanoBlock { .init(kind: k, weight: w) }
    private static let intervals: [PlanoBlock] = [b(.warmup, 2), b(.work, 1), b(.rest, 0.5), b(.work, 1), b(.rest, 0.5), b(.work, 1), b(.cooldown, 1.5)]
    private static let steady: [PlanoBlock] = [b(.warmup, 1), b(.work, 4), b(.cooldown, 1)]

    private static let reference = PlanoReferencePace(pace: "2:04,0 /500 m", detail: "2000 m em 8:16,0 · 12 out")

    static let active = PlanoState.active(PlanoActive(
        subtitle: "2000 m — melhorar o tempo · 3 dias por semana",
        progressTitle: "Semana 3 de 8",
        progressTrailing: "prova 21 dez",
        weeks: (1...8).map { n in
            let phase: PlanoPhase = [.base, .base, .construcao, .recuperacao, .construcao, .pico, .pico, .polimento][n - 1]
            return PlanoWeekChip(id: n, phase: phase, isCurrent: n == 3, isPast: n < 3)
        },
        reference: reference,
        groups: [
            PlanoWeekGroup(number: 3, phase: .construcao, countText: "1 de 3", rows: [
                .init(dayNumber: 27, weekday: "ter", title: "Intervalos", summary: "6 × 500 m", blocks: intervals, status: .done),
                .init(dayNumber: 28, weekday: "qua", title: "Descanso", summary: "", blocks: [], status: .pending, isRest: true),
                .init(dayNumber: 29, weekday: "qui", title: "Rodagem", summary: "30 min", blocks: steady, status: .pending),
                .init(dayNumber: 31, weekday: "sáb", title: "Intervalos", summary: "4 × 1000 m", blocks: intervals, status: .today),
            ], isCurrent: true),
            PlanoWeekGroup(number: 4, phase: .recuperacao, countText: "3 Sessões", rows: [
                .init(dayNumber: 3, weekday: "ter", title: "Rodagem", summary: "25 min", blocks: steady, status: .pending),
                .init(dayNumber: 5, weekday: "qui", title: "Rodagem", summary: "20 min", blocks: steady, status: .pending),
                .init(dayNumber: 7, weekday: "sáb", title: "Intervalos", summary: "3 × 500 m", blocks: intervals, status: .pending),
            ], isCurrent: false),
        ]))

    /// Plano de duração contínua (Resistência): sem prova, só semana corrente e próximas.
    static let continuous = PlanoState.active(PlanoActive(
        subtitle: "Resistência — condicionamento · 3 dias por semana",
        progressTitle: "Semana 5",
        progressTrailing: nil,
        weeks: [],
        reference: reference,
        groups: [
            PlanoWeekGroup(number: 5, phase: .base, countText: "1 de 3", rows: [
                .init(dayNumber: 27, weekday: "ter", title: "Rodagem", summary: "40 min", blocks: steady, status: .done),
                .init(dayNumber: 29, weekday: "qui", title: "Rodagem", summary: "45 min", blocks: steady, status: .pending),
                .init(dayNumber: 31, weekday: "sáb", title: "Rodagem", summary: "50 min", blocks: steady, status: .today),
            ], isCurrent: true),
            PlanoWeekGroup(number: 6, phase: .base, countText: "3 Sessões", rows: [
                .init(dayNumber: 3, weekday: "ter", title: "Rodagem", summary: "45 min", blocks: steady, status: .pending),
            ], isCurrent: false),
        ]))
}
