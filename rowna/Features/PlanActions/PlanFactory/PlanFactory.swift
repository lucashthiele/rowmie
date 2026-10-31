import Foundation

/// Pure generation of a Plan and its Sessions from the Catalog templates and Custom drafts.
/// No state and no persistence: `PlanStore.createPlan` stores the result.
enum PlanFactory {
    private typealias Cal = PlanActionsCalendar
    private static var cal: Calendar { Cal.cal }

    struct Result {
        var plan: PlanActionsPlan
        var sessions: [PlanActionsSession]
    }

    static let defaultReferenceSeconds = 130.0

    // MARK: Catalog

    struct CatalogInput {
        var template: CreatePlanCatalogTemplate
        /// Calendar weekdays (Sunday = 1 ... Saturday = 7).
        var weekdays: Set<Int>
        /// Start date for `.start` templates, race date for `.race` templates.
        var date: Date
        var referenceSeconds: Int?
        var startsWithTest: Bool
    }

    static func makeCatalog(_ input: CatalogInput) -> Result {
        let m = input.template
        let (start, end) = range(for: m, date: input.date)
        let phases = phasesFor(m)
        let positions = input.weekdays.map(Cal.position(ofWeekday:)).sorted()
        let firstWeek = Cal.weekStart(of: start)

        var sessions: [PlanActionsSession] = []
        for week in 0..<(m.weeks + 1) {
            guard let weekStart = cal.date(byAdding: .day, value: week * 7, to: firstWeek) else { continue }
            let phase = phases[min(week, phases.count - 1)]
            let days = positions
                .compactMap { cal.date(byAdding: .day, value: $0, to: weekStart) }
                .filter { $0 >= start && $0 <= end }
            for (slot, day) in days.enumerated() {
                sessions.append(.init(date: day, shape: shape(template: m, phase: phase, week: week + 1, slot: slot)))
            }
        }
        if m.dateKind == .race, let last = sessions.indices.last {
            sessions[last].shape = .test // final test on the race week
        }
        if input.startsWithTest, !sessions.isEmpty, !sessions[0].isTest {
            sessions[0].shape = .test
        }

        let plan = PlanActionsPlan(
            name: m.goal.isEmpty ? m.name : "\(m.name) — \(m.goal.lowercased())", goal: m.goal,
            start: start, totalWeeks: m.weeks,
            raceText: m.dateKind == .race ? "prova \(Cal.cal.component(.day, from: end)) \(Cal.month(end))" : nil,
            daysPerWeek: input.weekdays.count, weekdays: input.weekdays, phases: phases,
            reference: reference(seconds: input.referenceSeconds), referenceSeconds: input.referenceSeconds)
        return Result(plan: plan, sessions: sessions)
    }

    static func range(for m: CreatePlanCatalogTemplate, date: Date) -> (start: Date, end: Date) {
        let day = cal.startOfDay(for: date)
        switch m.dateKind {
        case .start: return (day, cal.date(byAdding: .weekOfYear, value: m.weeks, to: day).map { $0.addingTimeInterval(-86_400) } ?? day)
        case .race: return (cal.date(byAdding: .weekOfYear, value: -m.weeks, to: day) ?? day, day)
        }
    }

    /// Maps the Catalog phases to the Plan phases and turns every 4th week into a Recovery week
    /// (never the last two weeks, which belong to the taper/peak).
    static func phasesFor(_ m: CreatePlanCatalogTemplate) -> [PlanPhase] {
        m.phases.enumerated().map { i, p in
            let base: PlanPhase = switch p {
            case .base: .base
            case .development: .build
            case .specific: .peak
            case .taper: .taper
            }
            let n = i + 1
            return (n % 4 == 0 && n <= m.phases.count - 2 && base != .taper) ? .recovery : base
        }
    }

    private static func shape(template m: CreatePlanCatalogTemplate, phase: PlanPhase, week n: Int, slot: Int) -> PlanActionsShape {
        let baseMinutes: Int = switch m.id { case "iniciante": 20; case "resistencia": 40; default: 30 }
        let factor: Double = switch phase { case .recovery: 0.7; case .taper: 0.6; default: 1 }
        let minutes = max(10, Int((Double(baseMinutes + 2 * (n - 1)) * factor / 5).rounded()) * 5)
        guard slot == 0, let quality = quality(template: m.id, phase: phase, week: n) else { return .steady(minutes: minutes) }
        return quality
    }

