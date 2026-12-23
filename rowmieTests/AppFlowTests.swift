import Foundation
import SwiftUI
import Testing
@testable import rowmie

@Suite("Navigation")
struct AppRouterTests {
    private let router = AppRouter()

    @Test("Each tab has its own stack", arguments: [AppTab.today, .plan, .progress, .settings])
    func stacks(tab: AppTab) {
        router.tab = tab
        router.pop()
        router.push(.closedPlans); router.push(.planEditor); router.pop()
        let paths: [AppTab: [AppRoute]] = [.today: router.todayPath, .plan: router.planPath, .progress: router.progressPath, .settings: router.settingsPath]
        for (other, path) in paths { #expect(path == (other == tab ? [.closedPlans] : [])) }
    }

    @Test("Each sheet has its own identity")
    func sheets() {
        let all: [AppSheet] = [.workoutPrep(freeWorkout: true), .workoutPrep(freeWorkout: false), .reschedule, .sessionEditor, .referencePace,
                               .createPlanCatalog, .createPlanCustom, .workoutSummary, .changeDays]
        #expect(Set(all.map(\.id)).count == all.count)
        router.present(.reschedule)
        #expect(router.sheet?.id == "reschedule")
        router.dismissSheet()
        #expect(router.sheet == nil)
    }

    @Test("Prep → Workout → Summary")
    func workoutFlow() async throws {
        let session = UUID(), record = UUID()
        var checkpoints: [WorkoutCheckpoint] = [], finished: WorkoutViewModel?
        router.saveCheckpoint = { checkpoints.append($0) }
        router.finishWorkout = { finished = $0; return record }
        router.startWorkoutFlow(free: false)
        #expect(router.sheet?.id == "prep-false")
        router.beginWorkout(free: false, sessionID: session, sessionName: "Tiros")
        #expect(router.sheet == nil)
        try await eventually { router.showWorkout }
        #expect(router.workout.sessionID == session)
        #expect(router.workout.sessionName == "Tiros")
        router.workout.captureSample()
        #expect(checkpoints.map(\.sessionID) == [session])
        router.workout.end()
        #expect(finished?.samples.count == 2)
        try await eventually { router.sheet?.id == "workoutSummary" }
        #expect(router.summaryRecordID == record)
        #expect(!router.showWorkout)
    }

    @Test("A Free Workout starts from zero")
    func freeWorkout() {
        router.beginWorkout(free: true)
        #expect(router.workout.isFree)
        #expect(router.workout.distance == 0)
        #expect(router.workout.elapsed == 0)
        #expect(router.workout.current == nil)
    }

    @Test("Resuming from a checkpoint and opening a saved Summary")
    func resume() async throws {
        router.resumeWorkout(from: WorkoutViewModel.free.checkpoint())
        try await eventually { router.showWorkout }
        #expect(router.workout.distance == 3180)
        #expect(router.workout.checkpoint().interruptedInfo.sessionName == nil)
        let id = UUID()
        router.presentSummary(recordID: id)
        try await eventually { router.sheet?.id == "workoutSummary" }
        #expect(router.summaryRecordID == id)
        router.resumeInterruptedWorkout(.mockFree)
        #expect(router.workout.isFree)
    }
}

@Suite("Heart Rate Zones")
struct HeartRateZoneTests {
    private func profile(rest: Int? = 60, max: Int? = 190, age: Int? = nil, mode: ProfileHRZonesMaxMode = .heartRate) -> ProfileHRZonesProfile {
        .init(restingHR: rest, restingSource: .manual, maxHR: max, maxSource: .manual, age: age, weightKg: nil, weightSource: .missing, maxMode: mode)
    }

    @Test("Zones by heart rate reserve: 60 to 190 bpm")
    func karvonen() {
        #expect(profile().zones.map(\.range) == ["125–138 bpm", "139–151 bpm", "152–164 bpm", "165–177 bpm", "178–190 bpm"])
        #expect(profile().zones.map(\.label) == ["Recovery", "Aerobic", "Tempo", "Threshold", "Maximum"])
        let onboarding = OnboardingHRZone.zones(resting: 60, maxHR: 190)
        #expect(onboarding.map(\.lower) == [125, 139, 152, 165, 178])
        #expect(onboarding.map(\.upper) == [138, 151, 164, 177, 190])
        #expect(onboarding.map(\.label) == ["Z1", "Z2", "Z3", "Z4", "Z5"])
    }

    @Test("Maximum heart rate estimated from age")
    func byAge() {
        #expect(profile(max: nil, age: 30, mode: .age).effectiveMaxHR == 190)
        #expect(profile(max: nil, age: 30, mode: .age).zones.count == 5)
        #expect(ProfileHRZonesMaxMode.allCases.map(\.title) == ["Max HR", "Age"])
    }

