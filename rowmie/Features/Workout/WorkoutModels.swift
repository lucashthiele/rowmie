import SwiftUI

enum WorkoutBlockKind {
    case warmup, work, rest, cooldown

    var title: String {
        switch self {
        case .warmup: "Aquecimento"
        case .work: "Trabalho"
        case .rest: "Descanso"
        case .cooldown: "Desaquecimento"
        }
    }
    var color: Color {
        switch self {
        case .warmup: RW.Palette.blockWarmup
        case .work: RW.Palette.blockWork
        case .rest: RW.Palette.blockRest
        case .cooldown: RW.Palette.blockCooldown
        }
    }
    var intensity: CGFloat {
        switch self {
        case .warmup: 0.45
        case .work: 1.0
        case .rest: 0.22
        case .cooldown: 0.35
        }
    }
}

struct WorkoutBlock: Identifiable {
    let id = UUID()
    let kind: WorkoutBlockKind
    let seconds: Int
}

/// Target range (pace in seconds per 500 m).
struct WorkoutPaceTarget {
    let fast: Double
    let slow: Double
}

enum WorkoutPhase: Equatable {
    case running, manualPause, autoPause, rowerLost
}

enum WorkoutWatch: Equatable { case connected, lost }

enum WorkoutFormat {
    /// 127,3 → "2:07,3"; nil → "—".
    static func pace(_ s: Double?) -> String {
        guard let s, s > 0 else { return "—" }
        let tenths = Int((s * 10).rounded())
        return String(format: "%d:%02d,%d", tenths / 600, (tenths / 10) % 60, tenths % 10)
    }
    /// Pace without tenths, rounded to the nearest second: 127,9 → "2:08". The only rule for this format.
    static func paceShort(_ s: Double) -> String {
        let t = Int(s.rounded())
        return String(format: "%d:%02d", t / 60, t % 60)
    }
    static func clock(_ s: Double?) -> String {
        guard let s, s >= 0 else { return "—" }
        let t = Int(s.rounded(.down))
        if t >= 3600 { return String(format: "%d:%02d:%02d", t / 3600, (t / 60) % 60, t % 60) }
        return String(format: "%d:%02d", t / 60, t % 60)
    }
}

@MainActor
@Observable
final class WorkoutViewModel {
    // Session
    var sessionName: String? // nil = Free Workout
    var blocks: [WorkoutBlock]
    var currentIndex: Int
    var repetition: (index: Int, total: Int)?

    // Readings (nil = missing field → "—")
    var elapsed: Double
    var pace: Double?
    var target: WorkoutPaceTarget?
    var strokeRate: Int?
    var strokeTarget: ClosedRange<Int>?
    var heartRate: Int?
    var zone: Int?
    var remainingMeters: Int?
    var blockSeconds: Double?     // elapsed time in the Block
    var restCountdown: Double?    // rest countdown
    var distance: Int?            // Free Workout

    var phase: WorkoutPhase
    var watch: WorkoutWatch
    var showEndConfirm = false
    /// Called when the user confirms ending the Workout (closes the fullScreenCover).
    var onEnd: () -> Void = {}

    // Recording (see WorkoutRecords/)
    var samples: [WorkoutRecordSample] = []
    var startedAt = Date()
    var sessionID: UUID?
    /// Called after every captured sample so the Workout can be checkpointed.
    var onCheckpoint: (WorkoutViewModel) -> Void = { _ in }

    init(sessionName: String? = "Intervalado 4×1000 m", blocks: [WorkoutBlock] = WorkoutViewModel.mockBlocks,
         currentIndex: Int = 3, repetition: (Int, Int)? = (2, 4), elapsed: Double = 1122,
         pace: Double? = 127.3, target: WorkoutPaceTarget? = .init(fast: 126, slow: 128),
         strokeRate: Int? = 25, strokeTarget: ClosedRange<Int>? = 24...26, heartRate: Int? = 158, zone: Int? = 4,
         remainingMeters: Int? = 412, blockSeconds: Double? = 148, restCountdown: Double? = nil,
         distance: Int? = nil, phase: WorkoutPhase = .running, watch: WorkoutWatch = .connected) {
        self.sessionName = sessionName; self.blocks = blocks; self.currentIndex = currentIndex
        self.repetition = repetition.map { (index: $0.0, total: $0.1) }; self.elapsed = elapsed
        self.pace = pace; self.target = target; self.strokeRate = strokeRate; self.strokeTarget = strokeTarget
        self.heartRate = heartRate; self.zone = zone; self.remainingMeters = remainingMeters
        self.blockSeconds = blockSeconds; self.restCountdown = restCountdown; self.distance = distance
        self.phase = phase; self.watch = watch
    }

    nonisolated static let mockBlocks: [WorkoutBlock] =
        [WorkoutBlock(kind: .warmup, seconds: 600)]
        + (0..<4).flatMap { _ in [WorkoutBlock(kind: .work, seconds: 255), WorkoutBlock(kind: .rest, seconds: 180)] }.dropLast()
        + [WorkoutBlock(kind: .cooldown, seconds: 480)]

    var isFree: Bool { sessionName == nil }
    var current: WorkoutBlock? { blocks.indices.contains(currentIndex) ? blocks[currentIndex] : nil }
    var next: WorkoutBlock? { blocks.indices.contains(currentIndex + 1) ? blocks[currentIndex + 1] : nil }
    var isPaused: Bool { phase != .running }
    var effectiveHeartRate: Int? { watch == .lost ? nil : heartRate }
    var effectiveZone: Int? { watch == .lost ? nil : zone }

    enum PaceState { case onTarget, slow, fast }
    var paceState: PaceState? {
        guard let pace, let target else { return nil }
        return pace < target.fast ? .fast : pace > target.slow ? .slow : .onTarget
    }

    func togglePause() { phase = phase == .manualPause ? .running : .manualPause }
    func reconnectRower() { phase = .autoPause; Task { try? await Task.sleep(for: .seconds(1.5)); if phase == .autoPause { phase = .running } } }
    func end() { phase = .manualPause; onEnd() }

    // MARK: Scenarios (previews / mock)
    static var work: WorkoutViewModel { .init() }
    static var rest: WorkoutViewModel {
        .init(currentIndex: 4, repetition: (2, 4), pace: nil, target: nil, strokeRate: nil, strokeTarget: nil,
              heartRate: 141, zone: 3, remainingMeters: nil, blockSeconds: nil, restCountdown: 112)
    }
    static var warmup: WorkoutViewModel {
        .init(currentIndex: 0, repetition: nil, elapsed: 312, pace: 141.0, target: nil, strokeRate: 20,
              strokeTarget: nil, heartRate: 128, zone: 2, remainingMeters: nil, blockSeconds: 312)
    }
    static var noPaceTarget: WorkoutViewModel { .init(target: nil) }
    static var free: WorkoutViewModel {
        .init(sessionName: nil, blocks: [], currentIndex: 0, repetition: nil, elapsed: 905, pace: 131.4,
              target: nil, strokeRate: 22, strokeTarget: nil, heartRate: 149, zone: 3, remainingMeters: nil,
              blockSeconds: nil, distance: 3180)
    }
    static var manualPause: WorkoutViewModel { .init(phase: .manualPause) }
    static var autoPause: WorkoutViewModel { .init(pace: nil, phase: .autoPause) }
    static var rowerLost: WorkoutViewModel { .init(pace: nil, strokeRate: nil, phase: .rowerLost) }
    static var watchLost: WorkoutViewModel { .init(heartRate: nil, zone: nil, watch: .lost) }
}
