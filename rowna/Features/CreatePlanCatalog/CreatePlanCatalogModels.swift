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
        case .warmup: "aquecimento"
        case .work: "trabalho"
        case .rest: "descanso"
        case .cooldown: "desaquecimento"
        }
    }
}

struct CreatePlanCatalogBlock: Hashable {
    let kind: CreatePlanCatalogBlockKind
    let minutes: Double
}

enum CreatePlanCatalogDateKind { case start, race }

enum CreatePlanCatalogPhase: String, CaseIterable {
    case base = "Base", development = "Desenvolvimento", specific = "Específica", taper = "Polimento"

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

    var durationText: String { "\(weeks) sem." }

    static let catalog: [CreatePlanCatalogTemplate] = [
        .init(id: "iniciante", name: "Iniciante", goal: "Primeiros 5000 m",
              description: "Cria o hábito e a base aeróbica. Sessões em ritmo confortável, com Repetições curtas que aumentam a cada semana até os 5000 m contínuos.",
              weeks: 6, dateKind: .start, frequencies: [2, 3], frequencyDefault: 3,
              profile: [.init(kind: .warmup, minutes: 5), .init(kind: .work, minutes: 4), .init(kind: .rest, minutes: 2),
                       .init(kind: .work, minutes: 4), .init(kind: .rest, minutes: 2), .init(kind: .work, minutes: 4),
                       .init(kind: .cooldown, minutes: 5)],
              sessionTypical: "3 × 4 min com 2 min de descanso",
              phases: [.base, .base, .development, .development, .specific, .taper]),
        .init(id: "2000", name: "2000 m", goal: "Melhorar o tempo",
              description: "Prepara a prova de 2000 m com Repetições no Alvo de prova, trabalho de limiar e Sessão de teste final. O Plano é calculado de trás para frente a partir da data da prova.",
              weeks: 8, dateKind: .race, frequencies: [3, 4], frequencyDefault: 3,
              profile: [.init(kind: .warmup, minutes: 10), .init(kind: .work, minutes: 4), .init(kind: .rest, minutes: 3),
                       .init(kind: .work, minutes: 4), .init(kind: .rest, minutes: 3), .init(kind: .work, minutes: 4),
                       .init(kind: .rest, minutes: 3), .init(kind: .work, minutes: 4), .init(kind: .cooldown, minutes: 8)],
              sessionTypical: "4 × 1000 m com 3 min de descanso",
              phases: [.base, .base, .development, .development, .specific, .specific, .taper, .taper]),
        .init(id: "resistencia", name: "Resistência", goal: "Condicionamento contínuo",
              description: "Sessões longas em zona 2 para ampliar o condicionamento, com um dia mais forte por semana. Sem prova: o Plano começa na data que você escolher.",
              weeks: 8, dateKind: .start, frequencies: [2, 3, 4], frequencyDefault: 3,
              profile: [.init(kind: .warmup, minutes: 8), .init(kind: .work, minutes: 30), .init(kind: .cooldown, minutes: 7)],
              sessionTypical: "30 min contínuos em zona 2",
              phases: [.base, .base, .base, .development, .development, .development, .specific, .taper]),
    ]
}

enum CreatePlanCatalogStep: Hashable, CaseIterable {
    case template, frequency, dates, pace, previa, calendar

    var title: String {
        switch self {
        case .template: "Escolher modelo"
        case .frequency: "Frequência e dias"
        case .dates: "Datas"
        case .pace: "Pace de referência"
        case .previa: "Prévia"
        case .calendar: "Calendário"
        }
    }
}

enum CreatePlanCatalogCreation: Equatable {
    case idle, creating, failed(String)
}

enum CreatePlanCatalogFormat {
    static let locale = Locale(identifier: "pt_BR")

    static func date(_ d: Date) -> String {
        d.formatted(.dateTime.day().month(.wide).year().locale(locale))
    }
    static func dayShort(_ weekday: Int) -> String {
        ["dom", "seg", "ter", "qua", "qui", "sex", "sáb"][(weekday - 1) % 7]
    }
    static func dayLongo(_ weekday: Int) -> String {
        ["domingo", "segunda", "terça", "quarta", "quinta", "sexta", "sábado"][(weekday - 1) % 7]
    }
    static func pace(_ seconds: Int) -> String {
        String(format: "%d:%02d /500 m", seconds / 60, seconds % 60)
    }
}
