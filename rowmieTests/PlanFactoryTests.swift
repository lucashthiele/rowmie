import Foundation
import Testing
@testable import rowmie

@Suite("Plan generation")
struct PlanFactoryTests {
    private func template(_ id: String) throws -> CreatePlanCatalogTemplate {
        try #require(CreatePlanCatalogTemplate.catalog.first { $0.id == id })
    }

    private func catalog(_ id: String, weekdays: Set<Int>, date: Date, reference: Int? = 127,
                         test: Bool = false) throws -> PlanFactory.Result {
        PlanFactory.makeCatalog(.init(template: try template(id), weekdays: weekdays, date: date,
                                      referenceSeconds: reference, startsWithTest: test))
    }

    // MARK: Catalog

    @Test("Beginner: 6 weeks on the chosen days, from the start date")
    func beginnerDates() throws {
        let r = try catalog("iniciante", weekdays: [2, 4, 6], date: day(2026, 10, 12))
        #expect(r.sessions.count == 18)
        #expect(r.sessions.prefix(4).map(\.date) == [day(2026, 10, 12), day(2026, 10, 14), day(2026, 10, 16), day(2026, 10, 19)])
        #expect(r.sessions.last?.date == day(2026, 11, 20))
        #expect(r.plan.start == day(2026, 10, 12))
        #expect(r.plan.totalWeeks == 6)
        #expect(r.plan.daysPerWeek == 3)
        #expect(r.plan.raceText == nil)
        #expect(r.plan.name == "Iniciante — primeiros 5000 m")
    }

    @Test("Starting midweek does not shorten the Plan")
    func midweekStart() throws {
        let r = try catalog("iniciante", weekdays: [2, 4, 6], date: day(2026, 10, 14))
        #expect(r.sessions.count == 18)
        #expect(r.sessions.first?.date == day(2026, 10, 14))
        #expect(r.sessions.last?.date == day(2026, 11, 23))
    }

    @Test("The time of the chosen date is ignored")
    func timeOfDayIgnored() throws {
        let r = try catalog("iniciante", weekdays: [2], date: day(2026, 10, 12).addingTimeInterval(15 * 3600))
        #expect(r.sessions.first?.date == day(2026, 10, 12))
    }

    @Test("Week 4 is Recovery, and the last two weeks are exempt from that rule", arguments: [
        ("iniciante", [PlanPhase.base, .base, .build, .recovery, .peak, .taper]),
        ("2000", [.base, .base, .build, .recovery, .peak, .peak, .taper, .taper]),
        ("resistencia", [.base, .base, .base, .recovery, .build, .build, .peak, .taper]),
    ])
    func phases(id: String, expected: [PlanPhase]) throws {
        #expect(PlanFactory.phasesFor(try template(id)) == expected)
    }

