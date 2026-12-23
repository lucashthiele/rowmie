import SwiftUI

/// Continuously saved Workout that was left open when the app closed.
struct InterruptedWorkoutInfo: Equatable {
    /// Name of the linked Session; nil = Free Workout.
    let sessionName: String?
    let weekday: String      // weekday name
    let elapsed: String      // elapsed time, mm:ss

    var title: String { String(localized: "Interrupted Workout") }
    var body: String {
        let workoutName = sessionName == nil ? String(localized: "Free Workout") : String(localized: "Workout")
        return String(localized: "Your \(workoutName) on \(weekday) was interrupted at \(elapsed). Resume or end it.")
    }

    static let mock = InterruptedWorkoutInfo(sessionName: "Intervals 4×500 m", weekday: "Saturday", elapsed: "18:42")
    static let mockFree = InterruptedWorkoutInfo(sessionName: nil, weekday: "Saturday", elapsed: "18:42")
}

enum InterruptedWorkoutPhase: Equatable {
    case awaiting           // banner with Resume / End
    case confirmingEnd  // long press in progress / confirmation
    case saving             // saving to Apple Health (only once)
    case resuming            // heading to Workout Prep
    case ended            // saved; proceeds to the Summary
    case healthError            // failed to save to Apple Health
}

@MainActor @Observable
final class InterruptedWorkoutViewModel {
    private(set) var phase: InterruptedWorkoutPhase
    let info: InterruptedWorkoutInfo
    /// Ensures the Apple Health write happens only once.
    private var saved = false
    private let saveToHealth: () async -> Bool

    var onResume: () -> Void = {}
    var onEnded: () -> Void = {}

    init(info: InterruptedWorkoutInfo, phase: InterruptedWorkoutPhase = .awaiting,
         saveToHealth: @escaping () async -> Bool = { true }) {
        self.info = info
        self.phase = phase
        self.saveToHealth = saveToHealth
    }

    func resume() {
        guard phase == .awaiting else { return }
        phase = .resuming
        onResume()
    }

    func requestEnd() {
        guard phase == .awaiting else { return }
        phase = .confirmingEnd
    }

    func cancelEnd() {
        if phase == .confirmingEnd { phase = .awaiting }
    }

    func confirmEnd() async {
        guard phase == .confirmingEnd || phase == .healthError, !saved else { return }
        phase = .saving
        if await saveToHealth() {
            saved = true
            phase = .ended
            onEnded()
        } else {
            phase = .healthError
        }
    }
}
