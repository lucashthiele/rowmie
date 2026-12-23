import Foundation

/// Read-only projections of the store into the models each screen already understands.
extension PlanStore {
    private typealias Cal = PlanActionsCalendar

    // MARK: Plan

    var planState: PlanState {
        guard let plan else { return .empty }
        let byWeek = Dictionary(grouping: sessions) { weekNumber(of: $0.date) }
        let groups = byWeek.keys.sorted().map { n -> PlanWeekGroup in
            let items = (byWeek[n] ?? []).sorted { $0.date < $1.date }
            let real = items.filter { !$0.isRest }
            let isCurrent = n == currentWeek
            let done = real.filter { $0.status == .done || $0.status == .partial }.count
            return PlanWeekGroup(
                number: n, phase: plan.phase(ofWeek: n),
                countText: isCurrent ? String(localized: "\(done) of \(real.count)") : String(localized: "\(real.count) Sessions"),
                rows: items.map(row(for:)), isCurrent: isCurrent)
        }
        return .active(PlanActive(
            subtitle: "\(plan.displayGoal) · \(String(localized: "\(plan.daysPerWeek) days per week"))",
            progressTitle: String(localized: "Week \(currentWeek) of \(plan.totalWeeks)"),
            progressTrailing: plan.displayRace,
            weeks: (1...plan.totalWeeks).map {
                PlanWeekChip(id: $0, phase: plan.phase(ofWeek: $0), isCurrent: $0 == currentWeek, isPast: $0 < currentWeek)
            },
            reference: plan.displayReference, groups: groups))
    }

    private func planBlocks(_ shape: PlanActionsShape) -> [PlanBlock] {
        func b(_ k: PlanBlockKind, _ w: Double) -> PlanBlock { PlanBlock(kind: k, weight: w) }
        switch shape {
        case .intervals: return [b(.warmup, 2), b(.work, 1), b(.rest, 0.5), b(.work, 1), b(.rest, 0.5), b(.work, 1), b(.cooldown, 1.5)]
        case .steady: return [b(.warmup, 1), b(.work, 4), b(.cooldown, 1)]
        case .test: return [b(.warmup, 1.5), b(.work, 3), b(.cooldown, 1)]
        case .rest: return []
        }
    }

    private func displayStatus(_ s: PlanActionsSession) -> PlanStatus {
        switch s.status {
        case .done: .done
        case .partial: .partial
        case .skipped: .skipped
        case .pending: sameDay(s.date, today) ? .today : (s.isTest ? .test : .pending)
        }
    }

    func row(for s: PlanActionsSession) -> PlanSessionRow {
        PlanSessionRow(id: s.id, dayNumber: PlanActionsCalendar.cal.component(.day, from: s.date),
                       weekday: Cal.short(s.date), title: s.title, summary: s.summary,
                       blocks: planBlocks(s.shape), status: displayStatus(s), isRest: s.isRest, shape: s.shape)
    }

    private func sameDay(_ a: Date, _ b: Date) -> Bool { Cal.cal.isDate(a, inSameDayAs: b) }

    // MARK: Session Detail

    func detail(for id: UUID) -> SessionDetailDate? {
        guard let s = session(id), !s.isRest, let plan else { return nil }
        var d: SessionDetailDate = s.isTest ? .test : .fromPlanRow(row(for: s), week: weekNumber(of: s.date))
        d.date = RWFormat.fullDate(s.date)
        d.week = String(localized: "Week \(weekNumber(of: s.date))")
        d.title = s.fullName
        d.isTest = s.isTest
        d.paceReference = plan.displayReference.pace
        d.status = switch s.status {
        case .pending: .pending
        case .done: .done
        case .partial: .partial
        case .skipped: .skipped
        }
        if let draft = s.draft { applyDraft(draft, to: &d) }
        return d
    }

