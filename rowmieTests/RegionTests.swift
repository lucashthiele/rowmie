import Foundation
import Testing
@testable import rowmie

/// Runs `body` as if the iPhone used this language and region.
func withRegion<R>(_ identifier: String, _ body: () throws -> R) rethrows -> R {
    try RWLocale.$current.withValue(Locale(identifier: identifier), operation: body)
}

@Suite("Formats by region")
struct RegionFormatTests {
    /// Saturday, 31 October 2026, 18:05.
    private let moment = day(2026, 10, 31).addingTimeInterval(18 * 3600 + 300)

    @Test("Numbers use the region's separators, even when the language is English", arguments: [
        ("en_US", "7,640 m", "38.2 km", "2:07.3"), ("en_GB", "7,640 m", "38.2 km", "2:07.3"),
        ("pt_BR", "7.640 m", "38,2 km", "2:07,3"), ("en_BR", "7.640 m", "38,2 km", "2:07,3"),
    ])
    func numbers(region: String, meters: String, km: String, pace: String) {
        withRegion(region) {
            #expect(RWFormat.meters(7640) == meters)
            #expect(RWFormat.km(38.2) == km)
            #expect(RWFormat.pace(127.3) == pace)
            #expect(ReferencePaceFormat.pace(127.3) == pace)
            #expect(WorkoutFormat.pace(127.3) == pace)
            #expect(SessionEditorFormat.pace(127.3) == pace)
        }
    }

    @Test("Dates follow the region's order", arguments: [
        ("en_US", "Saturday, October 31", "Oct 31", "October 31, 2026"),
        ("en_GB", "Saturday 31 October", "31 Oct", "31 October 2026"),
        ("pt_BR", "sábado, 31 de outubro", "31 de out.", "31 de outubro de 2026"),
    ])
    func dates(region: String, full: String, short: String, long: String) {
        withRegion(region) {
            #expect(RWFormat.fullDate(moment) == full)
            #expect(RWFormat.shortDate(moment) == short)
            #expect(RWFormat.longDate(moment) == long)
        }
    }

    @Test("The clock is 12 or 24 h depending on the region", arguments: [
        ("en_US", "6:05\u{202F}PM", "6:30\u{202F}AM"), ("en_GB", "18:05", "06:30"), ("pt_BR", "18:05", "06:30"),
    ])
    func clock(region: String, evening: String, morning: String) {
        withRegion(region) {
            #expect(RWFormat.time(moment) == evening)
            #expect(RWFormat.time(minutes: 390) == morning)
        }
    }

    @Test("The week starts on Sunday in the US and Brazil, and on Monday in the UK", arguments: [
        ("en_US", [1, 2, 3, 4, 5, 6, 7], "Sun"), ("pt_BR", [1, 2, 3, 4, 5, 6, 7], "dom"),
        ("en_GB", [2, 3, 4, 5, 6, 7, 1], "Mon"),
    ])
    func week(region: String, order: [Int], first: String) {
        withRegion(region) {
            #expect(RWFormat.weekdays == order)
            #expect(RWFormat.weekdayShort(order[0]) == first)
            #expect(order.map(PlanActionsCalendar.position(ofWeekday:)) == Array(0...6))
            #expect((0...6).map(PlanFactory.weekday(ofPosition:)) == order)
        }
    }

    @Test("Typed decimals accept a comma or a point", arguments: ["72.5", "72,5", " 72,5 "])
    func typedDecimal(text: String) {
        #expect(RWFormat.parseDecimal(text) == 72.5)
    }
}

@Suite("Plan weeks by region")
struct RegionWeekTests {
    /// Starts on Wednesday, 7 October 2026, with a Session on Sunday the 11th.
    private func store() -> PlanStore {
        let plan = PlanActionsPlan(name: "P", goal: "", start: day(2026, 10, 7), totalWeeks: 2, raceText: nil, daysPerWeek: 2,
                                   weekdays: [1, 4], phases: [], reference: PlanFactory.reference(seconds: nil))
        let now = day(2026, 10, 7)
        return PlanStore(plan: plan, sessions: [.init(date: day(2026, 10, 7), shape: .steady(minutes: 30)),
                                                .init(date: day(2026, 10, 11), shape: .steady(minutes: 40))], clock: { now })
    }

    @Test("A Sunday Session closes the week in the UK and opens the next one in Brazil", arguments: [("en_GB", 1), ("pt_BR", 2)])
    func sunday(region: String, week: Int) {
        withRegion(region) {
            #expect(store().weekNumber(of: day(2026, 10, 11)) == week)
        }
    }

    @Test("The week strip on Today starts on the region's first day", arguments: [("en_GB", 5), ("en_US", 4)])
    func strip(region: String, first: Int) {
        withRegion(region) {
            #expect(store().todayContent.week.first?.number == first)
        }
    }

    @Test("A missed Session is offered the free Sunday only where Sunday is still in the week",
          arguments: [("en_GB", "Move to Sunday"), ("en_US", "Reschedule")])
    func suggestion(region: String, primary: String) {
        withRegion(region) {
            let today = day(2026, 10, 10) // Saturday
            let plan = store().plan
            let s = PlanStore(plan: plan, sessions: [.init(date: day(2026, 10, 8), shape: .steady(minutes: 30))], clock: { today })
            #expect(s.todayContent.suggestion?.primary == primary)
        }
    }

    @Test("Dates chosen in the Custom builder land on the chosen weekday", arguments: ["en_GB", "en_US"])
    func custom(region: String) {
        withRegion(region) {
            let sunday = PlanActionsCalendar.position(ofWeekday: 1)
            let r = PlanFactory.makeCustom(.init(name: "P", goal: "", start: day(2026, 10, 1), weeks: [
                .init(sessions: []), .init(sessions: [.init(name: "Long", day: sunday)])], referenceSeconds: 120, includeTest: false))
            #expect(r.sessions.map { PlanActionsCalendar.cal.component(.weekday, from: $0.date) } == [1])
            #expect(r.plan.weekdays == [1])
        }
    }

    @Test("Changing the days keeps every Session inside its own week", arguments: [("en_GB", 11), ("en_US", 4)])
    func changeDays(region: String, sunday: Int) {
        withRegion(region) {
            let now = day(2026, 10, 1)
            let plan = PlanActionsPlan(name: "P", goal: "", start: day(2026, 10, 1), totalWeeks: 2, raceText: nil, daysPerWeek: 1,
                                       weekdays: [4], phases: [], reference: PlanFactory.reference(seconds: nil))
            let s = PlanStore(plan: plan, sessions: [.init(date: day(2026, 10, 7), shape: .steady(minutes: 30))], clock: { now })
            s.changeWeekdays([1])
            #expect(s.sessions.map(\.date) == [day(2026, 10, sunday)])
        }
    }
}
