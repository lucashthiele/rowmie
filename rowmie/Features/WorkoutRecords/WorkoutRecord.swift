import Foundation

/// One completed (or partially completed) Workout, stored at `workouts/{id}`.
/// Bump `version` on breaking schema changes.
struct WorkoutRecord: Codable, Identifiable, Equatable {
    var version: Int = 1
    let id: UUID
    var date: Date
    /// Plan Session this Workout fulfilled; nil = Free Workout.
    var sessionID: UUID?
    /// Session name; nil = Free Workout.
    var name: String?
    var status: WorkoutRecordStatus
    var durationSeconds: Double
    var distanceMeters: Int
    var averagePace: Double?          // seconds per 500 m
    var averageStrokeRate: Double?
    var averageHeartRate: Int?
    var maxHeartRate: Int?
    /// Seconds spent in each HR Zone (index 0 = Z1 … 4 = Z5); empty when there was no heart rate.
    var zoneSeconds: [Double]
    var targetFast: Double?
    var targetSlow: Double?
    var blocks: [WorkoutRecordBlockResult]
    /// Work Blocks planned for the Session (0 for a Free Workout).
    var workBlocksTotal: Int = 0
    var paceSeries: [WorkoutRecordPoint]
    var heartRateSeries: [WorkoutRecordPoint]
    var strokeRateSeries: [WorkoutRecordPoint]
    /// Personal Records broken by this Workout (`ProgressTabPersonalBestDistance.rawValue`).
    var recordsBroken: [String]

    var isFree: Bool { name == nil }
}

enum WorkoutRecordStatus: String, Codable { case completed, partial, free }

enum WorkoutRecordResult: String, Codable { case onTarget, slow, fast }

struct WorkoutRecordPoint: Codable, Equatable {
    var t: Double
    var v: Double
}

struct WorkoutRecordBlockResult: Codable, Equatable {
    var name: String
    var kind: String            // warmup | work | rest | cooldown
    var start: Double
    var end: Double
    var seconds: Double
    var averagePace: Double?
    /// nil = Block without Target or without readings.
    var result: WorkoutRecordResult?
}

/// One reading taken while the Workout runs.
struct WorkoutRecordSample: Codable, Equatable {
    var t: Double
    var pace: Double?
    var heartRate: Int?
    var zone: Int?
    var strokeRate: Int?
}

// MARK: - Downsampling

enum WorkoutRecordSeries {
    /// Keeps documents small (~200 KB cap): each series is reduced to at most `maxPoints` bucket averages.
    static let maxPoints = 300

    static func downsample(_ points: [WorkoutRecordPoint], to limit: Int = maxPoints) -> [WorkoutRecordPoint] {
        guard points.count > limit, limit > 0 else { return points }
        let size = Double(points.count) / Double(limit)
        return (0..<limit).map { i in
            let lo = Int(Double(i) * size), hi = max(lo + 1, min(points.count, Int(Double(i + 1) * size)))
            let bucket = points[lo..<hi]
            let n = Double(bucket.count)
            return WorkoutRecordPoint(t: bucket.reduce(0) { $0 + $1.t } / n, v: bucket.reduce(0) { $0 + $1.v } / n)
        }
    }
}

// MARK: - Building a record from a running Workout

