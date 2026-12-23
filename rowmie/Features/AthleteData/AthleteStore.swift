import Foundation
import Observation

/// Source of truth for the athlete: profile (HR + zones), Reference Pace (+ history) and app settings.
/// Persisted through `DocumentStore` at `athlete/profile`, `athlete/referencePace` and `athlete/settings`.
/// `appearance` and `didFinishOnboarding` are mirrored in `UserDefaults` (synchronous) so the first frame
/// has the right theme / onboarding state before the async load finishes.
@MainActor
@Observable
final class AthleteStore {
    var profile: ProfileHRZonesProfile? { didSet { scheduleSave(.profile) } }
    var referencePace: AthleteDataReferencePaceDocument? { didSet { scheduleSave(.referencePace) } }

    var appearance: SettingsAppearance { didSet { cacheAppearance(); scheduleSave(.settings) } }
    var didFinishOnboarding: Bool { didSet { cacheOnboarding(); scheduleSave(.settings) } }
    var voiceCues: VoiceCuesState { didSet { scheduleSave(.settings) } }
    var calendar: AthleteDataCalendarPrefs { didSet { scheduleSave(.settings) } }
    var backup: AthleteDataBackupPrefs { didSet { scheduleSave(.settings) } }
    /// Unit picked in Settings; nil follows the region.
    var chosenWeightUnit: AthleteWeightUnit? { didSet { scheduleSave(.settings) } }

    /// True once persisted data has been read (or there is nothing to read).
    var isLoaded = false
    /// True while the saved data could not be read. Nothing is written then, so it is never overwritten.
    var loadFailed = false
    /// Last persistence error, surfaced so the UI can show a non-blocking notice.
    var saveError: String?

    // Persistence
    @ObservationIgnored var persistence: (any DocumentStore)?
    @ObservationIgnored var isRestoring = false
    @ObservationIgnored var saveTasks: [AthleteDataDocumentKind: Task<Void, Never>] = [:]
    @ObservationIgnored private let defaults: UserDefaults

    static let appearanceKey = "appearance"
    static let onboardingKey = "didFinishOnboarding"

    init(defaults: UserDefaults = .standard,
         profile: ProfileHRZonesProfile? = nil,
         referencePace: AthleteDataReferencePaceDocument? = nil,
         settings: AthleteDataSettingsDocument? = nil) {
        self.defaults = defaults
        self.profile = profile
        self.referencePace = referencePace
        if let settings {
            appearance = settings.appearance; didFinishOnboarding = settings.didFinishOnboarding
            voiceCues = settings.voiceCues; calendar = settings.calendar; backup = settings.backup
            chosenWeightUnit = settings.weightUnit
        } else {
            appearance = defaults.string(forKey: Self.appearanceKey).flatMap(SettingsAppearance.init(rawValue:)) ?? .dark
            didFinishOnboarding = defaults.bool(forKey: Self.onboardingKey)
            voiceCues = VoiceCuesState(); calendar = AthleteDataCalendarPrefs(); backup = AthleteDataBackupPrefs()
        }
    }

    // MARK: Derived

    var zones: [ProfileHRZonesZone] { profile?.zones ?? [] }

    var weightUnit: AthleteWeightUnit {
        get { chosenWeightUnit ?? .suggested(for: RWFormat.locale) }
        set { chosenWeightUnit = newValue }
    }

    /// Profile handed to the editor; empty (all missing) until the athlete provides values.
    var profileForEditing: ProfileHRZonesProfile {
        profile ?? ProfileHRZonesProfile(restingHR: nil, restingSource: .missing, maxHR: nil, maxSource: .missing,
                                         age: nil, weightKg: nil, weightSource: .missing)
    }

    var referencePaceCurrent: ReferencePaceCurrent? {
        referencePace.map { ReferencePaceCurrent(time2000: $0.time2000, date: $0.date, source: $0.source) }
    }

    var referencePaceHistory: [ReferencePacePoint] {
        (referencePace?.history ?? []).map { ReferencePacePoint(date: $0.date, paceSeconds: $0.paceSeconds) }
    }

    // MARK: Actions

    func saveProfile(_ new: ProfileHRZonesProfile) { profile = new }

