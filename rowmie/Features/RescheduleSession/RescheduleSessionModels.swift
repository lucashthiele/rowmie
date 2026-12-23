import Foundation
import SwiftUI

struct RescheduleSessionDay: Identifiable, Equatable {
    let date: Date
    /// Day with another Session (or the origin Session itself): disabled.
    let busy: Bool
    var id: Date { date }
}

struct RescheduleSessionSession {
    let name: String
    let origin: Date
    let timeOfDay: String   // e.g. "06:30"
    let isTest: Bool
}

enum RescheduleSessionStatus: Equatable {
    case ready
    case saving
    case error
}

enum RescheduleSessionFormat {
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

enum RescheduleSessionMock {
    static func d(_ y: Int, _ m: Int, _ day: Int) -> Date {
        RescheduleSessionFormat.cal.date(from: DateComponents(year: y, month: m, day: day))!
    }
    static let session = RescheduleSessionSession(name: "Intervalos 5×500 m", origin: d(2026, 11, 3), timeOfDay: "06:30", isTest: false)
    static let test = RescheduleSessionSession(name: "Sessão de teste de 2000 m", origin: d(2026, 11, 3), timeOfDay: "06:30", isTest: true)
    /// Busy days in the week of 2 Nov 2026 (Mon): Tue (origin), Thu, Sat.
    static let busy: Set<Date> = [d(2026, 11, 3), d(2026, 11, 5), d(2026, 11, 7)]
    static let booked: Set<Date> = Set((2...8).map { d(2026, 11, $0) })
}
