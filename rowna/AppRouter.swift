import SwiftUI

/// Destinations pushed onto a tab's NavigationStack.
enum AppRoute: Hashable {
    case sessionDetail(UUID)
    case workoutDetail(UUID)
    case workoutHistory
    case personalBest(ProgressTabPersonalBestDistance)
    case closedPlans
    case planEditor
    case settings(SettingsDestination)
}

/// Modal destinations (sheets).
enum AppSheet: Identifiable {
    case workoutPrep(freeWorkout: Bool)
    case reschedule
    case sessionEditor
    case referencePace
    case createPlanCatalog
    case createPlanCustom
    case workoutSummary
    case changeDays

    var id: String {
        switch self {
        case .workoutPrep(let free): "prep-\(free)"
        case .reschedule: "reschedule"
        case .sessionEditor: "sessionEditor"
        case .referencePace: "referencePace"
        case .createPlanCatalog: "createPlanCatalog"
        case .createPlanCustom: "createPlanCustom"
        case .workoutSummary: "workoutSummary"
        case .changeDays: "changeDays"
        }
    }
}

enum AppTab: Hashable { case today, plan, progress, settings }

/// Single source of truth for navigation: tab selection, per-tab paths, sheets and the Workout cover.
@MainActor
@Observable
final class AppRouter {
    var tab: AppTab = .today
    var todayPath: [AppRoute] = []
    var planPath: [AppRoute] = []
    var progressPath: [AppRoute] = []
    var settingsPath: [AppRoute] = []

    var sheet: AppSheet?
    var showWorkout = false
    var workout = WorkoutViewModel()

    // MARK: Push / pop

    func push(_ route: AppRoute) {
        switch tab {
        case .today: todayPath.append(route)
        case .plan: planPath.append(route)
        case .progress: progressPath.append(route)
        case .settings: settingsPath.append(route)
        }
    }

    func pop() {
        switch tab {
        case .today: if !todayPath.isEmpty { todayPath.removeLast() }
        case .plan: if !planPath.isEmpty { planPath.removeLast() }
        case .progress: if !progressPath.isEmpty { progressPath.removeLast() }
        case .settings: if !settingsPath.isEmpty { settingsPath.removeLast() }
        }
    }

    // MARK: Modals

    func present(_ sheet: AppSheet) { self.sheet = sheet }
    func dismissSheet() { sheet = nil }

    /// Dismisses the current sheet, then runs `next` once the dismissal animation is over
    /// (SwiftUI cannot swap presentations in the same frame).
    func chain(_ next: @escaping @MainActor () -> Void) {
        sheet = nil
        showWorkout = false
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            next()
        }
    }

    // MARK: Workout flow: Prep (sheet) → Workout (fullScreenCover) → Summary (sheet)

    func startWorkoutFlow(free: Bool) { present(.workoutPrep(freeWorkout: free)) }

    func beginWorkout(free: Bool) {
        workout = free ? WorkoutViewModel(sessionName: nil, blocks: [], currentIndex: 0, repetition: nil,
                                          elapsed: 0, pace: nil, target: nil, strokeRate: nil, strokeTarget: nil,
                                          heartRate: nil, zone: nil, remainingMeters: nil, blockSeconds: nil,
                                          distance: 0) : WorkoutViewModel()
        workout.onEnd = { [weak self] in self?.chain { self?.sheet = .workoutSummary } }
        chain { [weak self] in self?.showWorkout = true }
    }

    /// Reopens the Workout cover for a Session interrupted at the previous launch.
    func resumeInterruptedWorkout(_ info: InterruptedWorkoutInfo) {
        beginWorkout(free: info.sessionName == nil)
    }
}
