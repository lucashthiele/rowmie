import Foundation

enum CalendarioHorariosWeekday: Int, CaseIterable, Identifiable {
    case monday = 0, tuesday, wednesday, thursday, friday, saturday, sunday
    var id: Int { rawValue }
    var name: String {
        ["Segunda-feira", "Terça-feira", "Quarta-feira", "Quinta-feira", "Sexta-feira", "Sábado", "Domingo"][rawValue]
    }
}

/// Horário do dia em minutos desde 00:00 (evita Date/fuso em dados mock).
struct CalendarioHorariosTime: Equatable {
    var minutes: Int
    var date: Date {
        Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date()
    }
    init(hour: Int, minute: Int = 0) { minutes = hour * 60 + minute }
    init(date: Date) {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        minutes = (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
}

enum CalendarioHorariosAccess { case granted, denied }

struct CalendarioHorariosState: Equatable {
    var publishEnabled: Bool
    var access: CalendarioHorariosAccess = .granted
    var defaultTime: CalendarioHorariosTime
    var exceptions: [CalendarioHorariosWeekday: CalendarioHorariosTime] = [:]
}

enum CalendarioHorariosMock {
    static let off = CalendarioHorariosState(publishEnabled: false, defaultTime: .init(hour: 6, minute: 30))
    static let on = CalendarioHorariosState(publishEnabled: true, defaultTime: .init(hour: 6, minute: 30))
    static let withExceptions = CalendarioHorariosState(
        publishEnabled: true, defaultTime: .init(hour: 6, minute: 30),
        exceptions: [.saturday: .init(hour: 8), .sunday: .init(hour: 9, minute: 30)])
    static let denied = CalendarioHorariosState(publishEnabled: true, access: .denied, defaultTime: .init(hour: 6, minute: 30))
}
