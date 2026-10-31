import Foundation

/// Persisted at `athlete/profile`. Bump `version` on breaking schema changes.
struct AthleteDataProfileDocument: Codable, Equatable {
    var version: Int = 1
    var profile: ProfileHRZonesProfile
    var updatedAt: Date = .now
}

/// One point of the Reference Pace history (seconds per 500 m).
struct AthleteDataPacePoint: Codable, Equatable {
    var date: Date
    var paceSeconds: Double
}

/// Persisted at `athlete/referencePace`: the current value plus the history used by the chart.
struct AthleteDataReferencePaceDocument: Codable, Equatable {
    var version: Int = 1
    /// 2000 m time in seconds; the pace per 500 m is `time2000 / 4`.
    var time2000: Double
    var date: Date
    var source: ReferencePaceSource
    var history: [AthleteDataPacePoint]
    var updatedAt: Date = .now

    var pace: Double { time2000 / 4 }
}

struct AthleteDataCalendarPrefs: Codable, Equatable {
    var publishEnabled = false
    /// Minutes since 00:00.
    var defaultMinutes = 6 * 60 + 30
    /// Weekday raw value (`CalendarScheduleWeekday`) → minutes since 00:00. String keys keep the JSON an object.
    var exceptions: [String: Int] = [:]
}

struct AthleteDataBackupPrefs: Codable, Equatable {
    var folderName: String?
    var folderLocation: String?
    var lastBackup: Date?
}

/// Persisted at `athlete/settings`.
struct AthleteDataSettingsDocument: Codable, Equatable {
    var version: Int = 1
    var appearance: SettingsAppearance = .dark
    var voiceCues = VoiceCuesState()
    var calendar = AthleteDataCalendarPrefs()
    var backup = AthleteDataBackupPrefs()
    var didFinishOnboarding = false
    var updatedAt: Date = .now
}

extension AthleteDataCalendarPrefs {
    var state: CalendarScheduleState {
        var ex: [CalendarScheduleWeekday: CalendarScheduleTime] = [:]
        for (k, v) in exceptions {
            if let raw = Int(k), let day = CalendarScheduleWeekday(rawValue: raw) {
                ex[day] = CalendarScheduleTime(hour: v / 60, minute: v % 60)
            }
        }
        return CalendarScheduleState(publishEnabled: publishEnabled,
                                     defaultTime: CalendarScheduleTime(hour: defaultMinutes / 60, minute: defaultMinutes % 60),
                                     exceptions: ex)
    }

    init(_ state: CalendarScheduleState) {
        publishEnabled = state.publishEnabled
        defaultMinutes = state.defaultTime.minutes
        exceptions = Dictionary(uniqueKeysWithValues: state.exceptions.map { (String($0.key.rawValue), $0.value.minutes) })
    }
}

enum AthleteDataFormat {
    static func time(minutes: Int) -> String { String(format: "%02d:%02d", minutes / 60, minutes % 60) }

    /// "12 out"
    static func shortDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_BR")
        f.dateFormat = "d MMM"
        return f.string(from: date).replacingOccurrences(of: ".", with: "")
    }

    /// "Hoje, 07:12" / "12 out, 07:12"
    static func lastBackup(_ date: Date) -> String {
        let hm = DateFormatter(); hm.dateFormat = "HH:mm"
        let day = Calendar.current.isDateInToday(date) ? "Hoje" : shortDate(date)
        return "\(day), \(hm.string(from: date))"
    }
}
