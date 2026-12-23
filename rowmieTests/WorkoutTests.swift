import Foundation
import Testing
@testable import rowmie

@Suite("Workout record")
struct WorkoutRecordTests {
    private func sample(_ t: Double, pace: Double? = nil, hr: Int? = nil, zone: Int? = nil, spm: Int? = nil) -> WorkoutRecordSample {
        WorkoutRecordSample(t: t, pace: pace, heartRate: hr, zone: zone, strokeRate: spm)
    }

    private func workout(index: Int, elapsed: Double, samples: [WorkoutRecordSample]) -> WorkoutViewModel {
        let blocks = [(WorkoutBlockKind.warmup, 10), (.work, 10), (.rest, 10), (.work, 10), (.cooldown, 10)]
            .map { WorkoutBlock(kind: $0.0, seconds: $0.1) }
        let vm = WorkoutViewModel(sessionName: "Tiros", blocks: blocks, currentIndex: index, elapsed: elapsed,
                                  target: .init(fast: 120, slow: 130))
        vm.samples = samples
        return vm
    }

    @Test("Free Workout: average pace comes from the Rower's distance")
    func freeWorkout() {
        let vm = WorkoutViewModel(sessionName: nil, blocks: [], elapsed: 1250, pace: nil, target: nil, distance: 5000)
        let r = WorkoutRecord.make(from: vm, sessionID: nil, sessionName: "ignorado", now: day(2026, 10, 31))
        #expect(r.status == .free)
        #expect(r.isFree)
        #expect(r.averagePace == 125)
        #expect(r.distanceMeters == 5000)
        #expect(r.date == day(2026, 10, 31))
        #expect(r.zoneSeconds.isEmpty)
        #expect(r.averageHeartRate == nil)
    }

    @Test("Without the Rower's distance, it is integrated from the pace")
    func integratedDistance() {
        // 30 s at 2:05/500 m = 120 m.
        let r = WorkoutRecord.make(from: workout(index: 0, elapsed: 30, samples: [0, 10, 20].map { sample($0, pace: 125) }),
                                   sessionID: nil, sessionName: nil)
        #expect(r.distanceMeters == 120)
        #expect(r.averagePace == 125)
    }

    @Test("A gap in the readings counts for at most 30 s")
    func gapIsCapped() {
        let r = WorkoutRecord.make(from: workout(index: 0, elapsed: 300, samples: [sample(0, pace: 125, zone: 2)]),
                                   sessionID: nil, sessionName: nil)
        #expect(r.distanceMeters == 120)
        #expect(r.zoneSeconds == [0, 30, 0, 0, 0])
    }

    @Test("Completed Workout: result of each work Block, heart rate, zones and stroke rate")
    func completed() {
        let id = UUID()
        let r = WorkoutRecord.make(from: workout(index: 4, elapsed: 50, samples: [
            sample(0, pace: 150, hr: 120, zone: 1, spm: 20), sample(10, pace: 125, hr: 150, zone: 3, spm: 24),
            sample(20, hr: 140, zone: 2), sample(30, pace: 140, hr: 161, zone: 4, spm: 25), sample(40, pace: 160, hr: 130, zone: 1),
        ]), sessionID: id, sessionName: "Intervalos")
        #expect(r.status == .completed)
        #expect(r.sessionID == id)
        #expect(r.name == "Intervalos")
        #expect(r.blocks.map(\.name) == ["Warm-up", "Interval 1", "Rest", "Interval 2", "Cool-down"])
        #expect(r.blocks.map(\.result) == [nil, .onTarget, nil, .slow, nil])
        #expect(r.blocks[3].averagePace == 140)
        #expect(r.blocks[2].averagePace == nil)
        #expect(r.averageHeartRate == 140)
        #expect(r.maxHeartRate == 161)
        #expect(r.averageStrokeRate == 23)
        #expect(r.zoneSeconds == [20, 10, 10, 10, 0])
        #expect(r.workBlocksTotal == 2)
    }

