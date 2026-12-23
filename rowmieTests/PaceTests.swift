import Foundation
import Testing
@testable import rowmie

@Suite("Pace calculations")
struct PaceTests {
    @Test("Pace with tenths", arguments: [(127.3, "2:07,3"), (124.0, "2:04,0"), (119.96, "2:00,0"), (59.94, "0:59,9")])
    func paceWithTenths(seconds: Double, text: String) {
        #expect(ReferencePaceFormat.pace(seconds) == text)
        #expect(WorkoutFormat.pace(seconds) == text)
        #expect(SessionEditorFormat.pace(seconds) == text)
        #expect(ProgressTabViewModel.formatPace(seconds) == text)
    }

    @Test("A missing or zero reading becomes a dash")
    func missingPace() {
        #expect(WorkoutFormat.pace(nil) == "—")
        #expect(WorkoutFormat.pace(0) == "—")
        #expect(WorkoutFormat.clock(nil) == "—")
        #expect(WorkoutFormat.clock(-1) == "—")
    }

    @Test("Clock and short pace")
    func clock() {
        #expect(WorkoutFormat.clock(65.9) == "1:05")
        #expect(WorkoutFormat.clock(3725) == "1:02:05")
        #expect(WorkoutFormat.paceShort(126) == "2:06")
        #expect(SessionEditorFormat.time(3725) == "1:02:05")
        #expect(SessionEditorFormat.time(65) == "1:05")
        #expect(CreatePlanCatalogFormat.pace(127) == "2:07 /500 m")
        #expect(WorkoutHistoryFormat.pace(121) == "2:01 /500 m")
    }

    @Test("Pace without tenths rounds to the nearest second", arguments: [
        (127.9, "2:08"), (127.5, "2:08"), (127.4, "2:07"), (119.6, "2:00"),
    ])
    func paceWithoutTenths(seconds: Double, text: String) {
        #expect(WorkoutFormat.paceShort(seconds) == text)
    }

    @Test("Typed 2000 m time", arguments: [("8:29", 509.0), ("8:29,2", 509.2), (" 8:29.2 ", 509.2), ("10:05", 605)])
    func parseValid(text: String, seconds: Double) throws {
        let parsed = try #require(ReferencePaceFormat.parse(text))
        #expect(abs(parsed - seconds) < 0.0001)
    }

    @Test("An invalid time is rejected", arguments: ["", "829", "8:60", "8:5", "a:30", "8:-1", "1:08:29"])
    func parseInvalid(text: String) { #expect(ReferencePaceFormat.parse(text) == nil) }

    @Test("Reference Pace is a quarter of the 2000 m time")
    func referenceFrom2000() {
        #expect(ReferencePaceCurrent(time2000: 496, date: .now, source: .manual).pace == 124)
    }

    @Test("Targets are relative to the Reference Pace")
    func targets() {
        #expect(SessionEditorFormat.target(.pace(from: 2, to: 4), reference: 124) == "2:06,0–2:08,0 /500 m")
        #expect(SessionEditorFormat.target(.strokeRate(from: 24, to: 26), reference: 124) == "24–26 spm")
        #expect(SessionEditorFormat.target(.heartRateZone(2), reference: 124) == "Zona 2")
        #expect(SessionEditorFormat.targetRelative(.pace(from: -1.5, to: 4)) == "ref −1.5 a +4 s")
        #expect(SessionEditorFormat.targetRelative(.heartRateZone(2)) == nil)
        #expect(ReferencePaceExampleSession(name: "", offset: -2.5).target(for: 124) == 121.5)
        #expect(ReferencePaceFormat.change(-2.5) == "−2,5 s")
        #expect(ReferencePaceFormat.change(1) == "+1,0 s")
    }

    @Test("Live pace against the Target, limits included", arguments: [
        (125.9, WorkoutViewModel.PaceState.fast), (126, .onTarget), (128, .onTarget), (128.1, .slow),
    ])
    func paceState(pace: Double, expected: WorkoutViewModel.PaceState) {
        #expect(WorkoutViewModel(pace: pace, target: .init(fast: 126, slow: 128)).paceState == expected)
    }

    @Test("No comparison without a reading or a Target")
    func noPaceState() {
        #expect(WorkoutViewModel(pace: nil).paceState == nil)
        #expect(WorkoutViewModel(target: nil).paceState == nil)
    }
}

@Suite("Reference Pace")
struct ReferencePaceViewModelTests {
    private func make(current: ReferencePaceCurrent? = nil, saves: Bool = true) -> ReferencePaceViewModel {
        ReferencePaceViewModel(current: current, history: [], save: { _ in saves })
    }

    @Test("Entering and confirming a time updates the pace and the history")
    func manualFlow() async {
        let vm = make()
        #expect(vm.phase == .empty)
        vm.openManual()
        vm.manualText = "8:16"
        vm.validateManual()
        #expect(vm.phase == .confirming)
        #expect(vm.newPace == 124)
        await vm.confirm()
        #expect(vm.phase == .showing)
        #expect(vm.current?.pace == 124)
        #expect(vm.history.map(\.paceSeconds) == [124])
    }

    @Test("Times outside 6:00 to 15:00 are rejected", arguments: ["5:59", "15:01", "abc"])
    func outOfRange(text: String) {
        let vm = make()
        vm.openManual(); vm.manualText = text; vm.validateManual()
        #expect(vm.phase == .entering)
        #expect(vm.fieldError != nil)
        #expect(vm.newTime == nil)
        vm.cancel()
        #expect(vm.phase == .empty)
        #expect(vm.fieldError == nil)
    }

    @Test("A failed save keeps the previous value")
    func saveFailure() async {
        let vm = make(current: .init(time2000: 500, date: .now, source: .testSession), saves: false)
        vm.openManual(); vm.manualText = "8:00"; vm.validateManual()
        await vm.confirm()
        #expect(vm.phase == .error)
        #expect(vm.current?.time2000 == 500)
        vm.backFromNotice()
        #expect(vm.phase == .entering)
        vm.cancel()
        #expect(vm.phase == .showing)
    }

    @Test("Confirming without a new value does nothing")
    func confirmWithoutValue() async {
        let vm = make()
        await vm.confirm()
        #expect(vm.phase == .empty)
    }

    @Test("Scheduling a test notifies the screen")
    func scheduleTest() {
        let vm = make()
        var scheduled = false
        vm.onScheduleTest = { scheduled = true }
        vm.scheduleTest()
        #expect(scheduled)
        #expect(vm.phase == .testScheduled)
    }

    @Test("Period change compares the first and last points")
    func periodChange() {
        let points = [130.0, 128, 127].map { ReferencePacePoint(date: .now, paceSeconds: $0) }
        #expect(ReferencePaceViewModel(current: nil, history: points).periodChange == -3)
        #expect(ReferencePaceViewModel(current: nil, history: [points[0]]).periodChange == nil)
        #expect(ReferencePaceSource.testSession.label == "Sessão de teste")
        #expect(ReferencePaceSource.manual.label == "Informado manualmente")
    }
}
