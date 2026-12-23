import SwiftUI

@Observable
final class CreatePlanCatalogViewModel {
    // Context (local mock; the real app injects these values)
    var hasPlanActive: Bool
    var paceReferenceSeconds: Int?
    var calendarEnabled: Bool

    // Choices
    var template: CreatePlanCatalogTemplate?
    var frequency = 3
    var days: Set<Int> = []              // Calendar weekday: 1 = Sunday … 7 = Saturday
    var date: Date
    var includeSessionTest = true
    var paceManual = false
    var paceManualSeconds = 127

    /// Commits the chosen options to the PlanStore (wired by the host).
    var onCreate: (CreatePlanCatalogViewModel) -> Void = { _ in }

    var path: [CreatePlanCatalogStep] = []
    var creation: CreatePlanCatalogCreation = .idle
    var confirmingEnd = false

    /// Injectable clock, used to validate the dates.
    @ObservationIgnored private let clock: () -> Date

    init(hasPlanActive: Bool = true, paceReferenceSeconds: Int? = nil, calendarEnabled: Bool = true,
         clock: @escaping () -> Date = { .now }) {
        self.clock = clock
        self.date = Calendar.current.date(byAdding: .day, value: 1, to: clock()) ?? clock()
        self.hasPlanActive = hasPlanActive
        self.paceReferenceSeconds = paceReferenceSeconds
        self.calendarEnabled = calendarEnabled
    }

    func choose(_ m: CreatePlanCatalogTemplate) {
        guard template?.id != m.id else { return }
        template = m
        frequency = m.frequencyDefault
        days = Self.daysDefault(m.frequencyDefault)
    }

    static func daysDefault(_ n: Int) -> Set<Int> {
        switch n {
        case 2: [3, 6]
        case 3: [2, 4, 6]
        default: [2, 3, 5, 6]
        }
    }

    func changeFrequency(_ n: Int) {
        frequency = n
        if days.count > n { days = Set(days.sorted().prefix(n)) }
    }

    func toggleDay(_ d: Int) {
        if days.contains(d) { days.remove(d) } else if days.count < frequency { days.insert(d) }
    }

    var daysSorted: [Int] { days.sorted { RWFormat.position(ofWeekday: $0) < RWFormat.position(ofWeekday: $1) } }
    var daysComplete: Bool { days.count == frequency }

    // Dates
    private var today: Date { Calendar.current.startOfDay(for: clock()) }

    var start: Date {
        guard let m = template else { return date }
        if m.dateKind == .start { return date }
        return Calendar.current.date(byAdding: .weekOfYear, value: -m.weeks, to: date) ?? date
    }
    var end: Date {
        guard let m = template else { return date }
        if m.dateKind == .race { return date }
        return Calendar.current.date(byAdding: .weekOfYear, value: m.weeks, to: date) ?? date
    }
    var datesValid: Bool {
        guard let m = template else { return false }
        return m.dateKind == .start ? date >= today : start >= today
    }
    var errorDates: String? {
        guard let m = template, !datesValid else { return nil }
        return m.dateKind == .start
            ? String(localized: "The start date has passed. Choose today or a future date.")
            : String(localized: "The race is too close: this template needs \(m.weeks) weeks. Choose a later date.")
    }

    // Pace
    var paceValid: Bool { !(paceReferenceSeconds == nil && paceManual && !(90...200).contains(paceManualSeconds)) }
    var paceEffective: Int? { paceReferenceSeconds ?? (paceManual ? paceManualSeconds : nil) }
    var startsWithSessionTest: Bool { paceReferenceSeconds == nil ? !paceManual : includeSessionTest }

    func next(from step: CreatePlanCatalogStep) -> Bool {
        switch step {
        case .template: template != nil
        case .frequency: daysComplete
        case .dates: datesValid
        case .pace: paceValid
        default: true
        }
    }

    func advance(_ step: CreatePlanCatalogStep) {
        let next: CreatePlanCatalogStep? = switch step {
        case .template: .frequency
        case .frequency: .dates
        case .dates: .pace
        case .pace: .previa
        default: nil
        }
        if let next { path.append(next) }
    }

    func create(onFinish: @escaping () -> Void) {
        if hasPlanActive { confirmingEnd = true } else { confirmCreation(onFinish: onFinish) }
    }

    func confirmCreation(onFinish: @escaping () -> Void) {
        creation = .creating
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(600))
            onCreate(self)
            hasPlanActive = false
            creation = .idle
            if calendarEnabled { path.append(.calendar) } else { onFinish() }
        }
    }
}
