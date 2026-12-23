import Foundation

enum CalendarScheduleWeekday: Int, CaseIterable, Identifiable {
    case monday = 0, tuesday, wednesday, thursday, friday, saturday, sunday
    var id: Int { rawValue }
    /// Calendar weekday number (Sunday = 1 ... Saturday = 7).
    private var weekday: Int { (rawValue + 1) % 7 + 1 }
    var name: String { RWFormat.capitalizedFirst(RWFormat.weekdayLong(weekday)) }
    /// All days, from the region's first weekday.
    static var ordered: [Self] {
        allCases.sorted { RWFormat.position(ofWeekday: $0.weekday) < RWFormat.position(ofWeekday: $1.weekday) }
    }
}

/// Time of day in minutes since 00:00 (avoids Date/time zone in mock data).
struct CalendarScheduleTime: Equatable {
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

enum CalendarScheduleAccess { case granted, denied }

struct CalendarScheduleState: Equatable {
    var publishEnabled: Bool
    var access: CalendarScheduleAccess = .granted
    var defaultTime: CalendarScheduleTime
    var exceptions: [CalendarScheduleWeekday: CalendarScheduleTime] = [:]
}

enum CalendarScheduleMock {
    static let off = CalendarScheduleState(publishEnabled: false, defaultTime: .init(hour: 6, minute: 30))
    static let on = CalendarScheduleState(publishEnabled: true, defaultTime: .init(hour: 6, minute: 30))
    static let withExceptions = CalendarScheduleState(
        publishEnabled: true, defaultTime: .init(hour: 6, minute: 30),
        exceptions: [.saturday: .init(hour: 8), .sunday: .init(hour: 9, minute: 30)])
    static let denied = CalendarScheduleState(publishEnabled: true, access: .denied, defaultTime: .init(hour: 6, minute: 30))
}