    @Test("Values that do not allow computing the zones", arguments: [(nil, 190), (60, nil), (29, 190), (121, 190), (60, 119), (60, 231), (110, 130)] as [(Int?, Int?)])
    func invalid(rest: Int?, max: Int?) {
        #expect(profile(rest: rest, max: max).validationMessage != nil)
        #expect(profile(rest: rest, max: max).zones.isEmpty)
    }
}

@Suite("Onboarding")
struct OnboardingTests {
    private let vm = OnboardingViewModel()

    @Test("Steps move forward and back within the limits")
    func steps() {
        vm.back()
        #expect(vm.step == .welcome)
        for _ in 0..<10 { vm.next() }
        #expect(vm.step == .firstPlan)
        #expect(vm.progress == 1)
        vm.back()
        #expect(vm.step == .referencePace)
        #expect(OnboardingStep.allCases.filter(\.isSkippable) == [.rower, .calendar])
    }

    @Test("Health permission fills in the heart rate; when denied it stays manual")
    func health() {
        vm.requestHealth()
        #expect(vm.health == .granted && vm.hrFromHealth)
        #expect(vm.step == .health)
        vm.denyHealth()
        #expect(vm.health == .denied && !vm.hrFromHealth)
    }

    @Test("Maximum heart rate from age requires a plausible age")
    func heartRate() {
        vm.useAge = true; vm.ageText = "40"
        #expect(vm.effectiveMaxHR == 180)
        #expect(vm.zones.last?.upper == 180)
        vm.ageText = "5"
        #expect(vm.effectiveMaxHR == 190)
        #expect(vm.hrIsValid)
        vm.restingHR = 175
        #expect(!vm.hrIsValid)
    }

    @Test("Searching for the Rower requires Bluetooth on")
    func rower() async throws {
        vm.bluetoothEnabled = false
        vm.searchRower()
        #expect(!vm.isSearchingRower)
        vm.bluetoothEnabled = true
        vm.searchRower()
        #expect(vm.isSearchingRower)
        try await eventually { vm.rowerFound }
        #expect(!vm.isSearchingRower)
    }
}

@Suite("Devices and interrupted Workout")
struct DeviceTests {
    @Test("The Rower connects after searching and can be forgotten")
    func rower() async throws {
        let vm = RowerViewModel(phase: .disconnected)
        #expect(vm.hasDevice)
        #expect(vm.missingFieldCount == 3)
        vm.reconnect()
        #expect(vm.phase == .searching && !vm.hasDevice)
        try await eventually { vm.phase == .connected }
        vm.forget()
        #expect(vm.phase == .unpaired)
    }

    @Test("Starting requires the Rower; the Watch is optional")
    func prep() async throws {
        let vm = WorkoutPrepViewModel(session: nil, rower: .disconnected, watch: .disconnected)
        #expect(!vm.canStart)
        #expect(vm.watchIsOptionalNote != nil)
        vm.reconnectRower(); vm.reconnectWatch()
        try await eventually { vm.canStart && vm.watchIsOptionalNote == nil }
    }

    @Test("Watch connection test", arguments: [
        (WatchPairingStatus.mockReady, "Ready to train", WatchPairingTestResult.success(bpm: 64)),
        (.mockUnreachable, "Watch out of range", .failure(.notReachable)),
        (.mockNoPermission, "Ready to train", .failure(.noPermission)),
    ])
    func watch(status: WatchPairingStatus, headline: String, result: WatchPairingTestResult) async {
        let vm = WatchPairingViewModel(status: status)
        #expect(vm.headline == headline)
        #expect(vm.canTest)
        await vm.testConnection()
        #expect(vm.status.testResult == result)
    }

    @Test("Cannot test without a Watch or without the app")
    func watchUnavailable() {
        #expect(WatchPairingViewModel(status: .mockNotPaired).headline == "Apple Watch not paired")
        #expect(WatchPairingViewModel(status: .mockNoApp).headline == "Rowmie app not installed")
        #expect(!WatchPairingViewModel(status: .mockNoApp).canTest)
    }

