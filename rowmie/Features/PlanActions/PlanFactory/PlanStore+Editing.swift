import Foundation

extension PlanStore {
    private typealias Cal = PlanActionsCalendar

    /// Plan Editor model for the active Plan (weeks/days derived from the Sessions).
    func planEditorModel() -> PlanEditorViewModel {
        guard let plan else { return PlanEditorViewModel(name: "", goal: "", weeks: [PlanEditorWeek()]) }
        let count = max(plan.totalWeeks, sessions.map { weekNumber(of: $0.date) }.max() ?? 1)
        let weeks = (1...count).map { n in
            PlanEditorWeek(sessions: sorted.filter { !$0.isRest && weekNumber(of: $0.date) == n }.map {
                PlanEditorSession(id: $0.id, name: $0.fullName,
                                  day: Cal.position(ofWeekday: Cal.cal.component(.weekday, from: $0.date)),
                                  done: $0.status == .done || $0.status == .partial)
            })
        }
        let vm = PlanEditorViewModel(name: plan.displayName, goal: plan.displayGoal, weeks: weeks)
        vm.onSave = { [weak self] edited in self?.applyEdit(name: edited.name, goal: edited.goal, weeks: edited.weeks) }
        return vm
    }

    /// Saves the Plan Editor result: name/goal, added and removed Sessions, and week shifts.
    func applyEdit(name: String, goal: String, weeks: [PlanEditorWeek]) {
        guard var plan else { return }
        let name = name.trimmingCharacters(in: .whitespaces), goal = goal.trimmingCharacters(in: .whitespaces)
        if name != plan.displayName || goal != plan.displayGoal {
            plan.name = name; plan.goal = goal
            plan.templateID = nil // now written by the athlete: no longer translated
        }
        let first = Cal.weekStart(of: plan.start)
        let reference = Double(plan.referenceSeconds ?? Int(PlanFactory.defaultReferenceSeconds))

        let keptIDs = Set(weeks.flatMap { $0.sessions.map(\.id) })
        var updated = sessions.filter { $0.isRest || keptIDs.contains($0.id) || $0.status != .pending }
        for (i, week) in weeks.enumerated() {
            for s in week.sessions {
                guard let date = Cal.cal.date(byAdding: .day, value: i * 7 + s.day, to: first) else { continue }
                if let k = updated.firstIndex(where: { $0.id == s.id }) {
                    guard updated[k].status == .pending, updated[k].date != date else { continue }
                    updated[k].date = date
                    updated[k].draft?.date = date
                } else {
                    var added = PlanActionsSession(id: s.id, date: date, shape: .steady(minutes: 20))
                    added.draft = PlanFactory.defaultDraft(name: s.name, date: date, reference: reference)
                    updated.append(added)
                }
            }
        }
        plan.totalWeeks = max(weeks.count, 1)
        if !plan.phases.isEmpty {
            plan.phases = (0..<plan.totalWeeks).map { plan.phases[min($0, plan.phases.count - 1)] }
        }
        let perWeek = weeks.map { $0.sessions.count }.max() ?? 0
        plan.daysPerWeek = max(perWeek, 1)
        replaceAll(plan: plan, sessions: updated, closedPlans: closedPlans)
    }
}
