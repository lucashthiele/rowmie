import SwiftUI

enum WorkoutPrepBlockKind {
    case warmup, work, rest, cooldown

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

struct WorkoutPrepBlock: Identifiable {
    let id = UUID()
    let kind: WorkoutPrepBlockKind
    let seconds: Int
}

struct WorkoutPrepSession {
    let name: String
    let summary: String
    let instruction: String
    let blocks: [WorkoutPrepBlock]
    let accessibilityProfile: String

    static let mock = WorkoutPrepSession(
        name: String(localized: "Intervals") + " 4×1000 m",
        summary: "4 × 1000 m · 44 min",
        instruction: String(localized: "Rower at resistance 6"),
        blocks: [WorkoutPrepBlock(kind: .warmup, seconds: 600)]
            + (0..<4).flatMap { _ in
                [WorkoutPrepBlock(kind: .work, seconds: 255), WorkoutPrepBlock(kind: .rest, seconds: 180)]
            }
            + [WorkoutPrepBlock(kind: .cooldown, seconds: 480)],
        accessibilityProfile: String(localized: "Warm-up 10 min, 4 times 1000 m work and 3 min rest, cool-down 8 min")
    )
}

enum WorkoutPrepRowerState: Equatable {
    case searching, connecting, connected, notFound, inUse, disconnected
}

enum WorkoutPrepWatchState: Equatable {
    case connecting, connected(bpm: Int), disconnected, appNotOpen
}

@MainActor
@Observable
final class WorkoutPrepViewModel {
    /// nil = Free Workout.
    var session: WorkoutPrepSession?
    var rower: WorkoutPrepRowerState
    var watch: WorkoutPrepWatchState

    init(session: WorkoutPrepSession?,
         rower: WorkoutPrepRowerState = .searching,
         watch: WorkoutPrepWatchState = .connecting) {
        self.session = session
        self.rower = rower
        self.watch = watch
    }

    /// "Start" requires the Rower; the Watch is optional.
    var canStart: Bool { rower == .connected }

    var watchIsOptionalNote: String? {
        if case .connected = watch { return nil }
        return String(localized: "Without the Apple Watch, the Workout runs with no HR and no zone Target.")
    }

    func reconnectRower() {
        rower = .searching
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            if rower == .searching { rower = .connected }
        }
    }

    func reconnectWatch() {
        watch = .connecting
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            if watch == .connecting { watch = .connected(bpm: 72) }
        }
    }
}
