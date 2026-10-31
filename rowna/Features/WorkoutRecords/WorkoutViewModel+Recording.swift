import Foundation

extension WorkoutViewModel {
    /// Records the current readings. Called periodically while the Workout runs and once when it ends.
    func captureSample(force: Bool = false, checkpoint: Bool = true) {
        guard force || phase == .running else { return }
        samples.append(WorkoutRecordSample(t: elapsed, pace: pace, heartRate: effectiveHeartRate,
                                           zone: effectiveZone, strokeRate: strokeRate))
        if checkpoint { onCheckpoint(self) }
    }

    func checkpoint(now: Date = .now) -> WorkoutCheckpoint {
        WorkoutCheckpoint(
            sessionID: sessionID, sessionName: sessionName, startedAt: startedAt, updatedAt: now,
            elapsed: elapsed, distance: distance, currentIndex: currentIndex,
            blocks: blocks.map { .init(kind: Self.kindName($0.kind), seconds: $0.seconds) },
            targetFast: target?.fast, targetSlow: target?.slow, samples: samples)
    }

    /// Rebuilds a Workout from a checkpoint (resume after relaunch). Starts paused so nothing runs unattended.
    static func resumed(from c: WorkoutCheckpoint) -> WorkoutViewModel {
        let last = c.samples.last
        let vm = WorkoutViewModel(
            sessionName: c.sessionName,
            blocks: c.blocks.map { WorkoutBlock(kind: kind(named: $0.kind), seconds: $0.seconds) },
            currentIndex: c.currentIndex, repetition: nil, elapsed: c.elapsed, pace: last?.pace,
            target: c.targetFast.flatMap { f in c.targetSlow.map { WorkoutPaceTarget(fast: f, slow: $0) } },
            strokeRate: last?.strokeRate, strokeTarget: nil, heartRate: last?.heartRate, zone: last?.zone,
            remainingMeters: nil, blockSeconds: nil, distance: c.distance, phase: .manualPause)
        vm.samples = c.samples
        vm.startedAt = c.startedAt
        vm.sessionID = c.sessionID
        return vm
    }

    private static func kindName(_ k: WorkoutBlockKind) -> String {
        switch k { case .warmup: "warmup"; case .work: "work"; case .rest: "rest"; case .cooldown: "cooldown" }
    }
    private static func kind(named n: String) -> WorkoutBlockKind {
        switch n { case "warmup": .warmup; case "rest": .rest; case "cooldown": .cooldown; default: .work }
    }
}