    @Test("Ending before the last work Block makes the Workout partial")
    func partial() {
        let r = WorkoutRecord.make(from: workout(index: 2, elapsed: 20, samples: [sample(10, pace: 110)]), sessionID: nil, sessionName: nil)
        #expect(r.status == .partial)
        #expect(r.name == "Tiros")
        #expect(r.blocks.map(\.name) == ["Warm-up", "Interval 1"])
        #expect(r.blocks[1].result == .fast)
    }

    @Test("Long series are reduced to averages; short ones are unchanged")
    func downsample() {
        let points = (0..<6).map { WorkoutRecordPoint(t: Double($0), v: Double($0 * 10)) }
        #expect(WorkoutRecordSeries.downsample(points, to: 3) == [.init(t: 0.5, v: 5), .init(t: 2.5, v: 25), .init(t: 4.5, v: 45)])
        #expect(WorkoutRecordSeries.downsample(points) == points)
    }

    // MARK: Checkpoint

    @Test("Resuming from a checkpoint keeps the Workout and starts paused")
    func resume() {
        let vm = workout(index: 3, elapsed: 35, samples: [])
        vm.sessionID = UUID(); vm.startedAt = day(2026, 10, 31)
        vm.pace = 127; vm.heartRate = 150; vm.zone = 3; vm.strokeRate = 24
        var checkpoints = 0
        vm.onCheckpoint = { _ in checkpoints += 1 }
        vm.captureSample()
        #expect(checkpoints == 1)
        let resumed = WorkoutViewModel.resumed(from: vm.checkpoint())
        #expect(resumed.phase == .manualPause)
        #expect(resumed.sessionID == vm.sessionID)
        #expect(resumed.startedAt == day(2026, 10, 31))
        #expect(resumed.elapsed == 35)
        #expect(resumed.pace == 127)
        #expect(resumed.blocks.map(\.kind) == [.warmup, .work, .rest, .work, .cooldown])
        #expect(resumed.current?.kind == .work)
        #expect(resumed.next?.kind == .cooldown)
        #expect(resumed.target?.slow == 130)
        #expect(resumed.samples == vm.samples)
        #expect(!vm.checkpoint().isFree)
    }

    @Test("While paused no reading is recorded, except when ending")
    func pausedSamples() {
        let vm = workout(index: 0, elapsed: 5, samples: [])
        vm.togglePause()
        #expect(vm.isPaused)
        vm.captureSample()
        #expect(vm.samples.isEmpty)
        vm.captureSample(force: true, checkpoint: false)
        #expect(vm.samples.count == 1)
        vm.togglePause()
        #expect(!vm.isPaused)
    }

    @Test("Without the Watch, heart rate is not recorded")
    func watchLost() {
        let vm = workout(index: 0, elapsed: 5, samples: [])
        vm.watch = .lost
        vm.captureSample()
        #expect(vm.samples.first?.heartRate == nil)
        #expect(vm.samples.first?.zone == nil)
    }

    @Test("Reconnecting the Rower goes through Auto-pause and resumes")
    func reconnect() async throws {
        let vm = WorkoutViewModel.rowerLost
        vm.reconnectRower()
        #expect(vm.phase == .autoPause)
        try await eventually { vm.phase == .running }
    }

    // MARK: Screens

