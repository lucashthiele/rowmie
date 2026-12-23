import Foundation

// MARK: - Record → screen models (Summary, Detail)

extension WorkoutRecord {
    private var statusLabel: String {
        switch status { case .completed: String(localized: "Completed"); case .partial: String(localized: "Partial"); case .free: String(localized: "Free Workout") }
    }

    private var metricsList: [(label: String, value: String, unit: String?)] {
        [(String(localized: "Time"), WorkoutFormat.clock(durationSeconds), nil),
         (String(localized: "Distance"), WorkoutRecordsFormat.integer(distanceMeters), "m"),
         (String(localized: "Avg pace"), WorkoutFormat.pace(averagePace), nil),
         (String(localized: "Avg HR"), averageHeartRate.map(String.init) ?? "—", averageHeartRate == nil ? nil : "bpm"),
         (String(localized: "Stroke rate"), averageStrokeRate.map { String(Int($0.rounded())) } ?? "—", averageStrokeRate == nil ? nil : "spm")]
    }

    private var workBlocks: [WorkoutRecordBlockResult] { blocks.filter { $0.kind == "work" } }

    /// Named here, not from the stored name, so it follows the app's language.
    private func intervalName(_ index: Int) -> String { String(localized: "Interval \(index + 1)") }

    private var zoneFractions: [(id: Int, time: String, fraction: Double)] {
        let total = zoneSeconds.reduce(0, +)
        guard total > 0 else { return [] }
        return zoneSeconds.enumerated().map { ($0.offset + 1, WorkoutFormat.clock($0.element), $0.element / total) }
    }

    private func result(_ r: WorkoutRecordResult) -> WorkoutSummaryResult {
        switch r { case .onTarget: .onTarget; case .slow: .slow; case .fast: .fast }
    }

    private var onTargetText: String {
        let rated = workBlocks.filter { $0.result != nil }
        return String(localized: "\(rated.filter { $0.result == .onTarget }.count) of \(rated.count) intervals on target")
    }

    func summaryData() -> WorkoutSummaryData {
        var d = WorkoutSummaryData()
        d.statusLabel = statusLabel
        d.session = "\(name ?? String(localized: "Free Workout")) · \(WorkoutRecordsFormat.time(date))"
        d.metrics = metricsList.map { .init(label: $0.label, value: $0.value, unit: $0.unit) }
        d.targetLower = targetFast ?? 0
        d.targetUpper = targetSlow ?? 0
        d.series = paceSeries.map { WorkoutSummaryPoint(second: $0.t, pace: $0.v) }
        d.showsTargets = targetFast != nil && targetSlow != nil && !isFree
        d.blocks = workBlocks.enumerated().compactMap { i, b in
            guard let r = b.result else { return nil }
            return WorkoutSummaryBlock(name: intervalName(i), time: WorkoutFormat.clock(b.seconds), result: result(r),
                                       detail: WorkoutFormat.pace(b.averagePace))
        }
        d.zones = zoneFractions.map { WorkoutSummaryZone(id: $0.id, time: $0.time, fraction: $0.fraction) }
        d.personalBest = recordsBroken.first.map { String(localized: "New record: \($0)") }
        d.onTargetSummary = onTargetText
        d.partialInfo = status == .partial ? String(localized: "\(workBlocks.count) of \(workBlocksTotal) work Blocks completed") : nil
        d.testTime = nil
        d.healthFailure = false
        return d
    }

    func detailData() -> WorkoutDetailData {
        var d = WorkoutDetailData()
        d.date = WorkoutRecordsFormat.longDate(date)
        d.session = name ?? String(localized: "Free Workout")
        d.statusLabel = statusLabel
        d.health = .saved
        d.metrics = metricsList.map { .init(label: $0.label, value: $0.value, unit: $0.unit) }
        d.bands = blocks.map { b in
            .init(kind: Self.detailKind(b.kind), start: b.start, end: b.end)
        }
        d.paceTargetLower = targetFast ?? 0
        d.paceTargetUpper = targetSlow ?? 0
        d.pace = paceSeries.map { WorkoutDetailPoint(second: $0.t, value: $0.v) }
        d.strokeRate = strokeRateSeries.map { WorkoutDetailPoint(second: $0.t, value: $0.v) }
        d.heartRate = heartRateSeries.isEmpty ? nil : heartRateSeries.map { WorkoutDetailPoint(second: $0.t, value: $0.v) }
        let targetText = targetFast.flatMap { f in targetSlow.map { "\(WorkoutFormat.paceShort(f))–\(WorkoutFormat.paceShort($0))" } } ?? "—"
        d.blocks = workBlocks.enumerated().map { i, b in
            .init(name: intervalName(i), time: WorkoutFormat.clock(b.seconds), target: targetText,
                  result: b.result.map { r in
                      switch r { case .onTarget: .onTarget; case .slow: .slow; case .fast: .fast }
                  },
                  detail: WorkoutFormat.pace(b.averagePace))
        }
        d.zones = zoneFractions.map { WorkoutDetailZone(id: $0.id, range: "", time: $0.time, fraction: $0.fraction) }
        d.showsTargets = targetFast != nil && !isFree
        d.onTargetSummary = onTargetText
        return d
    }

    private static func detailKind(_ k: String) -> WorkoutDetailBlockKind {
        switch k { case "warmup": .warmup; case "rest": .rest; case "cooldown": .cooldown; default: .work }
    }
}

extension WorkoutCheckpoint {
    /// Banner info for a Workout left open at the previous launch.
    var interruptedInfo: InterruptedWorkoutInfo {
        InterruptedWorkoutInfo(sessionName: isFree ? nil : sessionName,
                               weekday: PlanActionsCalendar.long(startedAt),
                               elapsed: WorkoutFormat.clock(elapsed))
    }
}

extension WorkoutSummaryData {
    /// Neutral content for when the record is not available (never shown with mock numbers).
    static var empty: WorkoutSummaryData {
        var d = WorkoutSummaryData()
        d.session = ""
        d.metrics = []; d.series = []; d.blocks = []; d.zones = []
        d.showsTargets = false; d.personalBest = nil; d.partialInfo = nil; d.testTime = nil
        return d
    }
}
