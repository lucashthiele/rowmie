import Foundation
import Testing
@testable import rowmie

@Suite("Create a Plan from the catalog")
struct CreatePlanCatalogTests {
    private let vm = CreatePlanCatalogViewModel(hasPlanActive: false, calendarEnabled: false, clock: { day(2026, 10, 12).addingTimeInterval(23 * 3600) })
    private let beginner = CreatePlanCatalogTemplate.catalog[0], race = CreatePlanCatalogTemplate.catalog[1]
    private func inDays(_ n: Int) -> Date { Calendar.current.date(byAdding: .day, value: n, to: day(2026, 10, 12))! }

    @Test("Choosing a template brings its default frequency and days")
    func choose() {
        #expect(!vm.next(from: .template))
        vm.choose(beginner)
        #expect(vm.next(from: .template))
        #expect(vm.daysSorted == [2, 4, 6])
        vm.toggleDay(4)
        vm.choose(beginner)
        #expect(vm.daysSorted == [2, 6])
        #expect(CreatePlanCatalogViewModel.daysDefault(2) == [3, 6])
        #expect(CreatePlanCatalogViewModel.daysDefault(4) == [2, 3, 5, 6])
    }

    @Test("Cannot select more days than the frequency")
    func days() {
        vm.choose(beginner)
        vm.toggleDay(7)
        #expect(vm.daysSorted == [2, 4, 6])
        vm.changeFrequency(2)
        #expect(vm.daysSorted == [2, 4])
        #expect(vm.next(from: .frequency))
        vm.toggleDay(2)
        #expect(!vm.next(from: .frequency))
        vm.toggleDay(7)
        #expect(vm.daysSorted == [4, 7])
    }

    @Test("A start in the past and a race too close are rejected")
    func dates() {
        #expect(!vm.datesValid)
        #expect(vm.errorDates == nil)
        #expect(vm.start == vm.date && vm.end == vm.date)
        // The suggested date is tomorrow.
        #expect(Calendar.current.isDate(vm.date, inSameDayAs: inDays(1)))
        vm.choose(beginner)
        vm.date = inDays(0)
        #expect(vm.next(from: .dates))
        #expect(vm.start == inDays(0))
        #expect(vm.end == inDays(42))
        vm.date = inDays(-1)
        #expect(vm.errorDates == "A data de início já passou. Escolha hoje ou uma data futura.")
        vm.choose(race)
        vm.date = inDays(55)
        #expect(vm.errorDates?.contains("8 semanas") == true)
        vm.date = inDays(56)
        #expect(vm.errorDates == nil)
        #expect(vm.start == inDays(0))
        #expect(vm.end == inDays(56))
    }

    @Test("Without a Reference Pace: opening test, or manual pace from 1:30 to 3:20")
    func pace() {
        #expect(vm.startsWithSessionTest)
        #expect(vm.paceEffective == nil)
        vm.paceManual = true
        vm.paceManualSeconds = 89
        #expect(!vm.next(from: .pace))
        vm.paceManualSeconds = 90
        #expect(vm.next(from: .pace))
        #expect(vm.paceEffective == 90)
        #expect(!vm.startsWithSessionTest)
        let known = CreatePlanCatalogViewModel(paceReferenceSeconds: 127)
        #expect(known.paceEffective == 127)
        known.includeSessionTest = false
        #expect(!known.startsWithSessionTest)
    }

    @Test("Steps lead up to the preview")
    func steps() {
        for step in [CreatePlanCatalogStep.template, .frequency, .dates, .pace, .previa] { vm.advance(step) }
        #expect(vm.path == [.frequency, .dates, .pace, .previa])
        #expect(vm.next(from: .previa))
    }

    @Test("With an active Plan it asks for confirmation, then creates and offers the calendar")
    func createWithActivePlan() async throws {
        let vm = CreatePlanCatalogViewModel(hasPlanActive: true)
        var created = 0
        vm.onCreate = { _ in created += 1 }
        vm.create {}
        #expect(vm.confirmingEnd)
        #expect(vm.creation == .idle)
        vm.confirmCreation {}
        #expect(vm.creation == .creating)
        try await eventually { vm.path == [.calendar] }
        #expect(created == 1)
        #expect(!vm.hasPlanActive)
    }

    @Test("Without an active Plan or calendar, it creates and finishes right away")
    func createDirectly() async throws {
        var finished = false
        vm.create { finished = true }
        try await eventually { finished }
        #expect(vm.creation == .idle)
    }

    @Test("Catalog texts")
    func texts() {
        #expect(beginner.durationText == "6 sem.")
        #expect(CreatePlanCatalogFormat.date(day(2026, 10, 12)) == "12 de outubro de 2026")
        #expect(CreatePlanCatalogFormat.dayShort(1) == "dom")
        #expect(CreatePlanCatalogFormat.dayLongo(7) == "sábado")
        #expect(CreatePlanCatalogStep.allCases.map(\.title) == ["Escolher modelo", "Frequência e dias", "Datas", "Pace de referência", "Prévia", "Calendário"])
    }
}

