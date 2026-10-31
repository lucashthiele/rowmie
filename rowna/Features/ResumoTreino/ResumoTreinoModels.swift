import SwiftUI

enum ResumoTreinoVariante: CaseIterable {
    case padrao, teste, livre, parcial, falhaHealth
}

enum ResumoTreinoResultado {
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

struct ResumoTreinoMetrica: Identifiable {
    let id = UUID()
    let rotulo: String
    let valor: String
    var unidade: String?
}

struct ResumoTreinoBloco: Identifiable {
    let id = UUID()
    let nome: String
    let tempo: String
    let resultado: ResumoTreinoResultado
    let detalhe: String
}

struct ResumoTreinoPonto: Identifiable {
    let id = UUID()
    let segundo: Double
    /// Pace em segundos por 500 m.
    let pace: Double
}

struct ResumoTreinoZona: Identifiable {
    let id: Int
    let tempo: String
    let fracao: Double
    var cor: Color {
        [RW.Palette.zone1, RW.Palette.zone2, RW.Palette.zone3, RW.Palette.zone4, RW.Palette.zone5][id - 1]
    }
}

struct ResumoTreinoDados {
    var titulo = "Treino concluído"
    var statusRotulo = "Realizada"
    var sessao = "Intervalos 4 × 1000 m · 18:05"
    var metricas: [ResumoTreinoMetrica] = [
        .init(rotulo: "Tempo", valor: "44:12"),
        .init(rotulo: "Distância", valor: "7.640", unidade: "m"),
        .init(rotulo: "Pace médio", valor: "2:12,4"),
        .init(rotulo: "FC média", valor: "148", unidade: "bpm"),
        .init(rotulo: "Stroke rate", valor: "24", unidade: "spm"),
        .init(rotulo: "Energia", valor: "512", unidade: "kcal"),
    ]
    var alvoInferior = 126.0   // 2:06
    var alvoSuperior = 128.0   // 2:08
    var serie: [ResumoTreinoPonto] = zip(
        [0, 60, 120, 180, 240, 300, 420, 480, 540, 600, 660, 780, 840, 900, 960],
        [138, 130, 127, 126.5, 127, 140, 129, 126.5, 127.4, 140, 129, 128.9, 129.5, 140, 125.1]
    ).map { ResumoTreinoPonto(segundo: $0, pace: $1) }
    var blocos: [ResumoTreinoBloco] = [
        .init(nome: "Tiro 1", tempo: "4:13,6", resultado: .noAlvo, detalhe: "2:06,8"),
        .init(nome: "Tiro 2", tempo: "4:14,8", resultado: .noAlvo, detalhe: "2:07,4"),
        .init(nome: "Tiro 3", tempo: "4:17,8", resultado: .lento, detalhe: "+0,9 s"),
        .init(nome: "Tiro 4", tempo: "4:10,2", resultado: .rapido, detalhe: "−0,9 s"),
    ]
    var zonas: [ResumoTreinoZona] = [
        .init(id: 1, tempo: "6:10", fracao: 0.14), .init(id: 2, tempo: "14:40", fracao: 0.33),
        .init(id: 3, tempo: "11:20", fracao: 0.26), .init(id: 4, tempo: "9:50", fracao: 0.22),
        .init(id: 5, tempo: "2:12", fracao: 0.05),
    ]
    var recorde: String? = "Melhor 1000 m: 3:58,2"
    var mostraAlvos = true
    var noAlvoResumo = "3 de 4 tiros no alvo"
    var parcialInfo: String?
    var testeTempo: String?
    var falhaHealth = false

    static func mock(_ v: ResumoTreinoVariante) -> ResumoTreinoDados {
        var d = ResumoTreinoDados()
        switch v {
        case .padrao: break
        case .teste:
            d.sessao = "Teste 2000 m · 07:48"
            d.testeTempo = "8:16,0"
            d.recorde = nil
        case .livre:
            d.sessao = "Treino livre · 30:00"
            d.mostraAlvos = false
            d.blocos = []
        case .parcial:
            d.statusRotulo = "Parcial"
            d.parcialInfo = "2 de 4 Blocos de trabalho cumpridos"
            d.blocos = Array(d.blocos.prefix(2))
            d.noAlvoResumo = "2 de 2 tiros no alvo"
            d.recorde = nil
        case .falhaHealth:
            d.falhaHealth = true
        }
        return d
    }
}