    @Test("Summary and Detail show the Workout data")
    func screens() {
        var r = makeRecord(date: day(2026, 10, 31).addingTimeInterval(18 * 3600 + 300), name: "Tiros", meters: 7640, seconds: 2652, status: .partial)
        r.averageHeartRate = 148; r.averageStrokeRate = 23.6
        r.targetFast = 126; r.targetSlow = 128; r.workBlocksTotal = 4
        r.zoneSeconds = [30, 90, 0, 0, 0]
        r.recordsBroken = ["2000 m"]
        r.paceSeries = [.init(t: 1, v: 127)]; r.strokeRateSeries = [.init(t: 1, v: 24)]; r.heartRateSeries = [.init(t: 1, v: 148)]
        let results: [WorkoutRecordResult?] = [.onTarget, .slow, .fast, nil]
        r.blocks = [.init(name: "Aquecimento", kind: "warmup", start: 0, end: 60, seconds: 60)]
            + results.enumerated().map { .init(name: "Tiro \($0 + 1)", kind: "work", start: 60, end: 120, seconds: 254, averagePace: 127, result: $1) }
            + [.init(name: "Descanso", kind: "rest", start: 120, end: 180, seconds: 60), .init(name: "Fim", kind: "cooldown", start: 180, end: 240, seconds: 60)]

        let s = r.summaryData()
        #expect(s.statusLabel == "Partial")
        #expect(s.session == "Tiros · 6:05\u{202F}PM")
        #expect(s.metrics.map(\.value) == ["44:12", "7,640", "2:53.6", "148", "24"])
        #expect(s.blocks.map(\.result) == [.onTarget, .slow, .fast])
        #expect(s.onTargetSummary == "1 of 3 intervals on target")
        #expect(s.partialInfo == "4 of 4 work Blocks completed")
        #expect(s.personalBest == "New record: 2000 m")
        #expect(s.zones.map(\.fraction) == [0.25, 0.75, 0, 0, 0])

        let d = r.detailData()
        #expect(d.date.hasPrefix("Saturday, October 31"))
        #expect(d.blocks.map(\.target).first == "2:06–2:08")
        #expect(d.blocks.map(\.result) == [.onTarget, .slow, .fast, nil])
        #expect(d.bands.map(\.kind) == [.warmup, .work, .work, .work, .work, .rest, .cooldown])
        #expect(d.heartRate?.map(\.value) == [148])
        #expect(d.showsTargets)
    }

    @Test("A Free Workout without heart rate shows dashes and hides Targets")
    func freeScreens() {
        let r = makeRecord(name: nil, status: .free)
        #expect(r.summaryData().statusLabel == "Free Workout")
        #expect(r.summaryData().metrics.map(\.value) == ["20:50", "5,000", "2:05.0", "—", "—"])
        #expect(!r.summaryData().showsTargets)
        #expect(r.summaryData().zones.isEmpty)
        #expect(r.detailData().session == "Free Workout")
        #expect(r.detailData().heartRate == nil)
        #expect(makeRecord().summaryData().statusLabel == "Completed")
        #expect(WorkoutSummaryData.empty.metrics.isEmpty)
    }
}

@Suite("Personal Bests and progress")
struct WorkoutStoreProjectionTests {
    @Test("A Personal Best value is proportional to the average pace")
    func values() {
        let r = makeRecord(meters: 4000, seconds: 1000)
        #expect(WorkoutStore.value(of: r, for: .m500) == 125)
        #expect(WorkoutStore.value(of: r, for: .m2000) == 500)
        #expect(WorkoutStore.value(of: r, for: .m5000) == nil)
        #expect(WorkoutStore.value(of: r, for: .min30) == nil)
        #expect(WorkoutStore.value(of: makeRecord(meters: 8000, seconds: 2000), for: .min30) == 7200)
        #expect(WorkoutStore.value(of: makeRecord(meters: 1, seconds: 0), for: .m500) == nil)
    }

    @Test("Only beating the previous mark is a Personal Best")
    func recordsBroken() {
        let store = WorkoutStore()
        let first = store.add(makeRecord(date: day(2026, 10, 1), meters: 2000, seconds: 500))
        let slower = store.add(makeRecord(date: day(2026, 10, 8), name: nil, meters: 2000, seconds: 520))
        let faster = store.add(makeRecord(date: day(2026, 10, 15), meters: 2000, seconds: 480))
        #expect(first.recordsBroken == ["500 m", "2000 m"])
        #expect(slower.recordsBroken.isEmpty)
        #expect(faster.recordsBroken == ["500 m", "2000 m"])
        guard case .withHistory(let current, let previous) = store.personalBestState(for: .m2000) else { Issue.record("expected a history"); return }
        #expect(current.value == "8:00.0")
        #expect(previous.map(\.value) == ["8:20.0"])
        guard case .notRecorded = store.personalBestState(for: .min30) else { Issue.record("expected no mark"); return }
    }