    @Test("Ending an interrupted Workout saves to Health only once, with a retry after an error")
    func interrupted() async {
        var attempts = 0, ended = 0
        let vm = InterruptedWorkoutViewModel(info: .mock) { attempts += 1; return attempts > 1 }
        vm.onEnded = { ended += 1 }
        await vm.confirmEnd()
        #expect(attempts == 0)
        vm.requestEnd(); vm.cancelEnd()
        #expect(vm.phase == .awaiting)
        vm.requestEnd()
        await vm.confirmEnd()
        #expect(vm.phase == .healthError && ended == 0)
        await vm.confirmEnd(); await vm.confirmEnd()
        #expect(vm.phase == .ended && attempts == 2 && ended == 1)
        vm.resume(); vm.requestEnd()
        #expect(vm.phase == .ended)
    }

    @Test("Resuming an interrupted Workout")
    func resumeInterrupted() {
        var resumed = false
        let vm = InterruptedWorkoutViewModel(info: .mockFree)
        vm.onResume = { resumed = true }
        vm.resume()
        #expect(resumed && vm.phase == .resuming)
        #expect(vm.info.body == "Your Free Workout on Saturday was interrupted at 18:42. Resume or end it.")
        #expect(InterruptedWorkoutInfo.mock.body.hasPrefix("Your Workout on Saturday"))
    }
}

@Suite("Texts and formats")
struct FormatTests {
    @Test("In the UK, the week starts on Monday")
    func calendar() {
        withRegion("en_GB") {
            #expect(PlanActionsCalendar.weekStart(of: day(2026, 11, 1)) == day(2026, 10, 26))
            #expect(PlanActionsCalendar.position(ofWeekday: 1) == 6)
            #expect(PlanActionsCalendar.position(ofWeekday: 2) == 0)
            #expect(PlanFactory.weekday(ofPosition: 6) == 1)
            #expect(RescheduleSessionFormat.weekStart(of: day(2026, 11, 1)) == day(2026, 10, 26))
            #expect(RescheduleSessionFormat.weekRange(day(2026, 11, 2)).hasPrefix("2 Nov"))
            #expect(CalendarScheduleTime(date: CalendarScheduleTime(hour: 6, minute: 30).date).minutes == 390)
            #expect(CalendarScheduleWeekday.monday.name == "Monday")
            #expect(CalendarScheduleWeekday.sunday.name == "Sunday")
            #expect(CalendarScheduleWeekday.ordered.first == .monday)
        }
        #expect(CalendarScheduleWeekday.ordered.first == .sunday)
    }

    @Test("A Plan phase out of range uses the nearest one")
    func phases() throws {
        var plan = try #require(PlanStore.preview().plan)
        #expect(plan.phase(ofWeek: 0) == .base)
        #expect(plan.phase(ofWeek: 99) == .taper)
        plan.phases = []
        #expect(plan.phase(ofWeek: 3) == .base)
        #expect(PlanPhase.allCases.map(\.name) == ["Base", "Build", "Recovery", "Peak", "Taper"])
    }

    @Test("Session Detail: VoiceOver description and action rules")
    func sessionDetail() {
        #expect(SessionDetailDate.intervals.descriptionProfile == "warm-up, 4 times work · 1000 m and rest · 3:00, cool-down")
        #expect(SessionDetailDate.test.canRemove)
        #expect(!SessionDetailDate.testNoReference.canRemove)
        #expect(!SessionDetailDate.intervals.canRemove)
        #expect(SessionDetailDate.intervals.canStart && !SessionDetailDate.done.canStart)
        #expect(SessionDetailDate.partial.hasWorkout && !SessionDetailDate.skipped.hasWorkout)
        #expect([SessionDetailStatus.pending, .done, .partial, .skipped].map(\.name) == ["Pending", "Completed", "Partial", "Skipped"])
    }

    @Test("Backup and closed Plans")
    func backup() {
        #expect(BackupFormat.lastBackup(nil) == "No backup yet")
        #expect(BackupFormat.lastBackup(day(2026, 10, 12).addingTimeInterval(7 * 3600)).hasSuffix("7:00\u{202F}AM"))
        #expect(BackupOperation.exporting.label != BackupOperation.importing.label)
        let failures: [BackupFailure] = [.inaccessibleFolder, .invalidFile, .noSpace]
        #expect(Set(failures.map(\.title)).count == 3 && Set(failures.map(\.message)).count == 3)
        #expect(ClosedPlansFormat.period(day(2026, 6, 1), day(2026, 7, 26)).contains("2026"))
        #expect(ClosedPlansReason.completed.label == "Finished" && ClosedPlansReason.closed.label == "Ended")
        #expect([ClosedPlansSessionStatus.completed, .partial, .skipped].map(\.label) == ["Completed", "Partial", "Skipped"])
        #expect(ClosedPlansWeek(id: 2, sessions: []).title == "Week 2")
        #expect(VoiceCuesSummaryInterval.min10.label == "Every 10 min")
    }
}
