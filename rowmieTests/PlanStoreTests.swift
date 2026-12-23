import Foundation
import Testing
@testable import rowmie

/// Sample Plan: starts Monday, 12 Oct 2026; "today" is Saturday, 31 Oct (week 3).
@Suite("Active Plan")
struct PlanStoreTests {
    private let store = PlanStore.preview()

    private func session(on date: Date) throws -> PlanActionsSession {
        try #require(store.sessions.first { $0.date == date })
    }

    private func template(_ id: String) throws -> CreatePlanCatalogTemplate {
        try #require(CreatePlanCatalogTemplate.catalog.first { $0.id == id })
    }

    // MARK: Creating and ending

    @Test("Creating a Plan ends the active one and keeps its Adherence")
    func creatingEndsActive() throws {
        let closedBefore = store.closedPlans.count
        store.editingSessionID = UUID()
        store.createCatalogPlan(template: try template("iniciante"), weekdays: [2, 4], date: day(2026, 11, 2),
                                referenceSeconds: 127, startsWithTest: false)
        #expect(store.plan?.name == "Beginner — first 5000 m")
        #expect(store.referencePaceSeconds == 127)
        #expect(store.sessions.count == 12)
        #expect(store.closedPlans.count == closedBefore + 1)
        #expect(store.closedPlans[0].name == "2000 m — improve your time")
        // Oct 27 (done), 29 and 31 (pending): 1 of 3.
        #expect(store.closedPlans[0].percent == 33)
        #expect(store.editingSessionID == nil)
    }

    @Test("Creating without an active Plan leaves the history alone")
    func creatingFirstPlan() {
        let empty = PlanStore(clock: { day(2026, 10, 12) })
        empty.createCustomPlan(name: "Meu plano", goal: "", start: day(2026, 10, 12),
                               weeks: [.init(sessions: [.init(name: "A", day: 1)])], referenceSeconds: 120, includeTest: false)
        #expect(empty.plan?.name == "Meu plano")
        #expect(empty.sessions.map(\.title) == ["A"])
        #expect(empty.closedPlans.isEmpty)
    }

    @Test("A closed Plan records the status of each past Session")
    func endPlanKeepsStatuses() throws {
        store.skip(try session(on: day(2026, 10, 29)).id)
        store.completeSession(try session(on: day(2026, 10, 31)).id, partial: true)
        store.endPlan()
        let closed = try #require(store.closedPlans.first)
        #expect(store.plan == nil)
        #expect(store.sessions.isEmpty)
        #expect(closed.end == day(2026, 10, 31))
        #expect(closed.percent == 100)
        #expect(closed.weeks.map(\.id) == [3])
        #expect(closed.weeks[0].sessions.map(\.status) == [.completed, .skipped, .partial])
    }

    @Test("Ending without a Plan does nothing")
    func endWithoutPlan() {
        let empty = PlanStore()
        empty.endPlan()
        #expect(empty.closedPlans.isEmpty)
        #expect(empty.currentWeek == 1)
    }

    // MARK: Actions

    @Test("Move, skip, complete and remove a Session")
    func sessionActions() throws {
        let id = try session(on: day(2026, 10, 29)).id
        store.move(id, to: day(2026, 11, 1).addingTimeInterval(3600))
        #expect(store.session(id)?.date == day(2026, 11, 1))
        store.skip(id)
        #expect(store.session(id)?.status == .skipped)
        store.completeSession(id, partial: false)
        #expect(store.session(id)?.status == .done)
        store.remove(id)
        #expect(store.session(id) == nil)
    }

    @Test("Actions on an unknown Session are ignored")
    func unknownSession() throws {
        let before = store.sessions
        let draft = try #require(store.editorDraft(for: before[0].id))
        let unknown = UUID()
        store.move(unknown, to: day(2026, 11, 1)); store.skip(unknown)
        store.completeSession(unknown, partial: true); store.apply(draft, to: unknown)
        #expect(store.sessions == before)
        #expect(store.detail(for: unknown) == nil)
        #expect(store.editorDraft(for: unknown) == nil)
        #expect(store.rescheduleSession(for: unknown) == nil)
    }

