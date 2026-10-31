import Foundation

// MARK: - Personal Records (derived from the records, never stored separately)

struct WorkoutStoreMark {
    let record: WorkoutRecord
    /// Seconds for 500/2000/5000 m; metres for 30 min.
    let value: Double
}

extension WorkoutStore {
    /// Distance (m) of the timed records; nil for the 30 min record.
    static func meters(of kind: ProgressTabPersonalBestDistance) -> Double? {
        switch kind { case .m500: 500; case .m2000: 2000; case .m5000: 5000; case .min30: nil }
    }

    /// Value of `record` for `kind`, extrapolated from its average pace
    /// (exact for a Test Session of that distance, an estimate otherwise). nil = does not qualify.
    static func value(of record: WorkoutRecord, for kind: ProgressTabPersonalBestDistance) -> Double? {
        let distance = Double(record.distanceMeters), duration = record.durationSeconds
        guard distance > 0, duration > 0 else { return nil }
        if let m = meters(of: kind) {
            return distance >= m ? duration * m / distance : nil
        }
        return duration >= 1800 ? distance * 1800 / duration : nil
    }

    private static func isBetter(_ a: Double, than b: Double, _ kind: ProgressTabPersonalBestDistance) -> Bool {
        kind == .min30 ? a > b : a < b
    }

    /// Record-setting marks in chronological order (each one beat the previous best).
    func progression(for kind: ProgressTabPersonalBestDistance) -> [WorkoutStoreMark] {
        var best: Double?
        var out: [WorkoutStoreMark] = []
        for r in records.sorted(by: { $0.date < $1.date }) {
            guard let v = Self.value(of: r, for: kind) else { continue }
            if best == nil || Self.isBetter(v, than: best!, kind) { best = v; out.append(.init(record: r, value: v)) }
        }
        return out
    }

    /// Records a not-yet-stored Workout would break.
    func recordsBroken(by r: WorkoutRecord) -> [String] {
        ProgressTabPersonalBestDistance.allCases.compactMap { kind in
            guard let v = Self.value(of: r, for: kind) else { return nil }
            let previous = progression(for: kind).filter { $0.record.date < r.date }.last
            return previous == nil || Self.isBetter(v, than: previous!.value, kind) ? kind.rawValue : nil
        }
    }

    static func format(_ value: Double, for kind: ProgressTabPersonalBestDistance) -> String {
        kind == .min30 ? "\(WorkoutRecordsFormat.integer(Int(value.rounded()))) m" : WorkoutFormat.pace(value)
    }

    // MARK: Personal Best detail

    func personalBestState(for kind: ProgressTabPersonalBestDistance) -> PersonalBestDetailState {
        let marks = progression(for: kind).map { m in
            PersonalBestDetailMark(id: m.record.id, value: Self.format(m.value, for: kind), date: m.record.date,
                                   sourceWorkout: m.record.name ?? "Treino livre")
        }
        guard let current = marks.last else { return .notRecorded }
        let previous = Array(marks.dropLast().reversed())
        return previous.isEmpty ? .noPrevious(current: current) : .withHistory(current: current, previous: previous)
    }

    // MARK: History

    var historyItems: [WorkoutHistoryItem] {
        records.map {
            WorkoutHistoryItem(id: $0.id, date: $0.date, sessionName: $0.name, distanceMeters: $0.distanceMeters,
                               durationSeconds: Int($0.durationSeconds.rounded()),
                               paceSeconds: Int(($0.averagePace ?? 0).rounded()),
                               status: $0.status == .partial ? .partial : .completed)
        }
    }

    // MARK: Progress

    func progressState(plan: [PlanActionsSession], now: Date = .now) -> ProgressTabState {
        guard !records.isEmpty else { return .empty }
        let cal = PlanActionsCalendar.cal
        let thisWeek = PlanActionsCalendar.weekStart(of: now)
        func weeksAgo(_ d: Date) -> Int {
            (cal.dateComponents([.day], from: PlanActionsCalendar.weekStart(of: d), to: thisWeek).day ?? 0) / 7
        }
        func label(_ w: Int) -> String {
            let start = cal.date(byAdding: .day, value: -7 * w, to: thisWeek)!
            return "\(cal.component(.day, from: start))/\(cal.component(.month, from: start))"
        }
        let byWeek = Dictionary(grouping: records) { weeksAgo($0.date) }

        // Pace: distance-weighted average per week, last 8 weeks, weeks without Workouts left out.
        let pace: [ProgressTabPacePoint] = (0...7).reversed().compactMap { w in
            let list = (byWeek[w] ?? []).filter { $0.distanceMeters > 0 && $0.durationSeconds > 0 }
            let dist = list.reduce(0.0) { $0 + Double($1.distanceMeters) }
            guard dist > 0 else { return nil }
            return ProgressTabPacePoint(weeksAgo: w, seconds: list.reduce(0.0) { $0 + $1.durationSeconds } / dist * 500)
        }
        let volume: [ProgressTabWeekVolume] = (0...7).reversed().map { w in
            let km = (byWeek[w] ?? []).reduce(0.0) { $0 + Double($1.distanceMeters) } / 1000
            return ProgressTabWeekVolume(label: label(w), km: km, isInProgress: w == 0)
        }
        // Adherence: Plan Sessions of each week (up to today) that were done or partial.
        let planWeeks = Dictionary(grouping: plan.filter { !$0.isRest && $0.date <= now }) { weeksAgo($0.date) }
        let adherence: [ProgressTabWeekAdherence] = (0...5).reversed().compactMap { w in
            guard let list = planWeeks[w], !list.isEmpty else { return nil }
            return ProgressTabWeekAdherence(
                label: label(w),
                completed: list.filter { $0.status == .done || $0.status == .partial }.count, planned: list.count)
        }
        let bests: [ProgressTabPersonalBest] = ProgressTabPersonalBestDistance.allCases.map { kind in
            guard let m = progression(for: kind).last else {
                return .init(kind: kind, value: nil, date: nil, isNew: false)
            }
            let isNew = cal.dateComponents([.day], from: m.record.date, to: now).day.map { $0 <= 7 } ?? false
            return .init(kind: kind, value: Self.format(m.value, for: kind),
                         date: WorkoutRecordsFormat.shortDate(m.record.date), isNew: isNew)
        }
        let lastWeek = (byWeek[1] ?? []).reduce(0.0) { $0 + Double($1.distanceMeters) } / 1000
        return .loaded(ProgressTabData(pace: pace, volume: volume, adherence: adherence,
                                       personalBests: bests, lastWeekTotalKm: lastWeek))
    }
}

// MARK: - Formatting

enum WorkoutRecordsFormat {
    private static let grouping: NumberFormatter = {
        let f = NumberFormatter(); f.locale = Locale(identifier: "pt_BR"); f.numberStyle = .decimal; return f
    }()
    static func integer(_ n: Int) -> String { grouping.string(from: NSNumber(value: n)) ?? "\(n)" }

    private static let short: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "pt_BR"); f.dateFormat = "d MMM"; return f
    }()
    static func shortDate(_ d: Date) -> String { short.string(from: d).replacingOccurrences(of: ".", with: "") }

    private static let long: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "pt_BR")
        f.dateFormat = "EEEE, d 'de' MMM. · HH:mm"; return f
    }()
    static func longDate(_ d: Date) -> String { long.string(from: d).capitalized }

    private static let clockFormatter: DateFormatter = {
        let f = DateFormatter(); f.locale = Locale(identifier: "pt_BR"); f.dateFormat = "HH:mm"; return f
    }()
    static func time(_ d: Date) -> String { clockFormatter.string(from: d) }
}