@Suite("Build a custom Plan")
struct CreatePlanCustomTests {
    private let vm = CreatePlanCustomViewModel()

    @Test("The number of weeks stays between 1 and 24")
    func weekLimits() {
        vm.definirWeeks(30)
        #expect(vm.weeks.count == 24)
        vm.duplicateWeek(vm.weeks[0].id)
        #expect(vm.weeks.count == 24)
        vm.definirWeeks(0)
        #expect(vm.weeks.count == 1)
        vm.removeWeek(vm.weeks[0].id)
        #expect(vm.weeks.count == 1)
    }

    @Test("Add, copy, duplicate, clear and delete")
    func editing() throws {
        let week = vm.weeks[0].id
        vm.addSession(week: week, day: 4)
        vm.addSession(week: week, day: 1)
        #expect(vm.weeks[0].sessions.map(\.day) == [1, 4])
        #expect(vm.daysFree(vm.weeks[0]) == [0, 2, 3, 5, 6])
        vm.copySession(vm.weeks[0].sessions[0], week: week, forDay: 2)
        #expect(vm.weeks[0].sessions.map(\.day) == [1, 2, 4])
        vm.duplicateWeek(week)
        #expect(vm.totalSessions == 6)
        #expect(Set(vm.weeks.flatMap(\.sessions).map(\.id)).count == 6)
        vm.deleteSession(vm.weeks[0].sessions[0].id, week: week)
        #expect(vm.totalSessions == 5)
        vm.clearWeek(week)
        #expect(vm.totalSessions == 3)
        vm.removeWeek(week)
        #expect(vm.weeks.count == 1)
        let unknown = UUID()
        vm.addSession(week: unknown, day: 0); vm.clearWeek(unknown); vm.duplicateWeek(unknown)
        vm.copySession(vm.weeks[0].sessions[0], week: unknown, forDay: 0); vm.deleteSession(unknown, week: unknown)
        #expect(vm.totalSessions == 3)
    }

    @Test("Copying the Test Session gives a regular Session with the same Blocks")
    func copyTest() {
        let copy = CreatePlanCustomSession(name: "Teste", day: 0, blocks: [.init(kind: .work, minutes: 8)], isTest: true).copy(day: 3)
        #expect(!copy.isTest)
        #expect(copy.day == 3)
        #expect(copy.durationMinutes == 8)
    }

    @Test("The test is required without a Reference Pace and optional with one")
    func test() {
        vm.includeTest = false
        #expect(vm.testActive)
        #expect(vm.paceText == nil)
        let known = CreatePlanCustomViewModel(paceReferenceSeconds: 127)
        #expect(!known.testActive)
        #expect(known.paceText == "2:07 /500 m")
    }

    @Test("The end is the last day of the last week")
    func end() {
        vm.start = Calendar.current.startOfDay(for: day(2026, 10, 12))
        vm.definirWeeks(2)
        #expect(Calendar.current.isDate(vm.end, inSameDayAs: day(2026, 10, 25)))
    }

    @Test("Saving requires a name and at least one Session")
    func save() async {
        var finished = 0
        vm.name = "  "
        vm.addSession(week: vm.weeks[0].id, day: 0)
        await vm.save { finished += 1 }
        #expect(vm.triedSave)
        #expect(finished == 0)
        vm.name = "Meu plano"
        await vm.save { finished += 1 }
        #expect(finished == 1)
        #expect(vm.state == .editing)
        let failing = CreatePlanCustomViewModel(simulateError: true)
        failing.name = "A"; failing.addSession(week: failing.weeks[0].id, day: 0)
        await failing.save { finished += 1 }
        #expect(finished == 1)
        guard case .error = failing.state else { Issue.record("expected an error"); return }
    }
}

@Suite("Plan Editor")
struct PlanEditorTests {
    private let vm = PlanEditorViewModel(name: "Plano", goal: "", weeks: [.init(sessions: [.init(name: "Feita", day: 0, done: true), .init(name: "Livre", day: 2)])])

    @Test("Weeks: add, duplicate without the status, and remove, up to 24")
    func weeks() {
        #expect(vm.hasDoneSessions && vm.hasSession)
        #expect(vm.isLocked(week: vm.weeks[0]))
        vm.duplicate(week: vm.weeks[0].id)
        #expect(vm.weeks[1].sessions.map(\.name) == ["Feita", "Livre"])
        #expect(!vm.isLocked(week: vm.weeks[1]))
        vm.remove(week: vm.weeks[1].id)
        vm.remove(week: vm.weeks[0].id)
        #expect(vm.weeks.count == 1)
        for _ in 0..<30 { vm.addWeek() }
        vm.duplicate(week: vm.weeks[0].id)
        #expect(vm.weeks.count == 24)
    }

