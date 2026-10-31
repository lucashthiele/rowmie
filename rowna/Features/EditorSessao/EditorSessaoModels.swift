import SwiftUI

enum EditorSessaoTipo: String, CaseIterable, Identifiable {
    case aquecimento, trabalho, descanso, desaquecimento
    var id: String { rawValue }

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
    /// Altura relativa fixa no Perfil da Sessão.
    var intensidade: CGFloat {
        switch self {
        case .aquecimento: 0.45
        case .trabalho: 1.0
        case .descanso: 0.22
        case .desaquecimento: 0.35
        }
    }
}

enum EditorSessaoDuracao: Equatable {
    case tempo(segundos: Int)
    case distancia(metros: Int)

    /// Duração estimada em segundos (distância a ~2:10/500 m).
    var segundosEstimados: Int {
        switch self {
        case .tempo(let s): s
        case .distancia(let m): m * 130 / 500
        }
    }
    var texto: String {
        switch self {
        case .tempo(let s): EditorSessaoFormato.tempo(s)
        case .distancia(let m): "\(m) m"
        }
    }
    var porDistancia: Bool { if case .distancia = self { true } else { false } }
}

enum EditorSessaoAlvo: Equatable {
    /// Deslocamento em segundos por 500 m sobre o Pace de referência (faixa).
    case pace(de: Double, ate: Double)
    case strokeRate(de: Int, ate: Int)
    case zonaFC(Int)
}

struct EditorSessaoBloco: Identifiable, Equatable {
    var id = UUID()
    var tipo: EditorSessaoTipo
    var duracao: EditorSessaoDuracao
    var alvo: EditorSessaoAlvo?
    var texto: String = ""
}

/// Item da lista: Bloco avulso ou Repetição "N×" de Blocos.
enum EditorSessaoItem: Identifiable, Equatable {
    case bloco(EditorSessaoBloco)
    case repeticao(id: UUID, vezes: Int, blocos: [EditorSessaoBloco])

    var id: UUID {
        switch self {
        case .bloco(let b): b.id
        case .repeticao(let id, _, _): id
        }
    }
    var expandido: [EditorSessaoBloco] {
        switch self {
        case .bloco(let b): [b]
        case .repeticao(_, let n, let bs): Array(repeating: bs, count: n).flatMap { $0 }
        }
    }
}

enum EditorSessaoFase: Equatable {
    case carregando
    case editando
    case salvando
    case erroSalvar
}

enum EditorSessaoFormato {
    static func tempo(_ s: Int) -> String {
        s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s % 3600 / 60, s % 60)
                  : String(format: "%d:%02d", s / 60, s % 60)
    }
    static func pace(_ s: Double) -> String {
        let total = (s * 10).rounded() / 10
        let m = Int(total) / 60
        let resto = total - Double(m * 60)
        return String(format: "%d:%04.1f", m, resto).replacingOccurrences(of: ".", with: ",")
    }
    static func deslocamento(_ d: Double) -> String {
        (d >= 0 ? "+" : "−") + String(format: "%g", abs(d))
    }
    /// Alvo em absoluto a partir do Pace de referência (s/500 m).
    static func alvo(_ a: EditorSessaoAlvo, referencia: Double) -> String {
        switch a {
        case .pace(let de, let ate): "\(pace(referencia + de))–\(pace(referencia + ate)) /500 m"
        case .strokeRate(let de, let ate): "\(de)–\(ate) spm"
        case .zonaFC(let z): "Zona \(z)"
        }
    }
    static func alvoRelativo(_ a: EditorSessaoAlvo) -> String? {
        if case .pace(let de, let ate) = a { return "ref \(deslocamento(de)) a \(deslocamento(ate)) s" }
        return nil
    }
}

struct EditorSessaoRascunho: Equatable {
    var nome: String
    var data: Date
    var horario: Date
    var instrucao: String
    var itens: [EditorSessaoItem]
    /// Sessão já realizada: só texto é editável, Alvos ficam congelados.
    var realizada: Bool
    var paceReferencia: Double
}
