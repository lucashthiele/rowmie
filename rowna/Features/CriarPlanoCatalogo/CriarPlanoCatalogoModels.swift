import SwiftUI

/// Tela 9. Criar Plano — Catálogo. Tipos locais (prefixo `CriarPlanoCatalogo`).

enum CriarPlanoCatalogoBlocoTipo {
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
    var nome: String {
        switch self {
        case .warmup: "aquecimento"
        case .work: "trabalho"
        case .rest: "descanso"
        case .cooldown: "desaquecimento"
        }
    }
}

struct CriarPlanoCatalogoBloco: Hashable {
    let tipo: CriarPlanoCatalogoBlocoTipo
    let minutos: Double
}

enum CriarPlanoCatalogoDataTipo { case inicio, prova }

enum CriarPlanoCatalogoFase: String, CaseIterable {
    case base = "Base", desenvolvimento = "Desenvolvimento", especifica = "Específica", polimento = "Polimento"

    var color: Color {
        switch self {
        case .base: RW.Palette.blockWarmup
        case .desenvolvimento: RW.Palette.accent
        case .especifica: RW.Palette.lake
        case .polimento: RW.Palette.positive
        }
    }
}

struct CriarPlanoCatalogoModelo: Identifiable, Hashable {
    let id: String
    let nome: String
    let objetivo: String
    let descricao: String
    let semanas: Int
    let dataTipo: CriarPlanoCatalogoDataTipo
    let frequencias: [Int]
    let frequenciaPadrao: Int
    let perfil: [CriarPlanoCatalogoBloco]
    let sessaoTipica: String
    let fases: [CriarPlanoCatalogoFase]   // uma por semana

    var duracaoTexto: String { "\(semanas) sem." }

    static let catalogo: [CriarPlanoCatalogoModelo] = [
        .init(id: "iniciante", nome: "Iniciante", objetivo: "Primeiros 5000 m",
              descricao: "Cria o hábito e a base aeróbica. Sessões em ritmo confortável, com Repetições curtas que aumentam a cada semana até os 5000 m contínuos.",
              semanas: 6, dataTipo: .inicio, frequencias: [2, 3], frequenciaPadrao: 3,
              perfil: [.init(tipo: .warmup, minutos: 5), .init(tipo: .work, minutos: 4), .init(tipo: .rest, minutos: 2),
                       .init(tipo: .work, minutos: 4), .init(tipo: .rest, minutos: 2), .init(tipo: .work, minutos: 4),
                       .init(tipo: .cooldown, minutos: 5)],
              sessaoTipica: "3 × 4 min com 2 min de descanso",
              fases: [.base, .base, .desenvolvimento, .desenvolvimento, .especifica, .polimento]),
        .init(id: "2000", nome: "2000 m", objetivo: "Melhorar o tempo",
              descricao: "Prepara a prova de 2000 m com Repetições no Alvo de prova, trabalho de limiar e Sessão de teste final. O Plano é calculado de trás para frente a partir da data da prova.",
              semanas: 8, dataTipo: .prova, frequencias: [3, 4], frequenciaPadrao: 3,
              perfil: [.init(tipo: .warmup, minutos: 10), .init(tipo: .work, minutos: 4), .init(tipo: .rest, minutos: 3),
                       .init(tipo: .work, minutos: 4), .init(tipo: .rest, minutos: 3), .init(tipo: .work, minutos: 4),
                       .init(tipo: .rest, minutos: 3), .init(tipo: .work, minutos: 4), .init(tipo: .cooldown, minutos: 8)],
              sessaoTipica: "4 × 1000 m com 3 min de descanso",
              fases: [.base, .base, .desenvolvimento, .desenvolvimento, .especifica, .especifica, .polimento, .polimento]),
        .init(id: "resistencia", nome: "Resistência", objetivo: "Condicionamento contínuo",
              descricao: "Sessões longas em zona 2 para ampliar o condicionamento, com um dia mais forte por semana. Sem prova: o Plano começa na data que você escolher.",
              semanas: 8, dataTipo: .inicio, frequencias: [2, 3, 4], frequenciaPadrao: 3,
              perfil: [.init(tipo: .warmup, minutos: 8), .init(tipo: .work, minutos: 30), .init(tipo: .cooldown, minutos: 7)],
              sessaoTipica: "30 min contínuos em zona 2",
              fases: [.base, .base, .base, .desenvolvimento, .desenvolvimento, .desenvolvimento, .especifica, .polimento]),
    ]
}

enum CriarPlanoCatalogoPasso: Hashable, CaseIterable {
    case modelo, frequencia, datas, pace, previa, calendario

    var titulo: String {
        switch self {
        case .modelo: "Escolher modelo"
        case .frequencia: "Frequência e dias"
        case .datas: "Datas"
        case .pace: "Pace de referência"
        case .previa: "Prévia"
        case .calendario: "Calendário"
        }
    }
}

enum CriarPlanoCatalogoCriacao: Equatable {
    case ocioso, criando, falhou(String)
}

enum CriarPlanoCatalogoFormat {
    static let locale = Locale(identifier: "pt_BR")

    static func data(_ d: Date) -> String {
        d.formatted(.dateTime.day().month(.wide).year().locale(locale))
    }
    static func diaCurto(_ weekday: Int) -> String {
        ["dom", "seg", "ter", "qua", "qui", "sex", "sáb"][(weekday - 1) % 7]
    }
    static func diaLongo(_ weekday: Int) -> String {
        ["domingo", "segunda", "terça", "quarta", "quinta", "sexta", "sábado"][(weekday - 1) % 7]
    }
    static func pace(_ segundos: Int) -> String {
        String(format: "%d:%02d /500 m", segundos / 60, segundos % 60)
    }
}