    /// Saves a new Reference Pace: becomes the current value and adds a point to the history.
    /// Persists immediately and returns whether it was written (true when there is no store attached).
    /// Refused while the saved data could not be read: writing would replace the saved history.
    @discardableResult
    func saveReferencePace(time2000: Double, source: ReferencePaceSource = .manual, date: Date = .now) async -> Bool {
        guard !loadFailed else { return false }
        var history = referencePace?.history ?? []
        history.append(AthleteDataPacePoint(date: date, paceSeconds: time2000 / 4))
        referencePace = AthleteDataReferencePaceDocument(time2000: time2000, date: date, source: source, history: history)
        guard let persistence else { return true }
        saveTasks[.referencePace]?.cancel()
        do {
            try await persistence.save(referencePace!, to: AthleteDataDocumentKind.referencePace.ref)
            saveError = nil
            return true
        } catch {
            saveError = error.localizedDescription
            return false
        }
    }

    func setCalendar(_ state: CalendarScheduleState) { calendar = AthleteDataCalendarPrefs(state) }

    func recordBackup(folder: BackupFolder?, lastBackup: Date?) {
        backup = AthleteDataBackupPrefs(folderName: folder?.name, folderLocation: folder?.location, lastBackup: lastBackup)
    }

    /// Stores what the Onboarding collected and marks it finished.
    func completeOnboarding(restingHR: Int, maxHR: Int, age: Int?, useAge: Bool, fromHealth: Bool,
                            publishCalendar: Bool, eventMinutes: Int, referenceTime2000: Double?) async {
        let source: ProfileHRZonesSource = fromHealth ? .health : .manual
        var p = profileForEditing
        p.restingHR = restingHR; p.restingSource = source
        p.maxHR = maxHR; p.maxSource = source
        p.age = age; p.maxMode = useAge ? .age : .heartRate
        profile = p
        calendar.publishEnabled = publishCalendar
        calendar.defaultMinutes = eventMinutes
        if let referenceTime2000 { await saveReferencePace(time2000: referenceTime2000, source: .manual) }
        didFinishOnboarding = true
    }

    // MARK: Summaries (Settings rows)

    var profileSummary: String {
        guard let profile, profile.validationMessage == nil, let max = profile.effectiveMaxHR else { return String(localized: "Not set up") }
        return String(localized: "Max HR \(max) bpm · Z1–Z5")
    }

    var referencePaceSummary: String {
        guard let referencePace else { return String(localized: "Not set") }
        return "\(ReferencePaceFormat.pace(referencePace.pace)) /500 m"
    }

    var calendarSummary: String {
        calendar.publishEnabled ? String(localized: "On · \(AthleteDataFormat.time(minutes: calendar.defaultMinutes))") : String(localized: "Off")
    }

    /// Settings state with the athlete-owned rows filled from live data (other rows keep `base`).
    func settingsState(base: SettingsState = SettingsState()) -> SettingsState {
        var s = base
        s.restingHRSummary = profileSummary
        s.referencePace = referencePaceSummary
        s.voiceCuesOn = voiceCues.enabled
        s.calendarSummary = calendarSummary
        s.backupLastDate = backup.lastBackup.map(AthleteDataFormat.lastBackup)
        return s
    }

    // MARK: Plan card

    /// The Plan screen's Reference Pace card reads from here, not from the Plan snapshot.
    func applyingReference(to state: PlanState) -> PlanState {
        guard case .active(let a) = state else { return state }
        let ref: PlanReferencePace
        if let r = referencePace {
            ref = PlanReferencePace(pace: "\(ReferencePaceFormat.pace(r.pace)) /500 m",
                                    detail: String(localized: "2000 m in \(ReferencePaceFormat.time(r.time2000)) · \(AthleteDataFormat.shortDate(r.date))"))
        } else {
            ref = PlanReferencePace(pace: String(localized: "Not set"), detail: String(localized: "Tap to set"))
        }
        return .active(PlanActive(subtitle: a.subtitle, progressTitle: a.progressTitle,
                                  progressTrailing: a.progressTrailing, weeks: a.weeks, reference: ref, groups: a.groups))
    }

    // MARK: Cache (synchronous)

    private func cacheAppearance() { defaults.set(appearance.rawValue, forKey: Self.appearanceKey) }
    private func cacheOnboarding() { defaults.set(didFinishOnboarding, forKey: Self.onboardingKey) }
}

enum AthleteDataDocumentKind: Hashable {
    case profile, referencePace, settings

    var ref: DocumentRef {
        switch self {
        case .profile: DocumentRef(collection: CloudCollection.athlete, id: "profile")
        case .referencePace: DocumentRef(collection: CloudCollection.athlete, id: "referencePace")
        case .settings: DocumentRef(collection: CloudCollection.athlete, id: "settings")
        }
    }
}