    @Test("A completed Session cannot be removed")
    func sessions() {
        let week = vm.weeks[0].id
        vm.copy(session: vm.weeks[0].sessions[0], week: week, toDay: 4)
        #expect(vm.weeks[0].sessions.last?.done == false)
        for s in vm.weeks[0].sessions { vm.remove(session: s.id, week: week) }
        #expect(vm.weeks[0].sessions.map(\.name) == ["Feita"])
        let unknown = UUID()
        vm.addSession(week: unknown, day: 0); vm.remove(session: unknown, week: unknown)
        vm.copy(session: vm.weeks[0].sessions[0], week: unknown, toDay: 1)
        #expect(vm.weeks[0].sessions.count == 1)
    }

    @Test("Saving requires a name; after an error it can be retried")
    func save() async {
        var saved = 0
        vm.onSaved = { saved += 1 }
        vm.name = " "
        await vm.save()
        #expect(vm.triedSave && saved == 0)
        vm.name = "Plano"; vm.simulateError = true
        await vm.save()
        #expect(vm.saveState == .error)
        await vm.save()
        #expect(vm.saveState == .idle)
        #expect(saved == 1)
    }
}

@Suite("Session Editor")
struct SessionEditorTests {
    private let work = SessionEditorBlock(kind: .work, duration: .distance(meters: 500))
    private let rest = SessionEditorBlock(kind: .rest, duration: .time(seconds: 60))

    private func make(_ items: [SessionEditorItem], name: String = "Tiros", done: Bool = false) -> SessionEditorViewModel {
        SessionEditorViewModel(draft: .init(name: name, date: .now, timeOfDay: .now, instruction: "", items: items, done: done, paceReference: 124))
    }

    @Test("Add and edit a Block")
    func blocks() throws {
        let vm = make([])
        #expect(!vm.showErrorValidation)
        vm.newBlock()
        let new = try #require(vm.blockInEditing)
        #expect(new.duration == .distance(meters: 1000))
        vm.confirmBlock(new)
        #expect(vm.draft.items.count == 1)
        #expect(vm.blockInEditing == nil)
        vm.edit(vm.draft.items[0])
        var edited = try #require(vm.blockInEditing)
        edited.kind = .rest
        vm.confirmBlock(edited)
        #expect(vm.blocksExpanded.map(\.kind) == [.rest])
        #expect(vm.showErrorValidation)
        #expect(!vm.canSave)
    }

    @Test("Group into a Repeat, adjust the count and ungroup below 2")
    func repeats() {
        let vm = make([.block(work), .block(rest)])
        #expect(!vm.canGroup)
        vm.group()
        #expect(vm.draft.items.count == 2)
        vm.selection = [work.id, rest.id]
        #expect(vm.canGroup)
        vm.group(times: 3)
        #expect(vm.blocksExpanded.map(\.kind) == [.work, .rest, .work, .rest, .work, .rest])
        let id = vm.draft.items[0].id
        vm.selection = [id]
        #expect(!vm.canGroup)
        vm.edit(vm.draft.items[0])
        #expect(vm.blockInEditing == nil)
        vm.adjustTimes(id, delta: 50)
        #expect(vm.blocksExpanded.count == 40)
        vm.adjustTimes(id, delta: -19)
        #expect(vm.draft.items.map(\.id) == [work.id, rest.id])
        vm.adjustTimes(id, delta: 1)
        #expect(vm.draft.items.count == 2)
    }

    @Test("Duplicate, move and delete")
    func list() {
        let group = SessionEditorItem.repeatGroup(id: UUID(), times: 2, blocks: [work])
        let vm = make([.block(work), group])
        vm.duplicate(group); vm.duplicate(.block(work))
        #expect(vm.draft.items.count == 4)
        #expect(Set(vm.draft.items.map(\.id)).count == 4)
        vm.duplicate(.block(rest))
        #expect(vm.draft.items.count == 4)
        vm.move(from: [2], to: 0)
        #expect(vm.draft.items[0].id == group.id)
        vm.selection = [group.id]
        vm.delete(group)
        #expect(vm.draft.items.count == 3)
        #expect(vm.selection.isEmpty)
    }

    @Test("Saving requires a name and a work Block; an error keeps the draft")
    func save() async {
        var closed = 0
        let unnamed = make([.block(work)], name: " ")
        await unnamed.save()
        #expect(unnamed.triedSave && unnamed.phase == .editing)
        let vm = make([.block(work)])
        vm.onClose = { closed += 1 }
        vm.onSave = { _ in throw StoreFailure() }
        await vm.save()
        #expect(vm.phase == .errorSave && closed == 0)
        vm.onSave = { _ in }
        await vm.save()
        #expect(vm.phase == .editing && closed == 1)
    }

    @Test("Estimated duration by distance uses 2:10/500 m")
    func duration() {
        #expect(work.duration.secondsEstimated == 130)
        #expect(work.duration.text == "500 m")
        #expect(work.duration.byDistance)
        #expect(rest.duration.text == "1:00")
        #expect(!rest.duration.byDistance)
    }
}
