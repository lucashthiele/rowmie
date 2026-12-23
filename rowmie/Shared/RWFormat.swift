import Foundation

/// Language and region used by every format. Follows the iPhone; tests replace it with `withValue`.
enum RWLocale {
    @TaskLocal nonisolated static var current: Locale = .autoupdatingCurrent

    /// Language the app is shown in: "en" or "pt-BR".
    static var appLanguage: String { Bundle.main.preferredLocalizations.first ?? "en" }
    /// Texts of one of the app's languages.
    static func bundle(for language: String) -> Bundle? {
        Bundle.main.path(forResource: language, ofType: "lproj").flatMap(Bundle.init(path:))
    }
}

/// Dates, times, numbers and week rules, all by region (separators, date order, 12/24 h clock, first weekday).
enum RWFormat {
    static var locale: Locale { RWLocale.current }

    // MARK: Week

    /// Gregorian calendar whose week starts on the region's first weekday.
    static var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.locale = locale
        c.firstWeekday = firstWeekday
        return c
    }

    private static var firstWeekday: Int {
        switch locale.firstDayOfWeek {
        case .sunday: 1
        case .monday: 2
        case .tuesday: 3
        case .wednesday: 4
        case .thursday: 5
        case .friday: 6
        case .saturday: 7
        @unknown default: 2
        }
    }

    /// Calendar weekday numbers (Sunday = 1 ... Saturday = 7) in the region's order.
    static var weekdays: [Int] { (0..<7).map(weekday(atPosition:)) }
    /// Position (0...6) of a Calendar weekday in the region's week.
    static func position(ofWeekday w: Int) -> Int { (w - firstWeekday + 7) % 7 }
    static func weekday(atPosition p: Int) -> Int { (firstWeekday - 1 + p) % 7 + 1 }

    /// "Mon" / "seg"
    static func weekdayShort(_ w: Int) -> String {
        calendar.shortStandaloneWeekdaySymbols[w - 1].replacingOccurrences(of: ".", with: "")
    }
    /// "Monday" / "segunda-feira"
    static func weekdayLong(_ w: Int) -> String { calendar.standaloneWeekdaySymbols[w - 1] }
    /// "M" / "S"
    static func weekdayLetter(_ w: Int) -> String { calendar.veryShortStandaloneWeekdaySymbols[w - 1] }

    // MARK: Dates

    private static func format(_ d: Date, _ style: Date.FormatStyle) -> String { d.formatted(style.locale(locale)) }

    /// "Saturday, October 31"
    static func fullDate(_ d: Date) -> String { format(d, .dateTime.weekday(.wide).day().month(.wide)) }
    /// "Sat, Oct 31"
    static func mediumDate(_ d: Date) -> String { format(d, .dateTime.weekday(.abbreviated).day().month(.abbreviated)) }
    /// "Oct 31"
    static func shortDate(_ d: Date) -> String { format(d, .dateTime.day().month(.abbreviated)) }
    /// "Oct 31, 2026"
    static func shortDateYear(_ d: Date) -> String { format(d, .dateTime.day().month(.abbreviated).year()) }
    /// "October 31, 2026"
    static func longDate(_ d: Date) -> String { format(d, .dateTime.day().month(.wide).year()) }
    /// "October 2026"
    static func month(_ d: Date) -> String { format(d, .dateTime.month(.wide).year()) }
    /// "10/31"
    static func numericDate(_ d: Date) -> String { format(d, .dateTime.day(.defaultDigits).month(.defaultDigits)) }
    /// "Oct 31 at 6:05 PM"
    static func shortDateTime(_ d: Date) -> String { "\(shortDate(d)), \(time(d))" }
    /// "Saturday, October 31 · 6:05 PM"
    static func fullDateTime(_ d: Date) -> String { "\(capitalizedFirst(fullDate(d))) · \(time(d))" }

    /// "6:05 PM" / "18:05"
    static func time(_ d: Date) -> String { format(d, .dateTime.hour().minute()) }
    /// Time of day from the minutes since 00:00.
    static func time(minutes: Int) -> String {
        let start = calendar.startOfDay(for: .now)
        return time(calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: start) ?? start)
    }

    /// For VoiceOver: "7 minutes, 48 seconds"
    static func spokenDuration(_ seconds: Double) -> String {
        Duration.seconds(Int(seconds.rounded()))
            .formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide).locale(locale))
    }

    // MARK: Numbers

    static var decimalSeparator: String { locale.decimalSeparator ?? "." }

    static func integer(_ n: Int) -> String { n.formatted(.number.locale(locale)) }
    /// Fixed number of decimals: "31.0"
    static func decimal(_ v: Double, digits: Int = 1) -> String {
        v.formatted(.number.precision(.fractionLength(digits)).locale(locale))
    }
    /// "7,640 m"
    static func meters(_ m: Int) -> String { "\(integer(m)) m" }
    /// "38.2 km"
    static func km(_ km: Double) -> String { "\(decimal(km)) km" }
    /// Seconds per 500 m with tenths, without the unit: "2:07.3"
    static func pace(_ s: Double) -> String {
        let tenths = Int((s * 10).rounded())
        return String(format: "%d:%02d", tenths / 600, (tenths / 10) % 60) + decimalSeparator + String(tenths % 10)
    }

    /// Typed number, with either decimal separator.
    static func parseDecimal(_ text: String) -> Double? {
        Double(text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
    }

    // MARK: Text

    /// "a, b, and c"
    static func list(_ items: [String]) -> String { items.formatted(.list(type: .and).locale(locale)) }

    /// Upper-cases only the first letter: Portuguese weekdays and months are lower-case mid-sentence.
    static func capitalizedFirst(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }
}