    @Test("Beginner: load grows, then drops for Recovery and taper")
    func beginnerLoad() throws {
        let r = try catalog("iniciante", weekdays: [2, 4], date: day(2026, 10, 12))
        #expect(r.sessions.map(\.shape) == [
            .steady(minutes: 20), .steady(minutes: 20),
            .steady(minutes: 20), .steady(minutes: 20),
            .intervals(reps: 4, meters: 500), .steady(minutes: 25),
            .steady(minutes: 20), .steady(minutes: 20),
            .intervals(reps: 5, meters: 500), .steady(minutes: 30),
            .steady(minutes: 20), .steady(minutes: 20),
        ])
    }

    @Test("2000 m: counted back from the race, with a test at the end")
    func raceDates() throws {
        let r = try catalog("2000", weekdays: [3, 5, 7], date: day(2026, 12, 19))
        #expect(r.plan.start == day(2026, 10, 24))
        #expect(r.plan.raceText == "prova 19 dez")
        #expect(r.sessions.first?.date == day(2026, 10, 24))
        #expect(r.sessions.last?.date == day(2026, 12, 19))
        #expect(r.sessions.last?.isTest == true)
        #expect(r.sessions.filter(\.isTest).count == 1)
    }

    @Test("2000 m: the first Session of the week is Intervals, according to the phase")
    func raceQuality() throws {
        let r = try catalog("2000", weekdays: [2], date: day(2026, 12, 21))
        #expect(r.sessions.map(\.shape) == [
            .intervals(reps: 6, meters: 500), .intervals(reps: 6, meters: 500), .intervals(reps: 4, meters: 1000),
            .intervals(reps: 3, meters: 500), .intervals(reps: 4, meters: 500), .intervals(reps: 4, meters: 500),
            .intervals(reps: 2, meters: 500), .intervals(reps: 2, meters: 500), .test,
        ])
    }

    @Test("Endurance: Intervals only from the build phase on")
    func enduranceQuality() throws {
        let r = try catalog("resistencia", weekdays: [2], date: day(2026, 10, 12))
        #expect(r.sessions.map(\.shape) == [
            .steady(minutes: 40), .steady(minutes: 40), .steady(minutes: 45), .steady(minutes: 30),
            .intervals(reps: 5, meters: 1000), .intervals(reps: 5, meters: 1000), .intervals(reps: 5, meters: 1000),
            .steady(minutes: 30),
        ])
    }

    @Test("Without a Reference Pace, the Plan opens with the Test Session")
    func startsWithTest() throws {
        let r = try catalog("iniciante", weekdays: [2, 4], date: day(2026, 10, 12), reference: nil, test: true)
        #expect(r.sessions.first?.shape == .test)
        #expect(r.sessions.filter(\.isTest).count == 1)
        #expect(r.plan.referenceSeconds == nil)
        #expect(r.plan.reference.pace == "—")
        #expect(r.plan.reference.detail == "Definido na Sessão de teste")
    }

    @Test("The given Reference Pace goes into the Plan")
    func keepsReference() throws {
        let r = try catalog("iniciante", weekdays: [2], date: day(2026, 10, 12), reference: 127)
        #expect(r.plan.referenceSeconds == 127)
        #expect(r.plan.reference.pace == "2:07,0 /500 m")
    }

    // MARK: Custom

    private func custom(_ weeks: [CreatePlanCustomWeek], start: Date = day(2026, 10, 12), reference: Int? = 120,
                        test: Bool = false) -> PlanFactory.Result {
        PlanFactory.makeCustom(.init(name: "  Meu plano ", goal: " Remar mais ", start: start, weeks: weeks,
                                     referenceSeconds: reference, includeTest: test))
    }

    @Test("Sessions land on the chosen weekday, in order")
    func customDates() {
        let r = custom([.init(sessions: [.init(name: "B", day: 6), .init(name: "A", day: 0)]),
                        .init(sessions: [.init(name: "C", day: 2)])])
        #expect(r.sessions.map(\.title) == ["A", "B", "C"])
        #expect(r.sessions.map(\.date) == [day(2026, 10, 12), day(2026, 10, 18), day(2026, 10, 21)])
        #expect(r.plan.name == "Meu plano")
        #expect(r.plan.goal == "Remar mais")
        #expect(r.plan.totalWeeks == 2)
        #expect(r.plan.daysPerWeek == 2)
        #expect(r.plan.weekdays == [1, 2, 4])
    }

    @Test("Days before the start are dropped")
    func customSkipsPast() {
        let r = custom([.init(sessions: [.init(name: "Segunda", day: 0), .init(name: "Quinta", day: 3)])], start: day(2026, 10, 14))
        #expect(r.sessions.map(\.title) == ["Quinta"])
    }

    @Test("Without a Reference Pace, the test takes the first free day even if not requested")
    func customForcesTest() {
        let r = custom([.init(sessions: [.init(name: "A", day: 0)])], reference: nil)
        #expect(r.sessions.map(\.isTest) == [false, true])
        #expect(r.sessions.last?.date == day(2026, 10, 13))
        #expect(r.sessions.first?.draft?.paceReference == 130)
    }

    @Test("The Blocks built by the athlete become the Session's Blocks")
    func customBlocks() throws {
        let r = custom([.init(sessions: [.init(name: "Tiros", day: 0, blocks: [
            .init(kind: .warmup, minutes: 10), .init(kind: .work, minutes: 4.5), .init(kind: .rest, minutes: 2), .init(kind: .cooldown, minutes: 5),
        ])])])
        let session = try #require(r.sessions.first)
        let blocks = try #require(session.draft).items.flatMap(\.expanded)
        #expect(blocks.map(\.kind) == [.warmup, .work, .rest, .cooldown])
        #expect(blocks.map(\.duration) == [.time(seconds: 600), .time(seconds: 270), .time(seconds: 120), .time(seconds: 300)])
        #expect(session.shape == .steady(minutes: 21))
    }

    @Test("A Session without Blocks gets the default 30 min in zone 2")
    func customDefaultBlocks() throws {
        let r = custom([.init(sessions: [.init(name: "Leve", day: 0)])])
        let blocks = try #require(r.sessions.first?.draft).items.flatMap(\.expanded)
        #expect(blocks.map(\.duration) == [.time(seconds: 300), .time(seconds: 1200), .time(seconds: 300)])
        #expect(blocks[1].target == .heartRateZone(2))
    }

    @Test("A Plan without weeks is still valid")
    func customEmpty() {
        let r = custom([])
        #expect(r.sessions.isEmpty)
        #expect(r.plan.totalWeeks == 1)
        #expect(r.plan.daysPerWeek == 0)
    }
}
