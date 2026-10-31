import SwiftUI

enum DetalheSessaoBlocoTipo {
    case aquecimento, trabalho, descanso, desaquecimento

    var nome: String {
        switch self {
        case .aquecimento: "Aquecimento"
        case .trabalho: "Trabalho"
        case .descanso: "Descanso"
        case .desaquecimento: "Desaquecimento"
        }
    }
    var cor: Color {
        switch self {
        case .aquecimento: RW.Palette.blockWarmup
        case .trabalho: RW.Palette.blockWork
        case .descanso: RW.Palette.blockRest
        case .desaquecimento: RW.Palette.blockCooldown
        }
    }
    /// Altura relativa (design-system/components/SessionProfile).
    var intensidade: CGFloat {
        switch self {
        case .aquecimento: 0.45
        case .trabalho: 1.0
        case .descanso: 0.22
        case .desaquecimento: 0.35
        }
    }
}

struct DetalheSessaoBloco: Identifiable {
    let id = UUID()
    let tipo: DetalheSessaoBlocoTipo
    /// Título já formatado, ex.: "Trabalho · 1000 m".
    let titulo: String
    /// Alvo em absoluto, ex.: "Pace 2:06–2:08 · 24–26 spm".
    let alvo: String?
    /// Duração formatada (com "≈" quando por distância).
    let duracao: String
    /// Duração estimada em segundos, para o Perfil da Sessão.
    let segundos: Double
}

enum DetalheSessaoItem: Identifiable {
    case bloco(DetalheSessaoBloco)
    case repeticao(vezes: Int, blocos: [DetalheSessaoBloco])

    var id: UUID {
        switch self {
        case .bloco(let b): b.id
        case .repeticao(_, let blocos): blocos.first?.id ?? UUID()
        }
    }
}

enum DetalheSessaoStatus {
    case pendente, realizada, parcial, pulada

    var nome: String {
        switch self {
        case .pendente: "Pendente"
        case .realizada: "Realizada"
        case .parcial: "Parcial"
        case .pulada: "Pulada"
        }
    }
    var simbolo: String {
        switch self {
        case .pendente: "circle"
        case .realizada: "checkmark"
        case .parcial: "circle.lefthalf.filled"
        case .pulada: "minus"
        }
    }
    var cor: Color {
        switch self {
        case .pendente: RW.Palette.ink3
        case .realizada: RW.Palette.positive
        case .parcial: RW.Palette.caution
        case .pulada: RW.Palette.ink3
        }
    }
    var corFundo: Color {
        switch self {
        case .pendente, .pulada: RW.Palette.surface2
        case .realizada: RW.Palette.positiveSoft
        case .parcial: RW.Palette.cautionSoft
        }
    }
}

struct DetalheSessaoDados {
    var data: String
    var semana: String
    var titulo: String
    var status: DetalheSessaoStatus
    var ehTeste: Bool
    var duracao: String
    var distancia: String
    var distanciaTrabalho: String
    /// nil = ainda não há Pace de referência.
    var paceReferencia: String?
    var itens: [DetalheSessaoItem]
    var instrucoes: String?

    /// Blocos com Repetições desdobradas.
    var blocosExpandidos: [DetalheSessaoBloco] {
        itens.flatMap { item -> [DetalheSessaoBloco] in
            switch item {
            case .bloco(let b): [b]
            case .repeticao(let n, let blocos): Array(repeating: blocos, count: n).flatMap { $0 }
            }
        }
    }

    /// Descrição textual para VoiceOver.
    var descricaoPerfil: String {
        itens.map { item -> String in
            switch item {
            case .bloco(let b): "\(b.titulo.lowercased())"
            case .repeticao(let n, let blocos):
                "\(n) vezes " + blocos.map { $0.titulo.lowercased() }.joined(separator: " e ")
            }
        }.joined(separator: ", ")
    }

    /// Só pode remover a Sessão de teste se já houver Pace de referência.
    var podeRemover: Bool { ehTeste && paceReferencia != nil }
    var podeComecar: Bool { status == .pendente }
    var temTreino: Bool { status == .realizada || status == .parcial }
}

// MARK: - Mock

extension DetalheSessaoDados {
    private static func bloco(_ tipo: DetalheSessaoBlocoTipo, _ titulo: String, _ alvo: String?, _ duracao: String, _ seg: Double) -> DetalheSessaoBloco {
        DetalheSessaoBloco(tipo: tipo, titulo: titulo, alvo: alvo, duracao: duracao, segundos: seg)
    }

    static let intervalos = DetalheSessaoDados(
        data: "sábado, 31 out", semana: "Semana 3", titulo: "Intervalos 4 × 1000 m",
        status: .pendente, ehTeste: false,
        duracao: "≈ 44 min", distancia: "7.600 m", distanciaTrabalho: "4.000 m",
        paceReferencia: "2:04,0 /500 m",
        itens: [
            .bloco(bloco(.aquecimento, "Aquecimento", "Pace 2:24 · ref +20 s", "10:00", 600)),
            .repeticao(vezes: 4, blocos: [
                bloco(.trabalho, "Trabalho · 1000 m", "Pace 2:06–2:08 · 24–26 spm", "≈ 4:14", 254),
                bloco(.descanso, "Descanso · 3:00", "Remada leve", "3:00", 180),
            ]),
            .bloco(bloco(.desaquecimento, "Desaquecimento", "FC Z1–Z2", "8:00", 480)),
        ],
        instrucoes: "Remadora na resistência 6. Nos tiros, mantenha o mesmo pace do primeiro ao último.")

    static let realizada = { var d = intervalos; d.status = .realizada; return d }()
    static let parcial = { var d = intervalos; d.status = .parcial; return d }()
    static let pulada = { var d = intervalos; d.status = .pulada; return d }()

    static let teste = DetalheSessaoDados(
        data: "segunda, 2 nov", semana: "Semana 1", titulo: "Sessão de teste 2000 m",
        status: .pendente, ehTeste: true,
        duracao: "≈ 28 min", distancia: "3.500 m", distanciaTrabalho: "2.000 m",
        paceReferencia: "2:04,0 /500 m",
        itens: [
            .bloco(bloco(.aquecimento, "Aquecimento", "FC Z1–Z2", "12:00", 720)),
            .bloco(bloco(.descanso, "Descanso · 3:00", "Remada leve", "3:00", 180)),
            .bloco(bloco(.trabalho, "Trabalho · 2000 m", "Esforço máximo", "≈ 8:20", 500)),
            .bloco(bloco(.desaquecimento, "Desaquecimento", "FC Z1", "6:00", 360)),
        ],
        instrucoes: "Remadora na resistência 5. Comece controlado e acelere nos últimos 500 m.")

    static let testeSemReferencia = { var d = teste; d.paceReferencia = nil; return d }()
}
