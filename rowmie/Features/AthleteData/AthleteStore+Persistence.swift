import Foundation

extension AthleteStore {
    /// Connects the store to persistence and restores saved data.
    /// Nothing saved yet keeps the current (cached) values and persists the settings.
    func attach(_ store: any DocumentStore) async {
        persistence = store
        isRestoring = true
        defer { isRestoring = false; isLoaded = true }
        do {
            if let doc = try await store.load(AthleteDataProfileDocument.self, from: AthleteDataDocumentKind.profile.ref) {
                profile = doc.profile
            }
            if let doc = try await store.load(AthleteDataReferencePaceDocument.self, from: AthleteDataDocumentKind.referencePace.ref) {
                referencePace = doc
            }
            if let doc = try await store.load(AthleteDataSettingsDocument.self, from: AthleteDataDocumentKind.settings.ref) {
                // Assigning below triggers didSet -> scheduleSave; `isRestoring` suppresses it.
                appearance = doc.appearance
                didFinishOnboarding = doc.didFinishOnboarding
                voiceCues = doc.voiceCues; calendar = doc.calendar; backup = doc.backup
                chosenWeightUnit = doc.weightUnit
            } else {
                isRestoring = false
                scheduleSave(.settings, immediately: true)
            }
            saveError = nil
        } catch {
            saveError = error.localizedDescription
        }
    }

    var settingsDocument: AthleteDataSettingsDocument {
        AthleteDataSettingsDocument(appearance: appearance, voiceCues: voiceCues, calendar: calendar,
                                    backup: backup, didFinishOnboarding: didFinishOnboarding, weightUnit: chosenWeightUnit)
    }

    /// Debounced (400 ms) write of one document.
    func scheduleSave(_ kind: AthleteDataDocumentKind, immediately: Bool = false) {
        guard !isRestoring, let persistence else { return }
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