    private func applyDraft(_ draft: SessionEditorDraft, to d: inout SessionDetailDate) {
        func convert(_ b: SessionEditorBlock) -> SessionDetailBlock {
            let title = (b.kind == .warmup || b.kind == .cooldown) ? b.kind.name : "\(b.kind.name) · \(b.duration.text)"
            let kind: SessionDetailBlockKind = switch b.kind {
            case .warmup: .warmup
            case .work: .work
            case .rest: .rest
            case .cooldown: .cooldown
            }
            let clock = SessionEditorFormat.time(b.duration.secondsEstimated)
            return SessionDetailBlock(
                kind: kind, title: title,
                targets: b.target.map { [SessionDetailTarget($0, reference: draft.paceReference)] } ?? [],
                duration: b.duration.byDistance ? "≈ \(clock)" : clock,
                seconds: Double(b.duration.secondsEstimated))
        }
        d.items = draft.items.map { item in
            switch item {
            case .block(let b): .block(convert(b))
            case .repeatGroup(_, let n, let blocks): .repeatGroup(times: n, blocks: blocks.map(convert))
            }
        }
        let blocks = draft.items.flatMap(\.expanded)
        let seconds = blocks.reduce(0) { $0 + $1.duration.secondsEstimated }
        func meters(_ b: SessionEditorBlock) -> Int {
            if case .distance(let m) = b.duration { m } else { b.duration.secondsEstimated * 500 / 130 }
        }
        d.duration = "≈ \(seconds / 60) min"
        d.distance = RWFormat.meters(blocks.reduce(0) { $0 + meters($1) })
        d.distanceWork = RWFormat.meters(blocks.filter { $0.kind == .work }.reduce(0) { $0 + meters($1) })
        d.instructions = draft.instruction.isEmpty ? nil : draft.instruction
    }

    // MARK: Session Editor

    func editorDraft(for id: UUID) -> SessionEditorDraft? {
        guard let s = session(id), let d = detail(for: id) else { return nil }
        if let draft = s.draft { return draft }
        let reference = 124.0
        func block(_ k: SessionEditorKind, _ dur: SessionEditorDuration, _ t: SessionEditorTarget? = nil) -> SessionEditorBlock {
            SessionEditorBlock(kind: k, duration: dur, target: t)
        }
        let items: [SessionEditorItem] = switch s.shape {
        case .intervals(let reps, let meters):
            [.block(block(.warmup, .time(seconds: 600))),
             .repeatGroup(id: UUID(), times: reps, blocks: [block(.work, .distance(meters: meters), .pace(from: 2, to: 4)),
                                                           block(.rest, .time(seconds: 120))]),
             .block(block(.cooldown, .time(seconds: 480)))]
        case .steady(let minutes):
            [.block(block(.warmup, .time(seconds: 300))),
             .block(block(.work, .time(seconds: minutes * 60), .heartRateZone(2))),
             .block(block(.cooldown, .time(seconds: 300)))]
        case .test, .rest:
            [.block(block(.warmup, .time(seconds: 720))),
             .block(block(.work, .distance(meters: 2000))),
             .block(block(.cooldown, .time(seconds: 360)))]
        }
        let time = Cal.cal.date(bySettingHour: 6, minute: 30, second: 0, of: s.date) ?? s.date
        return SessionEditorDraft(name: s.fullName, date: s.date, timeOfDay: time, instruction: d.instructions ?? "",
                                  items: items, done: s.status == .done, paceReference: reference)
    }

    // MARK: Reschedule

    func rescheduleSession(for id: UUID) -> RescheduleSessionSession? {
        guard let s = session(id) else { return nil }
        return RescheduleSessionSession(name: s.fullName, origin: s.date, timeOfDay: RWFormat.time(minutes: 6 * 60 + 30), isTest: s.isTest)
    }
    func busyDays(excluding id: UUID?) -> Set<Date> {
        Set(sessions.filter { $0.id != id }.map { Cal.cal.startOfDay(for: $0.date) })
    }

    // MARK: Today

    var todaySessionID: UUID? { sessions.first { !$0.isRest && sameDay($0.date, today) }?.id }

