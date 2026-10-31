import Foundation
import SwiftUI

struct ReagendarSessaoDia: Identifiable, Equatable {
    let date: Date
    /// Dia com outra Sessão (ou a própria Sessão de origem): desabilitado.
    let ocupado: Bool
    var id: Date { date }
}

struct ReagendarSessaoSessao {
    let nome: String
    let origem: Date
    let horario: String   // ex.: "06:30"
    let isTeste: Bool
}

enum ReagendarSessaoStatus: Equatable {
    case pronto
    case salvando
    case erro
}

enum ReagendarSessaoFormat {
    static let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "pt_BR"); c.firstWeekday = 2
        return c
    }()
    private static func fmt(_ t: String) -> DateFormatter {
        let f = DateFormatter(); f.locale = Locale(identifier: "pt_BR"); f.setLocalizedDateFormatFromTemplate(t); return f
    }
    static let weekday = fmt("EEE")
    static let weekdayLong = fmt("EEEE")
    static let dayNum = fmt("d")
    static let dayMonth = fmt("d MMM")
    static let full = fmt("EEEE, d 'de' MMMM")

    static func weekRange(_ start: Date) -> String {
        let end = cal.date(byAdding: .day, value: 6, to: start)!
        return "\(dayMonth.string(from: start)) – \(dayMonth.string(from: end))"
    }
    static func weekStart(of d: Date) -> Date {
        cal.dateInterval(of: .weekOfYear, for: d)!.start
    }
}

enum ReagendarSessaoMock {
    static func d(_ y: Int, _ m: Int, _ day: Int) -> Date {
        ReagendarSessaoFormat.cal.date(from: DateComponents(year: y, month: m, day: day))!
    }
    static let sessao = ReagendarSessaoSessao(nome: "Intervalos 5×500 m", origem: d(2026, 11, 3), horario: "06:30", isTeste: false)
    static let teste = ReagendarSessaoSessao(nome: "Sessão de teste de 2000 m", origem: d(2026, 11, 3), horario: "06:30", isTeste: true)
    /// Ocupados na semana de 2 nov 2026 (seg): ter (origem), qui, sáb.
    static let ocupados: Set<Date> = [d(2026, 11, 3), d(2026, 11, 5), d(2026, 11, 7)]
    static let lotados: Set<Date> = Set((2...8).map { d(2026, 11, $0) })
}