    /// The first Session of each week is the "quality" one (Intervals) when the phase calls for it.
    private static func quality(template id: String, phase: PlanPhase, week n: Int) -> PlanActionsShape? {
        switch (id, phase) {
        case ("iniciante", .build), ("iniciante", .peak): .intervals(reps: 3 + n / 2, meters: 500)
        case ("2000", .base): .intervals(reps: 6, meters: 500)
        case ("2000", .build): .intervals(reps: 4, meters: 1000)
        case ("2000", .peak): .intervals(reps: 4, meters: 500)
        case ("2000", .recovery): .intervals(reps: 3, meters: 500)
        case ("2000", .taper): .intervals(reps: 2, meters: 500)
        case ("resistencia", .build), ("resistencia", .peak): .intervals(reps: 5, meters: 1000)
        default: nil
        }
    }

    // MARK: Custom

    struct CustomInput {
        var name: String
        var goal: String
        var start: Date
        var weeks: [CreatePlanCustomWeek]
        var referenceSeconds: Int?
        var includeTest: Bool
    }

    static func makeCustom(_ input: CustomInput) -> Result {
        let start = cal.startOfDay(for: input.start)
        let firstWeek = Cal.weekStart(of: start)
        let reference = Double(input.referenceSeconds ?? Int(defaultReferenceSeconds))
        var sessions: [PlanActionsSession] = []
        var weekdays = Set<Int>()
        for (i, week) in input.weeks.enumerated() {
            for s in week.sessions {
                guard let date = cal.date(byAdding: .day, value: i * 7 + s.day, to: firstWeek), date >= start else { continue }
                weekdays.insert(weekday(ofPosition: s.day))
                let minutes = max(s.durationMinutes, 1)
                var session = PlanActionsSession(date: date, shape: s.isTest ? .test : .steady(minutes: minutes))
                if !s.blocks.isEmpty {
                    session.draft = draft(name: s.name, date: date, blocks: s.blocks.map(\.editorBlock), reference: reference)
                } else if !s.isTest {
                    session.draft = defaultDraft(name: s.name, date: date, reference: reference)
                }
                sessions.append(session)
            }
        }
        if input.referenceSeconds == nil || input.includeTest {
            let free = (0..<(input.weeks.count * 7)).lazy
                .compactMap { cal.date(byAdding: .day, value: $0, to: start) }
                .first { d in !sessions.contains { cal.isDate($0.date, inSameDayAs: d) } }
            if let free {
                sessions.append(.init(date: free, shape: .test))
                weekdays.insert(cal.component(.weekday, from: free))
            }
        }
        sessions.sort { $0.date < $1.date }
        let perWeek = Dictionary(grouping: sessions) { Cal.weekStart(of: $0.date) }.values.map(\.count).max() ?? 0
        let plan = PlanActionsPlan(
            name: input.name.trimmingCharacters(in: .whitespaces),
            goal: input.goal.trimmingCharacters(in: .whitespaces),
            start: start, totalWeeks: max(input.weeks.count, 1), raceText: nil,
            daysPerWeek: perWeek, weekdays: weekdays, phases: [],
            reference: self.reference(seconds: input.referenceSeconds), referenceSeconds: input.referenceSeconds)
        return Result(plan: plan, sessions: sessions)
    }

    /// Custom/Editor day (0 = Monday ... 6 = Sunday) to Calendar weekday (Sunday = 1).
    static func weekday(ofPosition p: Int) -> Int { (p + 1) % 7 + 1 }

    // MARK: Shared

    static func reference(seconds: Int?) -> PlanReferencePace {
        guard let seconds else { return PlanReferencePace(pace: "—", detail: "Definido na Sessão de teste") }
        return PlanReferencePace(pace: String(format: "%d:%02d,0 /500 m", seconds / 60, seconds % 60),
                                 detail: "Pace de referência")
    }

    static func draft(name: String, date: Date, blocks: [SessionEditorBlock], reference: Double) -> SessionEditorDraft {
        SessionEditorDraft(
            name: name, date: date, timeOfDay: cal.date(bySettingHour: 6, minute: 30, second: 0, of: date) ?? date,
            instruction: "", items: blocks.map { .block($0) }, done: false, paceReference: reference)
    }

    static func defaultDraft(name: String, date: Date, reference: Double) -> SessionEditorDraft {
        draft(name: name, date: date, blocks: [
            SessionEditorBlock(kind: .warmup, duration: .time(seconds: 300)),
            SessionEditorBlock(kind: .work, duration: .time(seconds: 1200), target: .heartRateZone(2)),
            SessionEditorBlock(kind: .cooldown, duration: .time(seconds: 300)),
        ], reference: reference)
    }
}

private extension CreatePlanCustomBlock {
    var editorBlock: SessionEditorBlock {
        SessionEditorBlock(
            kind: SessionEditorKind(rawValue: kind.rawValue) ?? .work,
            duration: .time(seconds: Int(minutes * 60)))
    }
}
