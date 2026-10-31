import Foundation
import SwiftUI

enum PlanosEncerradosMotivo: String {
    case concluido, encerrado
    var label: String { self == .concluido ? "Concluído" : "Encerrado" }
    var symbol: String { self == .concluido ? "checkmark.circle" : "xmark.circle" }
    var fg: Color { self == .concluido ? RW.Palette.positive : RW.Palette.ink2 }
    var bg: Color { self == .concluido ? RW.Palette.positiveSoft : RW.Palette.surface2 }
}

enum PlanosEncerradosSessaoStatus {
    case realizada, parcial, pulada
    var label: String {
        switch self { case .realizada: "Realizada"; case .parcial: "Parcial"; case .pulada: "Pulada" }
    }
    var symbol: String {
        switch self { case .realizada: "checkmark"; case .parcial: "circle.lefthalf.filled"; case .pulada: "minus" }
    }
    var fg: Color {
        switch self { case .realizada: RW.Palette.positive; case .parcial: RW.Palette.caution; case .pulada: RW.Palette.ink3 }
    }
    var bg: Color {
        switch self { case .realizada: RW.Palette.positiveSoft; case .parcial: RW.Palette.cautionSoft; case .pulada: RW.Palette.surface2 }
    }
}

struct PlanosEncerradosSessao: Identifiable {
    let id = UUID()
    let name: String
    let date: Date
    let status: PlanosEncerradosSessaoStatus
}

struct PlanosEncerradosSemana: Identifiable {
    let id: Int
    let sessoes: [PlanosEncerradosSessao]
    var title: String { "Semana \(id)" }
}

struct PlanosEncerradosPlano: Identifiable {
    let id = UUID()
    let name: String
    let start: Date
    let end: Date
    /// 0...1 — Sessões realizadas, parciais ou puladas.
    let aderencia: Double
    let motivo: PlanosEncerradosMotivo
    let semanas: [PlanosEncerradosSemana]
    var percent: Int { Int((aderencia * 100).rounded()) }
}

enum PlanosEncerradosState {
    case loading
    case ready([PlanosEncerradosPlano])
    case error
}

enum PlanosEncerradosFormat {
    static let day: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "pt_BR"); f.setLocalizedDateFormatFromTemplate("d MMM"); return f
    }()
    static let dayYear: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "pt_BR"); f.setLocalizedDateFormatFromTemplate("d MMM yyyy"); return f
    }()
    static func period(_ s: Date, _ e: Date) -> String { "\(day.string(from: s)) – \(dayYear.string(from: e))" }
}

enum PlanosEncerradosMock {
    private static func d(_ y: Int, _ m: Int, _ day: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: y, month: m, day: day))!
    }
    static let planos: [PlanosEncerradosPlano] = [
        PlanosEncerradosPlano(
            name: "Base 5K – 8 semanas", start: d(2026, 6, 1), end: d(2026, 7, 26), aderencia: 0.92, motivo: .concluido,
            semanas: [
                PlanosEncerradosSemana(id: 1, sessoes: [
                    .init(name: "Teste de 2000 m", date: d(2026, 6, 2), status: .realizada),
                    .init(name: "Intervalos 4×500 m", date: d(2026, 6, 4), status: .realizada),
                    .init(name: "Ritmo constante 30 min", date: d(2026, 6, 7), status: .parcial)]),
                PlanosEncerradosSemana(id: 2, sessoes: [
                    .init(name: "Intervalos 5×500 m", date: d(2026, 6, 9), status: .realizada),
                    .init(name: "Ritmo constante 35 min", date: d(2026, 6, 12), status: .realizada)])
            ]),
        PlanosEncerradosPlano(
            name: "Resistência 10K", start: d(2026, 3, 2), end: d(2026, 4, 12), aderencia: 0.48, motivo: .encerrado,
            semanas: [
                PlanosEncerradosSemana(id: 1, sessoes: [
                    .init(name: "Teste de 2000 m", date: d(2026, 3, 3), status: .realizada),
                    .init(name: "Longo 45 min", date: d(2026, 3, 6), status: .pulada)]),
                PlanosEncerradosSemana(id: 2, sessoes: [
                    .init(name: "Intervalos 6×500 m", date: d(2026, 3, 10), status: .parcial),
                    .init(name: "Longo 50 min", date: d(2026, 3, 13), status: .pulada)])
            ])
    ]
}
