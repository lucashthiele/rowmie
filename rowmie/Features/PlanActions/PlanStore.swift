import Foundation
import Observation

/// In-memory source of truth for the active Plan and its Sessions. Plan, Today, Session Detail
/// and Closed Plans read from here; Session actions (skip, remove, move, edit) write to it.
@MainActor
@Observable
final class PlanStore {
    private(set) var plan: PlanActionsPlan? { didSet { scheduleSave() } }
    private(set) var sessions: [PlanActionsSession] { didSet { scheduleSave() } }
    private(set) var closedPlans: [ClosedPlansPlan] { didSet { scheduleSave() } }
    /// Injectable clock; `today` is the start of the current day.
    @ObservationIgnored let clock: () -> Date
    var today: Date { PlanActionsCalendar.cal.startOfDay(for: clock()) }

    // Persistence (see PlanStore+Persistence.swift)
    @ObservationIgnored var persistence: (any DocumentStore)?
    @ObservationIgnored var isRestoring = false
    @ObservationIgnored var saveTask: Task<Void, Never>?
    /// Last persistence error, surfaced so the UI can show a non-blocking notice.
    var saveError: String?
    /// False until the saved state has been restored (drives the skeleton loaders).
    var isLoaded = false
    /// True while the saved state could not be read. Nothing is written then, so it is never overwritten.
    var loadFailed = false

    /// Session targeted by the Editor / Reschedule sheets (cleared when the sheet is dismissed).
    var editingSessionID: UUID?
    var reschedulingSessionID: UUID?

    /// Production starts empty (no active Plan) until a saved snapshot is restored.
    init(plan: PlanActionsPlan? = nil, sessions: [PlanActionsSession] = [],
         closedPlans: [ClosedPlansPlan] = [], clock: @escaping () -> Date = { .now }) {
        self.plan = plan; self.sessions = sessions; self.closedPlans = closedPlans; self.clock = clock
    }

    /// Mock data for previews and tests only.
    static func preview() -> PlanStore {
        PlanStore(plan: PlanActionsMock.plan, sessions: PlanActionsMock.sessions,
                  closedPlans: ClosedPlansMock.plans, clock: { PlanActionsMock.today })
    }

    private typealias Cal = PlanActionsCalendar
    private var cal: Calendar { Cal.cal }

    func session(_ id: UUID) -> PlanActionsSession? { sessions.first { $0.id == id } }

    func replaceAll(plan: PlanActionsPlan?, sessions: [PlanActionsSession], closedPlans: [ClosedPlansPlan]) {
        self.plan = plan; self.sessions = sessions; self.closedPlans = closedPlans
    }

    func clearTransient() { editingSessionID = nil; reschedulingSessionID = nil }

    // MARK: Week math

    func weekNumber(of date: Date) -> Int {
        guard let plan else { return 1 }
        let days = cal.dateComponents([.day], from: Cal.weekStart(of: plan.start), to: Cal.weekStart(of: date)).day ?? 0
        return days / 7 + 1
    }
    var currentWeek: Int { weekNumber(of: today) }
    private func sameDay(_ a: Date, _ b: Date) -> Bool { cal.isDate(a, inSameDayAs: b) }
    var sorted: [PlanActionsSession] { sessions.sorted { $0.date < $1.date } }

    // MARK: Actions

    func skip(_ id: UUID) {
        guard let i = sessions.firstIndex(where: { $0.id == id }) else { return }
        sessions[i].status = .skipped
    }

    /// Marks a Session as done (all work Blocks completed) or partial after its Workout ended.
    func completeSession(_ id: UUID, partial: Bool) {
        guard let i = sessions.firstIndex(where: { $0.id == id }) else { return }
        sessions[i].status = partial ? .partial : .done
    }

    func remove(_ id: UUID) { sessions.removeAll { $0.id == id } }

    func move(_ id: UUID, to date: Date) {
        guard let i = sessions.firstIndex(where: { $0.id == id }) else { return }
        sessions[i].date = cal.startOfDay(for: date)
    }

    /// Saves the Editor draft into the Session (name, Blocks, instructions and date).
    func apply(_ draft: SessionEditorDraft, to id: UUID) {
        guard let i = sessions.firstIndex(where: { $0.id == id }) else { return }
        sessions[i].draft = draft
        if sessions[i].status != .done { sessions[i].date = cal.startOfDay(for: draft.date) }
    }

    /// Re-spreads the future pending Sessions of every week over the chosen weekdays.
    func changeWeekdays(_ weekdays: Set<Int>) {
        guard var plan, !weekdays.isEmpty else { return }
        plan.weekdays = weekdays
        self.plan = plan
        let positions = weekdays.map(Cal.position(ofWeekday:)).sorted()
        let future = sessions.indices.filter {
            !sessions[$0].isRest && sessions[$0].status == .pending && sessions[$0].date > today
        }
        let byWeek = Dictionary(grouping: future) { Cal.weekStart(of: sessions[$0].date) }
        for (weekStart, indices) in byWeek {
            let slots = positions
                .compactMap { cal.date(byAdding: .day, value: $0, to: weekStart) }
                .filter { $0 > today }
            let ordered = indices.sorted { sessions[$0].date < sessions[$1].date }
            for (k, i) in ordered.enumerated() where k < slots.count { sessions[i].date = slots[k] }
        }
    }

    /// Moves the active Plan to the closed Plans; Plan and Today fall to the no-active-Plan state.
    func endPlan() {
        guard let plan else { return }
        let ended = sorted.filter { !$0.isRest && $0.date <= today }
        let counted = ended.filter { $0.status != .pending }
        let weeks = Dictionary(grouping: counted) { weekNumber(of: $0.date) }
            .sorted { $0.key < $1.key }
            .map { n, items in
                ClosedPlansWeek(id: n, sessions: items.map {
                    ClosedPlansSession(name: $0.fullName, date: $0.date, status: closedStatus($0.status))
                })
            }
        let adherence = ended.isEmpty ? 0 : Double(counted.count) / Double(ended.count)
        closedPlans.insert(ClosedPlansPlan(name: plan.displayName, start: plan.start, end: today,
                                           adherence: adherence, reason: .closed, weeks: weeks), at: 0)
        self.plan = nil
        sessions = []
        clearTransient()
    }

    private func closedStatus(_ s: PlanActionsStatus) -> ClosedPlansSessionStatus {
        switch s {
        case .done: .completed
        case .partial: .partial
        default: .skipped
        }
    }
}
