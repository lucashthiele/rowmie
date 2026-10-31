import SwiftUI

enum DetalheTreinoVariante: CaseIterable {
    case padrao, livre, semFC, falhaHealth
}

enum DetalheTreinoResultado {
    case noAlvo, lento, rapido

    var rotulo: String {
        switch self { case .noAlvo: "No alvo"; case .lento: "Lento"; case .rapido: "Rápido" }
    }
    var icone: String {
        switch self { case .noAlvo: "checkmark"; case .lento: "arrow.up"; case .rapido: "arrow.down" }
    }
    var cor: Color {
        switch self { case .noAlvo: RW.Palette.positive; case .lento: RW.Palette.caution; case .rapido: RW.Palette.info }
    }
}

enum DetalheTreinoTipoBloco {
    case aquecimento, trabalho, descanso, desaquecimento

    var rotulo: String {
        switch self {
        case .aquecimento: "Aquecimento"; case .trabalho: "Trabalho"
        case .descanso: "Descanso"; case .desaquecimento: "Desaquecimento"
        }
    }
    var cor: Color {
        switch self {
        case .aquecimento: RW.Palette.blockWarmup; case .trabalho: RW.Palette.blockWork
        case .descanso: RW.Palette.blockRest; case .desaquecimento: RW.Palette.blockCooldown
        }
    }
}

struct DetalheTreinoMetrica: Identifiable {
    let id = UUID()
    let rotulo: String
    let valor: String
    var unidade: String?
}

/// Faixa de fundo dos gráficos: um Bloco no eixo do tempo (segundos).
struct DetalheTreinoFaixa: Identifiable {
    let id = UUID()
    let tipo: DetalheTreinoTipoBloco
    let inicio: Double
    let fim: Double
}

struct DetalheTreinoBloco: Identifiable {
    let id = UUID()
    let nome: String
    let tempo: String
    let alvo: String
    /// nil = Bloco sem Alvo (aquecimento, descanso…).
    let resultado: DetalheTreinoResultado?
    let detalhe: String
}

struct DetalheTreinoPonto: Identifiable {
    let id = UUID()
    let segundo: Double
    let valor: Double
}

struct DetalheTreinoZona: Identifiable {
    let id: Int
    let faixa: String
    let tempo: String
    let fracao: Double
    var cor: Color {
        [RW.Palette.zone1, RW.Palette.zone2, RW.Palette.zone3, RW.Palette.zone4, RW.Palette.zone5][id - 1]
    }
}

enum DetalheTreinoHealth {
    case salvo, falha
}

struct DetalheTreinoDados {
    var data = "Sábado, 25 de out. · 18:05"
    var sessao = "Intervalos 4 × 1000 m"
    var statusRotulo = "Realizada"
    var health: DetalheTreinoHealth = .salvo
    var metricas: [DetalheTreinoMetrica] = [
        .init(rotulo: "Tempo", valor: "44:12"),
        .init(rotulo: "Distância", valor: "7.640", unidade: "m"),
        .init(rotulo: "Pace médio", valor: "2:12,4"),
        .init(rotulo: "FC média", valor: "148", unidade: "bpm"),
        .init(rotulo: "Stroke rate", valor: "24", unidade: "spm"),
        .init(rotulo: "Energia", valor: "512", unidade: "kcal"),
    ]
    var faixas: [DetalheTreinoFaixa] = [
        .init(tipo: .aquecimento, inicio: 0, fim: 240),
        .init(tipo: .trabalho, inicio: 240, fim: 500),
        .init(tipo: .descanso, inicio: 500, fim: 620),
        .init(tipo: .trabalho, inicio: 620, fim: 880),
        .init(tipo: .descanso, inicio: 880, fim: 1000),
        .init(tipo: .trabalho, inicio: 1000, fim: 1260),
        .init(tipo: .descanso, inicio: 1260, fim: 1380),
        .init(tipo: .trabalho, inicio: 1380, fim: 1630),
        .init(tipo: .desaquecimento, inicio: 1630, fim: 1900),
    ]
    var alvoPaceInferior = 126.0
    var alvoPaceSuperior = 128.0
    var pace = DetalheTreinoDados.serie(
        [0, 120, 240, 300, 420, 500, 560, 620, 700, 800, 880, 940, 1000, 1100, 1200, 1260, 1320, 1380, 1480, 1600, 1630, 1760, 1900],
        [140, 136, 128, 126.5, 127, 150, 150, 128.5, 127, 127.6, 150, 150, 129, 130, 129.5, 150, 150, 125.5, 125, 125.3, 142, 146, 150])
    var strokeRate = DetalheTreinoDados.serie(
        [0, 120, 240, 300, 420, 500, 620, 800, 880, 1000, 1200, 1260, 1380, 1600, 1630, 1900],
        [20, 21, 26, 27, 27, 18, 27, 28, 18, 28, 27, 18, 29, 29, 20, 18])
    var fc: [DetalheTreinoPonto]? = DetalheTreinoDados.serie(
        [0, 120, 240, 420, 500, 620, 800, 880, 1000, 1200, 1260, 1380, 1600, 1630, 1900],
        [105, 128, 150, 164, 150, 160, 168, 152, 166, 170, 154, 174, 178, 150, 118])
    var blocos: [DetalheTreinoBloco] = [
        .init(nome: "Tiro 1", tempo: "4:13,6", alvo: "2:06–2:08", resultado: .noAlvo, detalhe: "2:06,8"),
        .init(nome: "Tiro 2", tempo: "4:14,8", alvo: "2:06–2:08", resultado: .noAlvo, detalhe: "2:07,4"),
        .init(nome: "Tiro 3", tempo: "4:17,8", alvo: "2:06–2:08", resultado: .lento, detalhe: "+0,9 s"),
        .init(nome: "Tiro 4", tempo: "4:10,2", alvo: "2:06–2:08", resultado: .rapido, detalhe: "−0,9 s"),
    ]
    var zonas: [DetalheTreinoZona] = [
        .init(id: 1, faixa: "< 120", tempo: "6:10", fracao: 0.14),
        .init(id: 2, faixa: "120–139", tempo: "14:40", fracao: 0.33),
        .init(id: 3, faixa: "140–159", tempo: "11:20", fracao: 0.26),
        .init(id: 4, faixa: "160–174", tempo: "9:50", fracao: 0.22),
        .init(id: 5, faixa: "≥ 175", tempo: "2:12", fracao: 0.05),
    ]
    var mostraAlvos = true
    var noAlvoResumo = "2 de 4 tiros no alvo"

    private static func serie(_ x: [Double], _ y: [Double]) -> [DetalheTreinoPonto] {
        zip(x, y).map { DetalheTreinoPonto(segundo: $0, valor: $1) }
    }

    static func mock(_ v: DetalheTreinoVariante) -> DetalheTreinoDados {
        var d = DetalheTreinoDados()
        switch v {
        case .padrao: break
        case .livre:
            d.sessao = "Treino livre"
            d.statusRotulo = "Treino livre"
            d.mostraAlvos = false
            d.blocos = []
            d.faixas = []
        case .semFC:
            d.fc = nil
            d.zonas = []
            d.metricas[3] = .init(rotulo: "FC média", valor: "—")
        case .falhaHealth:
            d.health = .falha
        }
        return d
    }
}
