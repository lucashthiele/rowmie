import Foundation

extension AthleteStore {
    /// Connects the store to persistence and restores saved data.
    /// Nothing saved yet keeps the current (cached) values and persists the settings.
    /// When any document cannot be read, none is applied and nothing is written until a later `attach` succeeds.
    func attach(_ store: any DocumentStore) async {
        persistence = store
        isRestoring = true
        isLoaded = false
        defer { isRestoring = false; isLoaded = true }
        do {
            // Independent documents: read them at the same time, then apply all or none.
            async let profileDoc = store.load(AthleteDataProfileDocument.self, from: AthleteDataDocumentKind.profile.ref)
            async let paceDoc = store.load(AthleteDataReferencePaceDocument.self, from: AthleteDataDocumentKind.referencePace.ref)
            async let settingsDoc = store.load(AthleteDataSettingsDocument.self, from: AthleteDataDocumentKind.settings.ref)
            let (savedProfile, savedPace, savedSettings) = try await (profileDoc, paceDoc, settingsDoc)
            loadFailed = false
            saveError = nil
            // Assigning below triggers didSet -> scheduleSave; `isRestoring` suppresses it.
            if let savedProfile { profile = savedProfile.profile }
            if let savedPace { referencePace = savedPace }
            if let doc = savedSettings {
                appearance = doc.appearance
                didFinishOnboarding = doc.didFinishOnboarding
                voiceCues = doc.voiceCues; calendar = doc.calendar; backup = doc.backup
                chosenWeightUnit = doc.weightUnit
            } else {
                isRestoring = false
                scheduleSave(.settings, immediately: true)
            }
        } catch {
            loadFailed = true
            saveError = error.localizedDescription
        }
    }

    var settingsDocument: AthleteDataSettingsDocument {
        AthleteDataSettingsDocument(appearance: appearance, voiceCues: voiceCues, calendar: calendar,
                                    backup: backup, didFinishOnboarding: didFinishOnboarding, weightUnit: chosenWeightUnit)
    }

    /// Debounced (400 ms) write of one document.
    func scheduleSave(_ kind: AthleteDataDocumentKind, immediately: Bool = false) {
        guard !isRestoring, !loadFailed, let persistence else { return }
        saveTasks[kind]?.cancel()
        let ref = kind.ref
        let write: @MainActor () async throws -> Void
        switch kind {
        case .profile:
            guard let profile else { return }
            let doc = AthleteDataProfileDocument(profile: profile)
            write = { try await persistence.save(doc, to: ref) }
        case .referencePace:
            guard let doc = referencePace else { return }
            write = { try await persistence.save(doc, to: ref) }
        case .settings:
            let doc = settingsDocument
            write = { try await persistence.save(doc, to: ref) }
        }
        saveTasks[kind] = Task { [weak self] in
            if !immediately { try? await Task.sleep(for: .milliseconds(400)) }
            guard !Task.isCancelled else { return }
            do { try await write(); self?.saveError = nil } catch { self?.saveError = error.localizedDescription }
        }
    }
}