extension WorkoutRecord {
    /// Builds the record for a Workout that just ended.
    @MainActor
    static func make(from vm: WorkoutViewModel, sessionID: UUID?, sessionName: String?, now: Date = .now) -> WorkoutRecord {
        let samples = vm.samples
        let duration = max(vm.elapsed, samples.last?.t ?? 0)

        func series(_ key: (WorkoutRecordSample) -> Double?) -> [WorkoutRecordPoint] {
            WorkoutRecordSeries.downsample(samples.compactMap { s in key(s).map { WorkoutRecordPoint(t: s.t, v: $0) } })
        }
        let paces = samples.compactMap(\.pace)
        let hrs = samples.compactMap(\.heartRate)
        let strokes = samples.compactMap(\.strokeRate)

        // Distance: reported by the rower (Free Workout) or integrated from pace over time.
        var distance = vm.distance ?? 0
        if vm.distance == nil {
            for (i, s) in samples.enumerated() {
                guard let p = s.pace, p > 0 else { continue }
                let next = i + 1 < samples.count ? samples[i + 1].t : duration
                distance += Int((min(max(next - s.t, 0), 30) * 500 / p).rounded())
            }
        }
        let avgPace: Double? = distance > 0 && duration > 0 ? duration / Double(distance) * 500
            : (paces.isEmpty ? nil : paces.reduce(0, +) / Double(paces.count))

        var zones = [Double](repeating: 0, count: 5)
        for (i, s) in samples.enumerated() {
            guard let z = s.zone, (1...5).contains(z) else { continue }
            let next = i + 1 < samples.count ? samples[i + 1].t : duration
            zones[z - 1] += min(max(next - s.t, 0), 30)
        }
        if zones.allSatisfy({ $0 == 0 }) { zones = [] }

        // Blocks: planned seconds laid end to end; only Blocks the athlete got through are reported.
        var blocks: [WorkoutRecordBlockResult] = []
        var cursor = 0.0, workNumber = 0
        let workTotal = vm.blocks.filter { $0.kind == .work }.count
        var workDone = 0
        for (i, b) in vm.blocks.enumerated() {
            let start = cursor, end = cursor + Double(b.seconds)
            cursor = end
            guard i < vm.currentIndex || (i == vm.currentIndex && i == vm.blocks.count - 1) else { continue }
            let inWindow = samples.filter { $0.t >= start && $0.t < end }.compactMap(\.pace)
            let avg = inWindow.isEmpty ? nil : inWindow.reduce(0, +) / Double(inWindow.count)
            var result: WorkoutRecordResult?
            if b.kind == .work {
                workNumber += 1; workDone += 1
                if let avg, let t = vm.target { result = avg < t.fast ? .fast : avg > t.slow ? .slow : .onTarget }
            }
            blocks.append(.init(name: b.kind == .work ? String(localized: "Interval \(workNumber)") : b.kind.title,
                                kind: Self.kindName(b.kind), start: start, end: end, seconds: Double(b.seconds),
                                averagePace: avg, result: result))
        }

        let status: WorkoutRecordStatus = vm.isFree ? .free : (workDone >= workTotal ? .completed : .partial)
        return WorkoutRecord(
            id: UUID(), date: now, sessionID: sessionID, name: vm.isFree ? nil : (sessionName ?? vm.sessionName),
            status: status, durationSeconds: duration, distanceMeters: distance, averagePace: avgPace,
            averageStrokeRate: strokes.isEmpty ? nil : Double(strokes.reduce(0, +)) / Double(strokes.count),
            averageHeartRate: hrs.isEmpty ? nil : Int((Double(hrs.reduce(0, +)) / Double(hrs.count)).rounded()),
            maxHeartRate: hrs.max(), zoneSeconds: zones,
            targetFast: vm.target?.fast, targetSlow: vm.target?.slow, blocks: blocks, workBlocksTotal: workTotal,
            paceSeries: series { $0.pace }, heartRateSeries: series { $0.heartRate.map(Double.init) },
            strokeRateSeries: series { $0.strokeRate.map(Double.init) }, recordsBroken: [])
    }

    private static func kindName(_ k: WorkoutBlockKind) -> String {
        switch k { case .warmup: "warmup"; case .work: "work"; case .rest: "rest"; case .cooldown: "cooldown" }
    }
}

/// Checkpoint of a Workout in progress (`athlete/activeWorkout`), so it survives an app relaunch.
struct WorkoutCheckpoint: Codable, Equatable {
    var version: Int = 1
    var sessionID: UUID?
    var sessionName: String?
    var startedAt: Date
    var updatedAt: Date
    var elapsed: Double
    var distance: Int?
    var currentIndex: Int
    var blocks: [WorkoutCheckpointBlock]
    var targetFast: Double?
    var targetSlow: Double?
    var samples: [WorkoutRecordSample]

    var isFree: Bool { sessionName == nil && blocks.isEmpty }
}

struct WorkoutCheckpointBlock: Codable, Equatable {
    var kind: String
    var seconds: Int
}
