import Foundation

extension PlanStore {
    /// Reference Pace (s/500 m) used by the creation flows: the active Plan's, when known.
    var referencePaceSeconds: Int? { plan?.referenceSeconds }

    /// Creates the Plan from a Catalog template. The active Plan (if any) is ended first and moves to
    /// the closed Plans with its Adherence.
    func createCatalogPlan(template: CreatePlanCatalogTemplate, weekdays: Set<Int>, date: Date,
                           referenceSeconds: Int?, startsWithTest: Bool) {
        let result = PlanFactory.makeCatalog(.init(
            template: template, weekdays: weekdays, date: date,
            referenceSeconds: referenceSeconds, startsWithTest: startsWithTest))
        createPlan(result.plan, sessions: result.sessions)
    }

    /// Creates the Plan from the Custom builder.
    func createCustomPlan(name: String, goal: String, start: Date, weeks: [CreatePlanCustomWeek],
                          referenceSeconds: Int?, includeTest: Bool) {
        let result = PlanFactory.makeCustom(.init(
            name: name, goal: goal, start: start, weeks: weeks,
            referenceSeconds: referenceSeconds, includeTest: includeTest))
        createPlan(result.plan, sessions: result.sessions)
    }

    /// Only one Plan is active at a time: creating a new one ends the current one.
    func createPlan(_ plan: PlanActionsPlan, sessions: [PlanActionsSession]) {
        if self.plan != nil { endPlan() }
        replaceAll(plan: plan, sessions: sessions, closedPlans: closedPlans)
        clearTransient()
    }
}
