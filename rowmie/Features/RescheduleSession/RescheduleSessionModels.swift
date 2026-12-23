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
    static var cal: Calendar { RWFormat.calendar }

    static func weekRange(_ start: Date) -> String {
        let end = cal.date(byAdding: .day, value: 6, to: start)!
        return "\(RWFormat.shortDate(start)) – \(RWFormat.shortDate(end))"
    }
    static func weekStart(of d: Date) -> Date {
        cal.dateInterval(of: .weekOfYear, for: d)!.start
    }
}

enum RescheduleSessionMock {
    static func d(_ y: Int, _ m: Int, _ day: Int) -> Date {
        RescheduleSessionFormat.cal.date(from: DateComponents(year: y, month: m, day: day))!
    }
    static let session = RescheduleSessionSession(name: "Intervals 5×500 m", origin: d(2026, 11, 3), timeOfDay: "06:30", isTest: false)
    static let test = RescheduleSessionSession(name: "2000 m Test Session", origin: d(2026, 11, 3), timeOfDay: "06:30", isTest: true)
    /// Busy days in the week of 2 Nov 2026 (Mon): Tue (origin), Thu, Sat.
    static let busy: Set<Date> = [d(2026, 11, 3), d(2026, 11, 5), d(2026, 11, 7)]
    static let booked: Set<Date> = Set((2...8).map { d(2026, 11, $0) })
}