    var todayContent: TodayContent {
        let dateText = RWFormat.fullDate(today)
        guard let plan else {
            var c = TodayMock.noPlan; c.dateText = dateText; return c
        }
        let start = Cal.weekStart(of: today)
        let week = (0..<7).compactMap { Cal.cal.date(byAdding: .day, value: $0, to: start) }
        let weekSessions = sessions.filter { !$0.isRest && Cal.weekStart(of: $0.date) == start }
        let planned = weekSessions.count
        let done = weekSessions.filter { $0.status == .done || $0.status == .partial }.count
        let skipped = weekSessions.filter { $0.status == .skipped }.count
        var adherence = String(localized: "\(done) of \(planned) completed")
        if skipped > 0 { adherence += " · " + String(localized: "\(skipped) skipped") }

        let strip = week.map { day -> TodayWeekDay in
            let s = weekSessions.first { sameDay($0.date, day) }
            let marker: TodayDayMarker = switch s?.status {
            case .done: .done
            case .partial: .partial
            case .skipped: .skipped
            case .pending: s?.isTest == true ? .test : .pending
            case nil: .none
            }
            return TodayWeekDay(letter: RWFormat.weekdayLetter(Cal.cal.component(.weekday, from: day)), number: Cal.cal.component(.day, from: day),
                                marker: marker, isToday: sameDay(day, today))
        }

        let state: TodayState
        if let s = weekSessions.first(where: { sameDay($0.date, today) }), s.status != .skipped,
           let detail = detail(for: s.id) {
            let t = todaySession(s, detail: detail, plan: plan)
            state = s.status == .pending ? (s.isTest ? .test(t) : .pending(t)) : .done(t)
        } else {
            let next = sorted.first { !$0.isRest && $0.status == .pending && $0.date > today }
            state = .rest(TodayNextSession(
                title: next?.fullName ?? String(localized: "No Session scheduled"),
                when: next.map { RWFormat.fullDate($0.date) } ?? ""))
        }
        return TodayContent(dateText: dateText, state: state, suggestion: missedSuggestion(weekSessions, week: week),
                            week: strip, adherence: adherence, showsWeek: true)
    }

    private func missedSuggestion(_ weekSessions: [PlanActionsSession], week: [Date]) -> TodaySuggestion? {
        guard let missed = weekSessions.sorted(by: { $0.date < $1.date })
            .first(where: { $0.status == .pending && $0.date < today }) else { return nil }
        let free = week.first { day in day > today && !weekSessions.contains { sameDay($0.date, day) } }
        return TodaySuggestion(
            tone: .caution, icon: "calendar.badge.exclamationmark",
            title: String(localized: "You missed \(Cal.long(missed.date))’s \(missed.title)"),
            body: free.map { String(localized: "\(RWFormat.capitalizedFirst(Cal.long($0))) is free this week.") } ?? String(localized: "No free days this week."),
            primary: free.map { String(localized: "Move to \(Cal.long($0))") } ?? String(localized: "Reschedule"), secondary: String(localized: "Skip"))
    }

    private func todaySession(_ s: PlanActionsSession, detail: SessionDetailDate, plan: PlanActionsPlan) -> TodaySession {
        let n = weekNumber(of: s.date)
        let blocks = detail.blocksExpanded.map { b -> TodayBlock in
            let kind: TodayBlockKind = switch b.kind {
            case .warmup: .warmup
            case .work: .work
            case .rest: .rest
            case .cooldown: .cooldown
            }
            return TodayBlock(kind: kind, weight: max(b.seconds / 60, 1))
        }
        let targets = (detail.blocksExpanded.first { $0.kind == .work }?.targets ?? [])
            .map { TodayTarget(name: $0.name, value: $0.value) }
        return TodaySession(
            title: detail.title, eyebrow: String(localized: "Week \(n) of \(plan.totalWeeks) · \(plan.phase(ofWeek: n).name)"),
            duration: detail.duration, distance: detail.distance, blocks: blocks, targets: targets, isTest: s.isTest)
    }
}
