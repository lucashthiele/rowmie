import Foundation
import Observation

struct ProgressoPacePonto: Identifiable {
    let id = UUID()
    let semana: Int          // semanas atrás (0 = atual)
    let segundos: Double     // pace /500 m
}

struct ProgressoVolumeSemana: Identifiable {
    let id = UUID()
    let rotulo: String
    let km: Double
    let emAndamento: Bool
}

struct ProgressoAderenciaSemana: Identifiable {
    let id = UUID()
    let rotulo: String
    let concluidas: Int
    let planejadas: Int
    var fracao: Double { planejadas == 0 ? 0 : Double(concluidas) / Double(planejadas) }
}

enum ProgressoDistanciaRecorde: String, CaseIterable, Identifiable {
    case m500 = "500 m", m2000 = "2000 m", m5000 = "5000 m", min30 = "30 min"
    var id: String { rawValue }
}

struct ProgressoRecorde: Identifiable {
    let tipo: ProgressoDistanciaRecorde
    let valor: String?       // nil = ainda não registrado
    let data: String?
    let novo: Bool
    var id: String { tipo.id }
}

struct ProgressoDados {
    var pace: [ProgressoPacePonto]
    var volume: [ProgressoVolumeSemana]
    var aderencia: [ProgressoAderenciaSemana]
    var recordes: [ProgressoRecorde]
    var totalSemanaPassadaKm: Double

    var variacaoPace: Double? {
        guard let a = pace.first, let b = pace.last, pace.count > 1 else { return nil }
        return b.segundos - a.segundos
    }
}

enum ProgressoEstado {
    case carregado(ProgressoDados)
    case vazio
}

extension ProgressoDados {
    static let mock = ProgressoDados(
        pace: [.init(semana: 6, segundos: 129.5), .init(semana: 3, segundos: 126.2), .init(semana: 0, segundos: 124.0)],
        volume: zip(["S1", "S2", "S3", "S4", "S5", "S6", "S7", "S8"], [17.7, 21.1, 23.3, 18.9, 25.4, 28.2, 31.0, 12.1])
            .enumerated().map { ProgressoVolumeSemana(rotulo: $1.0, km: $1.1, emAndamento: $0 == 7) },
        aderencia: [(4, 4), (3, 4), (4, 4), (2, 4), (4, 4), (3, 3)].enumerated().map {
            ProgressoAderenciaSemana(rotulo: "S\($0.offset + 3)", concluidas: $0.element.0, planejadas: $0.element.1)
        },
        recordes: [
            .init(tipo: .m500, valor: "1:52,8", data: "3 out", novo: false),
            .init(tipo: .m2000, valor: "8:16,0", data: "12 out", novo: true),
            .init(tipo: .m5000, valor: "21:48,3", data: "20 set", novo: false),
            .init(tipo: .min30, valor: "7.112 m", data: "27 set", novo: false),
        ],
        totalSemanaPassadaKm: 31.0
    )

    static let semRecordes = ProgressoDados(
        pace: mock.pace, volume: mock.volume, aderencia: mock.aderencia,
        recordes: ProgressoDistanciaRecorde.allCases.map { .init(tipo: $0, valor: nil, data: nil, novo: false) },
        totalSemanaPassadaKm: 31.0)
}

@Observable final class ProgressoViewModel {
    var estado: ProgressoEstado
    init(estado: ProgressoEstado = .carregado(.mock)) { self.estado = estado }

    static func formatarPace(_ s: Double) -> String {
        let t = (s * 10).rounded() / 10
        let m = Int(t) / 60
        let r = t - Double(m * 60)
        return String(format: "%d:%04.1f", m, r).replacingOccurrences(of: ".", with: ",")
    }
    static func formatarKm(_ km: Double) -> String { String(format: "%.1f", km).replacingOccurrences(of: ".", with: ",") }
}