    @Test("In the 30 min record, the longest distance wins")
    func thirtyMinutes() {
        let store = WorkoutStore(records: [makeRecord(date: day(2026, 10, 1), name: nil, meters: 7000, seconds: 1800)])
        guard case .noPrevious(let mark) = store.personalBestState(for: .min30) else { Issue.record("expected one mark"); return }
        #expect(mark.value == "7,000 m")
        #expect(mark.sourceWorkout == "Free Workout")
        #expect(store.add(makeRecord(date: day(2026, 10, 2), meters: 7100, seconds: 1800)).recordsBroken.contains("30 min"))
        #expect(!store.add(makeRecord(date: day(2026, 10, 3), meters: 7050, seconds: 1800)).recordsBroken.contains("30 min"))
    }

    @Test("Weekly progress: weighted pace, volume and Adherence")
    func progress() {
        // Thursday, 29 Oct 2026. The week starts on Monday, the 26th.
        let store = WorkoutStore(records: [
            makeRecord(date: day(2026, 10, 27), meters: 1000, seconds: 200), makeRecord(date: day(2026, 10, 28), meters: 3000, seconds: 800),
            makeRecord(date: day(2026, 10, 20), meters: 5000, seconds: 1300), makeRecord(date: day(2026, 1, 5), meters: 9000, seconds: 3000),
        ])
        let plan: [PlanActionsSession] = [
            .init(date: day(2026, 10, 27), shape: .steady(minutes: 20), status: .done), .init(date: day(2026, 10, 28), shape: .steady(minutes: 20)),
            .init(date: day(2026, 10, 28), shape: .rest), .init(date: day(2026, 10, 31), shape: .steady(minutes: 20)),
        ]
        guard case .loaded(let d) = store.progressState(plan: plan, now: day(2026, 10, 29)) else { Issue.record("expected data"); return }
        // This week: 1000 s over 4000 m = 125 s/500 m.
        #expect(d.pace.map(\.seconds) == [130, 125])
        #expect(d.pace.map(\.weeksAgo) == [1, 0])
        #expect(d.paceChange == -5)
        #expect(d.volume.map(\.km) == [0, 0, 0, 0, 0, 0, 5, 4])
        #expect(d.volume.last?.label == "10/25")
        #expect(d.volume.last?.isInProgress == true)
        #expect(d.lastWeekTotalKm == 5)
        #expect(d.adherence.map(\.completed) == [1])
        #expect(d.adherence.map(\.fraction) == [0.5])
        #expect(d.personalBests.first { $0.kind == .m500 }?.isNew == true)
        #expect(d.personalBests.first { $0.kind == .m500 }?.date == "Oct 27")
        #expect(d.personalBests.first { $0.kind == .min30 }?.isNew == false)
        guard case .empty = WorkoutStore().progressState(plan: []) else { Issue.record("expected empty"); return }
    }

    @Test("History lists Workouts with rounded pace, grouped by month")
    func history() {
        let store = WorkoutStore(records: [makeRecord(date: day(2026, 9, 3), name: nil, status: .partial), makeRecord(date: day(2026, 10, 1)),
                                           makeRecord(date: day(2026, 10, 9))])
        let items = store.historyItems
        #expect(items.map(\.paceSeconds) == [125, 125, 125])
        #expect(items.map(\.status) == [.completed, .completed, .partial])
        let months = WorkoutHistoryFormat.months(from: items)
        #expect(months.map(\.id) == ["2026-10", "2026-9"])
        #expect(months.map(\.items.count) == [2, 1])
        #expect(months[1].items[0].isFree)
        #expect(WorkoutHistoryFormat.distance(7240) == "7.2 km")
        #expect(WorkoutHistoryFormat.distance(800) == "800 m")
        #expect(WorkoutHistoryFormat.duration(3725) == "1:02:05")
        #expect(WorkoutHistoryFormat.duration(65) == "1:05")
        #expect(ProgressTabViewModel.formatKm(31) == "31.0")
    }
}