    @Test("Editing a pending Session changes name and date; a completed one keeps its date")
    func applyDraft() throws {
        let pending = try session(on: day(2026, 11, 3)).id, done = try session(on: day(2026, 10, 27)).id
        for id in [pending, done] {
            var draft = try #require(store.editorDraft(for: id))
            draft.name = "Editada"; draft.date = day(2026, 11, 4)
            store.apply(draft, to: id)
        }
        #expect(store.session(pending)?.fullName == "Editada")
        #expect(store.session(pending)?.date == day(2026, 11, 4))
        #expect(store.session(done)?.fullName == "Editada")
        #expect(store.session(done)?.date == day(2026, 10, 27))
    }

    @Test("Changing the weekdays only moves future pending Sessions")
    func changeWeekdays() {
        store.changeWeekdays([2, 4, 6])
        #expect(store.plan?.weekdays == [2, 4, 6])
        #expect(store.sorted.map(\.date) == [
            day(2026, 10, 27), day(2026, 10, 28), day(2026, 10, 29), day(2026, 10, 31),
            day(2026, 11, 2), day(2026, 11, 4), day(2026, 11, 6),
        ])
        store.changeWeekdays([])
        #expect(store.plan?.weekdays == [2, 4, 6])
    }

    @Test("Changing the weekdays midweek does not move a completed Session")
    func changeWeekdaysMidweek() {
        let midweek = PlanStore(plan: store.plan, sessions: [
            .init(date: day(2026, 10, 26), shape: .steady(minutes: 20), status: .done),
            .init(date: day(2026, 10, 30), shape: .steady(minutes: 20)),
        ], clock: { day(2026, 10, 27) })
        midweek.changeWeekdays([5, 7])
        #expect(midweek.sessions.map(\.date) == [day(2026, 10, 26), day(2026, 10, 29)])
    }

    // MARK: Plan Editor

    @Test("The Plan Editor shows Sessions in the right week and day")
    func planEditorModel() {
        let vm = store.planEditorModel()
        #expect(vm.name == "2000 m — improve your time")
        #expect(vm.weeks.count == 8)
        #expect(vm.weeks[2].sessions.map(\.day) == [2, 4, 6])
        #expect(vm.weeks[2].sessions.map(\.done) == [true, false, false])
        #expect(PlanStore().planEditorModel().weeks.count == 1)
    }

    @Test("Saving the Plan Editor applies the name and the moved, added and removed Sessions")
    func planEditorSave() async throws {
        let vm = store.planEditorModel()
        let moved = vm.weeks[3].sessions[0].id, removed = vm.weeks[3].sessions[1].id
        vm.name = " Novo nome "
        vm.weeks[3].sessions[0].day = 1
        vm.weeks[3].sessions.remove(at: 1)
        vm.addSession(week: vm.weeks[4].id, day: 3)
        await vm.save()
        #expect(store.plan?.name == "Novo nome")
        #expect(store.session(moved)?.date == day(2026, 11, 2))
        #expect(store.session(removed) == nil)
        let added = try #require(store.sessions.first { $0.title == "New Session" })
        #expect(added.date == day(2026, 11, 11))
        // The completed Session does not change.
        #expect(try session(on: day(2026, 10, 27)).status == .done)
    }

    @Test("Saving the Plan Editor without an active Plan creates nothing")
    func planEditorWithoutPlan() {
        let empty = PlanStore()
        empty.applyEdit(name: "X", goal: "", weeks: [.init(sessions: [.init(name: "A", day: 0)])])
        #expect(empty.plan == nil)
        #expect(empty.sessions.isEmpty)
    }

    // MARK: Plan screen

    @Test("The Plan screen groups by week and highlights the current one")
    func planState() throws {
        guard case .active(let a) = store.planState else { Issue.record("expected an active Plan"); return }
        #expect(a.progressTitle == "Week 3 of 8")
        #expect(a.progressTrailing == "race Dec 21")
        #expect(a.weeks.map(\.isCurrent) == [false, false, true, false, false, false, false, false])
        #expect(a.weeks.map(\.isPast) == [true, true, false, false, false, false, false, false])
        #expect(a.groups.map(\.number) == [3, 4])
        #expect(a.groups.map(\.countText) == ["1 of 3", "3 Sessions"])
        #expect(a.groups[0].rows.map(\.status) == [.done, .pending, .pending, .today])
        #expect(a.groups[0].rows.map(\.weekday) == ["Tue", "Wed", "Thu", "Sat"])
        guard case .empty = PlanStore().planState else { Issue.record("expected empty"); return }
    }

    @Test("Each status shows up in the Session row")
    func rowStatuses() {
        let statuses: [(PlanActionsSession, PlanStatus)] = [
            (.init(date: day(2026, 11, 3), shape: .test), .test),
            (.init(date: day(2026, 11, 3), shape: .steady(minutes: 20), status: .partial), .partial),
            (.init(date: day(2026, 11, 3), shape: .steady(minutes: 20), status: .skipped), .skipped),
        ]
        for (session, expected) in statuses { #expect(store.row(for: session).status == expected) }
    }

    // MARK: Detail, editing and rescheduling

    @Test("Session Detail uses the Plan's date, week and pace")
    func detail() throws {
        let d = try #require(store.detail(for: try session(on: day(2026, 10, 31)).id))
        #expect(d.date == "Saturday, October 31")
        #expect(d.week == "Week 3")
        #expect(d.title == "Intervals 4 × 1000 m")
        #expect(d.paceReference == "2:04.0 /500 m")
        #expect(d.status == .pending)
        // A rest day has no detail.
        #expect(store.detail(for: try session(on: day(2026, 10, 28)).id) == nil)
    }

    @Test("The detail of an edited Session comes from its draft")
    func detailFromDraft() throws {
        let id = try session(on: day(2026, 11, 3)).id
        let blocks = [SessionEditorBlock(kind: .work, duration: .distance(meters: 1000), target: .pace(from: 2, to: 4)),
                      SessionEditorBlock(kind: .rest, duration: .time(seconds: 120))]
        store.apply(SessionEditorDraft(name: "Tiros", date: day(2026, 11, 3), timeOfDay: day(2026, 11, 3), instruction: "Força",
                                       items: [.block(.init(kind: .warmup, duration: .time(seconds: 600))),
                                               .repeatGroup(id: UUID(), times: 2, blocks: blocks),
                                               .block(.init(kind: .cooldown, duration: .time(seconds: 300)))],
                                       done: false, paceReference: 124), to: id)
        let d = try #require(store.detail(for: id))
        #expect(d.title == "Tiros")
        #expect(d.instructions == "Força")
        #expect(d.blocksExpanded.map(\.title) == ["Warm-up", "Work · 1000 m", "Rest · 2:00", "Work · 1000 m",
                                                   "Rest · 2:00", "Cool-down"])
        #expect(d.blocksExpanded[1].target == "2:06.0–2:08.0 /500 m")
        #expect(d.blocksExpanded[1].duration == "≈ 4:20")
        // 600 + 2 × (260 + 120) + 300 = 1660 s
        #expect(d.duration == "≈ 27 min")
        #expect(d.distanceWork == "2,000 m")
        #expect(store.editorDraft(for: id)?.name == "Tiros")
    }

    @Test("The editor draft follows the shape of the Session")
    func editorDrafts() throws {
        let intervals = try #require(store.editorDraft(for: try session(on: day(2026, 10, 31)).id))
        #expect(intervals.items.flatMap(\.expanded).filter { $0.kind == .work }.map(\.duration)
                == Array(repeating: .distance(meters: 1000), count: 4))
        let steady = try #require(store.editorDraft(for: try session(on: day(2026, 10, 29)).id))
        #expect(steady.items.flatMap(\.expanded)[1].duration == .time(seconds: 1800))
        let done = try #require(store.editorDraft(for: try session(on: day(2026, 10, 27)).id))
        #expect(done.done)
        let test = PlanActionsSession(date: day(2026, 11, 4), shape: .test)
        let withTest = PlanStore(plan: store.plan, sessions: [test], clock: { day(2026, 10, 31) })
        #expect(withTest.editorDraft(for: test.id)?.items.flatMap(\.expanded)[1].duration == .distance(meters: 2000))
    }

    @Test("Rescheduling blocks the days of other Sessions")
    func reschedule() throws {
        let id = try session(on: day(2026, 11, 3)).id
        #expect(store.rescheduleSession(for: id)?.name == "Steady Row 25 min")
        let busy = store.busyDays(excluding: id)
        #expect(!busy.contains(day(2026, 11, 3)))
        #expect(busy.contains(day(2026, 11, 5)))
    }

    // MARK: Today screen

    @Test("Today shows the Session of the day, the week and the missed Session")
    func today() throws {
        let c = store.todayContent
        #expect(c.dateText == "Saturday, October 31")
        #expect(c.adherence == "1 of 3 completed")
        #expect(c.week.map(\.number) == [25, 26, 27, 28, 29, 30, 31])
        #expect(c.week.map(\.marker) == [.none, .none, .done, .none, .pending, .none, .pending])
        #expect(c.suggestion?.title == "You missed Thursday’s Steady Row")
        // Saturday closes the week in the US: no free day is left. RegionTests covers a week with one.
        #expect(c.suggestion?.primary == "Reschedule")
        guard case .pending(let s) = c.state else { Issue.record("expected a pending Session"); return }
        #expect(s.title == "Intervals 4 × 1000 m")
        #expect(s.eyebrow == "Week 3 of 8 · Build")
        #expect(s.targets.map(\.name) == ["Pace", "Stroke rate"])
        #expect(s.targets.map(\.value) == ["2:06–2:08", "24–26 spm"])
        #expect(store.todaySessionID == (try session(on: day(2026, 10, 31)).id))
    }

    @Test("After the Workout, Today shows the Session as done")
    func todayDone() throws {
        store.completeSession(try session(on: day(2026, 10, 31)).id, partial: false)
        store.skip(try session(on: day(2026, 10, 29)).id)
        #expect(store.todayContent.adherence == "2 of 3 completed · 1 skipped")
        #expect(store.todayContent.suggestion == nil)
        guard case .done = store.todayContent.state else { Issue.record("expected a completed Session"); return }
    }

    @Test("On a day without a Session, Today points to the next one")
    func todayRest() throws {
        store.skip(try session(on: day(2026, 10, 31)).id)
        guard case .rest(let next) = store.todayContent.state else { Issue.record("expected rest"); return }
        #expect(next.title == "Steady Row 25 min")
        #expect(next.when == "Tuesday, November 3")
        let last = PlanStore(plan: store.plan, sessions: [], clock: { day(2026, 12, 6) })
        guard case .rest(let none) = last.todayContent.state else { Issue.record("expected rest"); return }
        #expect(none.title == "No Session scheduled")
    }

    @Test("Test day, and a missed Session with no free day left")
    func todayTest() {
        let test = PlanStore(plan: store.plan, sessions: [.init(date: day(2026, 10, 31), shape: .steady(minutes: 20)),
                                                          .init(date: day(2026, 10, 30), shape: .steady(minutes: 20)),
                                                          .init(date: day(2026, 10, 31), shape: .test)].suffix(2),
                             clock: { day(2026, 10, 31) })
        guard case .test(let s) = test.todayContent.state else { Issue.record("expected a test"); return }
        #expect(s.targets.map(\.name) == ["Effort"])
        // Today is Saturday: no free day is left in the week.
        #expect(test.todayContent.suggestion?.primary == "Reschedule")
    }

    @Test("Without a Plan, Today has no week")
    func todayWithoutPlan() {
        let c = PlanStore(clock: { day(2026, 10, 31) }).todayContent
        #expect(!c.showsWeek)
        guard case .noPlan = c.state else { Issue.record("expected no Plan"); return }
    }

    @Test("A heart rate Target shows up in Today")
    func todayHeartRateTarget() {
        let s = PlanStore(plan: store.plan, sessions: [.init(date: day(2026, 10, 31), shape: .steady(minutes: 30))],
                          clock: { day(2026, 10, 31) })
        guard case .pending(let t) = s.todayContent.state else { Issue.record("expected pending"); return }
        #expect(t.targets.map(\.name) == ["HR", "Stroke rate"])
        #expect(t.targets.first?.value == "Z2")
    }
}
