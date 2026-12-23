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
                countText: isCurrent ? "\(done) de \(real.count)" : "\(real.count) \(real.count == 1 ? "Sessão" : "Sessões")",
                rows: items.map(row(for:)), isCurrent: isCurrent)
        }
        return .active(PlanActive(
            subtitle: "\(plan.goal) · \(plan.daysPerWeek) dias por semana",
            progressTitle: "Semana \(currentWeek) de \(plan.totalWeeks)",
            progressTrailing: plan.raceText,
            weeks: (1...plan.totalWeeks).map {
                PlanWeekChip(id: $0, phase: plan.phase(ofWeek: $0), isCurrent: $0 == currentWeek, isPast: $0 < currentWeek)
            },
            reference: plan.reference, groups: groups))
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
                       blocks: planBlocks(s.shape), status: displayStatus(s), isRest: s.isRest)
    }

    private func sameDay(_ a: Date, _ b: Date) -> Bool { Cal.cal.isDate(a, inSameDayAs: b) }

    // MARK: Session Detail

    func detail(for id: UUID) -> SessionDetailDate? {
        guard let s = session(id), !s.isRest, let plan else { return nil }
        var d: SessionDetailDate = s.isTest ? .test : .fromPlanRow(row(for: s), week: weekNumber(of: s.date))
        d.date = "\(Cal.long(s.date)), \(Cal.cal.component(.day, from: s.date)) \(Cal.month(s.date))"
        d.week = "Semana \(weekNumber(of: s.date))"
        d.title = s.fullName
        d.isTest = s.isTest
        d.paceReference = plan.reference.pace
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
                target: b.target.map { SessionEditorFormat.target($0, reference: draft.paceReference) },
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
        d.distance = "\(blocks.reduce(0) { $0 + meters($1) }) m"
        d.distanceWork = "\(blocks.filter { $0.kind == .work }.reduce(0) { $0 + meters($1) }) m"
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
        return RescheduleSessionSession(name: s.fullName, origin: s.date, timeOfDay: "06:30", isTest: s.isTest)
    }
    func busyDays(excluding id: UUID?) -> Set<Date> {
        Set(sessions.filter { $0.id != id }.map { Cal.cal.startOfDay(for: $0.date) })
    }

    // MARK: Today

    var todaySessionID: UUID? { sessions.first { !$0.isRest && sameDay($0.date, today) }?.id }

    var todayContent: TodayContent {
        let dateText = Cal.fullFormatter.string(from: today)
        guard let plan else {
            var c = TodayMock.noPlan; c.dateText = dateText; return c
        }
        let start = Cal.weekStart(of: today)
        let week = (0..<7).compactMap { Cal.cal.date(byAdding: .day, value: $0, to: start) }
        let weekSessions = sessions.filter { !$0.isRest && Cal.weekStart(of: $0.date) == start }
        let planned = weekSessions.count
        let done = weekSessions.filter { $0.status == .done || $0.status == .partial }.count
        let skipped = weekSessions.filter { $0.status == .skipped }.count
        var adherence = "\(done) de \(planned) realizadas"
        if skipped > 0 { adherence += " · \(skipped) \(skipped == 1 ? "pulada" : "puladas")" }

        let letters = ["S", "T", "Q", "Q", "S", "S", "D"]
        let strip = week.enumerated().map { i, day -> TodayWeekDay in
            let s = weekSessions.first { sameDay($0.date, day) }
            let marker: TodayDayMarker = switch s?.status {
            case .done: .done
            case .partial: .partial
            case .skipped: .skipped
            case .pending: s?.isTest == true ? .test : .pending
            case nil: .none
            }
            return TodayWeekDay(letter: letters[i], number: Cal.cal.component(.day, from: day),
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
                title: next?.fullName ?? "Nenhuma Sessão agendada",
                when: next.map { Cal.fullFormatter.string(from: $0.date) } ?? ""))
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
            title: "Você perdeu a \(missed.title) de \(Cal.long(missed.date))",
            body: free.map { "\(Cal.long($0).capitalized) está livre nesta semana." } ?? "Sem dias livres nesta semana.",
            primary: free.map { "Mover para \(Cal.long($0))" } ?? "Remarcar", secondary: "Pular")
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
        let targets = (detail.blocksExpanded.first { $0.kind == .work }?.target ?? "")
            .components(separatedBy: " · ").filter { !$0.isEmpty }
            .map { part -> TodayTarget in
                if part.hasPrefix("Pace ") { return TodayTarget(name: "Pace", value: String(part.dropFirst(5))) }
                if part.hasPrefix("FC ") { return TodayTarget(name: "FC", value: String(part.dropFirst(3))) }
                if part.hasSuffix(" spm") { return TodayTarget(name: "Stroke rate", value: part) }
                return TodayTarget(name: "Esforço", value: part.lowercased())
            }
        return TodaySession(
            title: detail.title, eyebrow: "Semana \(n) de \(plan.totalWeeks) · \(plan.phase(ofWeek: n).name)",
            duration: detail.duration, distance: detail.distance, blocks: blocks, targets: targets, isTest: s.isTest)
    }
}
