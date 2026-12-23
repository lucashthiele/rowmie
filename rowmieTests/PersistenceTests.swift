import Foundation
import Testing
@testable import rowmie

@Suite("Local files")
struct LocalDocumentStoreTests {
    private struct Note: Codable, Equatable { var text: String; var date: Date }
    private let root = FileManager.default.temporaryDirectory.appending(path: "rowmieTests-\(UUID().uuidString)")
    private let ref = DocumentRef(collection: "notes", id: "a")

    @Test("Save, overwrite, list and delete")
    func lifecycle() async throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let store = LocalDocumentStore(root: root)
        #expect(try await store.load(Note.self, from: ref) == nil)
        #expect(try await store.loadAll(Note.self, in: "notes").isEmpty)

        let note = Note(text: "remada", date: day(2026, 10, 12))
        try await store.save(Note(text: "antiga", date: .distantPast), to: ref)
        try await store.save(note, to: ref)
        try await store.save(note, to: DocumentRef(collection: "outra", id: "b"))

        // Another instance sees the same data, as after relaunching the app.
        let reopened = LocalDocumentStore(root: root)
        #expect(try await reopened.load(Note.self, from: ref) == note)
        #expect(try await reopened.loadAll(Note.self, in: "notes") == [note])

        try await reopened.delete(ref)
        try await reopened.delete(ref)
        #expect(try await store.load(Note.self, from: ref) == nil)
    }

    @Test("By default, documents live in the RowmieStore folder of Application Support")
    func defaultFolder() async throws {
        let collection = "rowmieTests-\(UUID().uuidString)"
        let folder = URL.applicationSupportDirectory.appending(path: "RowmieStore/\(collection)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = LocalDocumentStore()
        let ref = DocumentRef(collection: collection, id: "a")
        try await store.save(Note(text: "remada", date: day(2026, 10, 12)), to: ref)
        #expect(FileManager.default.fileExists(atPath: folder.appending(path: "a.json").path))
    }

    @Test("A corrupt file throws instead of returning no data")
    func corruptFile() async throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let store = LocalDocumentStore(root: root)
        try await store.save(Note(text: "a", date: .now), to: ref)
        try Data("{".utf8).write(to: root.appending(path: "notes/a.json"))
        await #expect(throws: DecodingError.self) { try await store.load(Note.self, from: ref) }
        await #expect(throws: DecodingError.self) { try await store.loadAll(Note.self, in: "notes") }
    }

    @Test("A whole Plan survives being written to disk")
    func planRoundTrip() async throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let disk = LocalDocumentStore(root: root)
        let store = PlanStore()
        await store.attach(disk)
        store.createCustomPlan(name: "Meu plano", goal: "", start: day(2026, 10, 12), weeks: [.init(sessions: [
            .init(name: "Tiros", day: 0, blocks: [.init(kind: .work, minutes: 4)])])], referenceSeconds: 120, includeTest: true)
        await store.saveTask?.value

        let reopened = PlanStore()
        await reopened.attach(LocalDocumentStore(root: root))
        #expect(reopened.plan?.name == "Meu plano")
        #expect(reopened.sessions == store.sessions)
        #expect(reopened.sessions.count == 2)
    }
}

@Suite("Plan persistence")
struct PlanPersistenceTests {
    private let documents = MemoryDocumentStore()

    @Test("First launch has no Plan and saves nothing until one is created")
    func firstLaunch() async throws {
        let store = PlanStore()
        #expect(!store.isLoaded)
        await store.attach(documents)
        #expect(store.isLoaded)
        #expect(store.plan == nil)
        #expect(store.saveError == nil)
        await store.saveTask?.value
        #expect(try await documents.load(PlanSnapshot.self, from: PlanStore.snapshotRef) == nil)

        store.createCustomPlan(name: "Meu plano", goal: "", start: day(2026, 10, 12), weeks: [.init(sessions: [
            .init(name: "Tiros", day: 0, blocks: [.init(kind: .work, minutes: 4)])])], referenceSeconds: 120, includeTest: true)
        await store.saveTask?.value
        #expect(try await documents.load(PlanSnapshot.self, from: PlanStore.snapshotRef)?.plan?.name == "Meu plano")
    }

    @Test("Changes are saved and restored, closed Plans included")
    func restore() async throws {
        let store = PlanStore.preview()
        await store.attach(documents)
        let id = store.sessions[2].id
        store.skip(id)
        await store.saveTask?.value

        let reopened = PlanStore()
        await reopened.attach(documents)
        #expect(reopened.plan?.name == "2000 m — melhorar o tempo")
        #expect(reopened.session(id)?.status == .skipped)
        #expect(reopened.closedPlans.map(\.name) == ["Base 5K – 8 semanas", "Resistência 10K"])
    }

    private func savedPlanName() async throws -> String? {
        try await documents.load(PlanSnapshot.self, from: PlanStore.snapshotRef)?.plan?.name
    }

    private func createPlan(named name: String, in store: PlanStore) async {
        store.createCustomPlan(name: name, goal: "", start: day(2026, 10, 12), weeks: [.init(sessions: [
            .init(name: "Tiros", day: 0, blocks: [.init(kind: .work, minutes: 4)])])], referenceSeconds: 120, includeTest: false)
        await store.saveTask?.value
    }

    @Test("After a failed load the saved Plan is not overwritten, and a successful load brings it back")
    func failedLoadKeepsSavedPlan() async throws {
        let first = PlanStore()
        await first.attach(documents)
        await createPlan(named: "Salvo", in: first)

        documents.failsLoading = true
        let store = PlanStore()
        await store.attach(documents)
        #expect(store.loadFailed)
        await createPlan(named: "Novo", in: store)
        #expect(store.saveError == "sem conexão")
        documents.failsLoading = false
        #expect(try await savedPlanName() == "Salvo")

        await store.attach(documents)
        #expect(!store.loadFailed)
        #expect(store.plan?.name == "Salvo")
        await createPlan(named: "Outro", in: store)
        #expect(try await savedPlanName() == "Outro")
    }

    @Test("An incompatible saved Plan is not overwritten")
    func incompatiblePlan() async throws {
        try await documents.save(["version": 99], to: PlanStore.snapshotRef)
        let store = PlanStore()
        await store.attach(documents)
        #expect(store.loadFailed)
        await createPlan(named: "Novo", in: store)
        #expect(try await documents.load([String: Int].self, from: PlanStore.snapshotRef) == ["version": 99])
    }

    @Test("Load and save failures show up as an error, and the next save clears it")
    func errors() async {
        documents.failsLoading = true
        let store = PlanStore.preview()
        await store.attach(documents)
        #expect(store.saveError == "sem conexão")
        #expect(store.isLoaded)

        documents.failsLoading = false
        await store.attach(documents)
        await store.saveTask?.value
        #expect(store.saveError == nil)

        documents.failsWriting = true
        store.skip(store.sessions[2].id)
        await store.saveTask?.value
        #expect(store.saveError == "sem conexão")

        documents.failsWriting = false
        store.remove(store.sessions[2].id)
        await store.saveTask?.value
        #expect(store.saveError == nil)
    }
}

@Suite("Workout persistence")
struct WorkoutPersistenceTests {
    private let documents = MemoryDocumentStore()
    private let checkpoint = WorkoutCheckpoint(sessionID: nil, sessionName: "Tiros", startedAt: day(2026, 10, 31), updatedAt: day(2026, 10, 31),
                                               elapsed: 1122, distance: nil, currentIndex: 0, blocks: [.init(kind: "work", seconds: 60)],
                                               targetFast: nil, targetSlow: nil, samples: [])

    private func saved() async throws -> [WorkoutRecord] { try await documents.loadAll(WorkoutRecord.self, in: "workouts") }

    @Test("Saved Workouts come back newest first, and a deleted one does not")
    func records() async throws {
        let store = WorkoutStore()
        await store.attach(documents)
        let old = store.add(makeRecord(date: day(2026, 10, 1))), new = store.add(makeRecord(date: day(2026, 10, 20)))
        let removed = store.add(makeRecord(date: day(2026, 10, 10)))
        try await eventually { try await saved().count == 3 }
        store.delete(removed.id)
        try await eventually { try await saved().count == 2 }

        let reopened = WorkoutStore()
        await reopened.attach(documents)
        #expect(reopened.isLoaded)
        #expect(reopened.records.map(\.id) == [new.id, old.id])
        #expect(reopened.record(old.id) == old)
        #expect(reopened.record(removed.id) == nil)
    }

    @Test("An interrupted Workout reappears on relaunch and goes away when resumed")
    func interrupted() async throws {
        let store = WorkoutStore()
        await store.attach(documents)
        store.saveCheckpoint(checkpoint)
        #expect(store.interrupted == nil)
        try await eventually { try await documents.load(WorkoutCheckpoint.self, from: WorkoutStore.checkpointRef) != nil }

        let reopened = WorkoutStore()
        await reopened.attach(documents)
        #expect(reopened.interrupted == checkpoint)
        #expect(reopened.interrupted?.interruptedInfo == InterruptedWorkoutInfo(sessionName: "Tiros", weekday: "sábado", elapsed: "18:42"))
        reopened.markResumed()
        #expect(reopened.interrupted == nil)

        // Finishing the Workout deletes the checkpoint.
        reopened.add(makeRecord())
        try await eventually { try await documents.load(WorkoutCheckpoint.self, from: WorkoutStore.checkpointRef) == nil }
    }

    @Test("Consecutive checkpoints are not written on every reading")
    func checkpointThrottle() async throws {
        let store = WorkoutStore()
        await store.attach(documents)
        store.saveCheckpoint(checkpoint)
        try await eventually { try await documents.load(WorkoutCheckpoint.self, from: WorkoutStore.checkpointRef) != nil }
        var later = checkpoint; later.elapsed = 1123
        store.saveCheckpoint(later)
        try await Task.sleep(for: .milliseconds(100))
        #expect(try await documents.load(WorkoutCheckpoint.self, from: WorkoutStore.checkpointRef)?.elapsed == 1122)
    }

    @Test("After a failed load a new Workout is saved without touching the interrupted one")
    func failedLoadKeepsCheckpoint() async throws {
        try await documents.save(checkpoint, to: WorkoutStore.checkpointRef)
        documents.failsLoading = true
        let store = WorkoutStore()
        await store.attach(documents)
        #expect(store.loadFailed)
        documents.failsLoading = false

        var other = checkpoint; other.elapsed = 5
        store.saveCheckpoint(other)
        let new = store.add(makeRecord())
        try await eventually { try await saved().map(\.id) == [new.id] }
        try await Task.sleep(for: .milliseconds(100))
        #expect(try await documents.load(WorkoutCheckpoint.self, from: WorkoutStore.checkpointRef) == checkpoint)

        await store.attach(documents)
        #expect(!store.loadFailed)
        #expect(store.interrupted == checkpoint)
        #expect(store.records.map(\.id) == [new.id])
        store.clearCheckpoint()
        try await eventually { try await documents.load(WorkoutCheckpoint.self, from: WorkoutStore.checkpointRef) == nil }
    }

    @Test("An unreadable Workout does not hide the interrupted one, and an unreadable checkpoint does not hide the Workouts")
    func independentLoads() async throws {
        try await documents.save(checkpoint, to: WorkoutStore.checkpointRef)
        documents.unreadable = [WorkoutStore.checkpointRef]
        let record = makeRecord()
        try await documents.save(record, to: DocumentRef(collection: CloudCollection.workouts, id: record.id.uuidString))
        let store = WorkoutStore()
        await store.attach(documents)
        #expect(!store.loadFailed)
        #expect(store.records.map(\.id) == [record.id])
        #expect(store.saveError == "sem conexão")
        store.clearCheckpoint()
        try await Task.sleep(for: .milliseconds(100))

        documents.unreadable = []
        try await documents.save(["broken": 1], to: DocumentRef(collection: CloudCollection.workouts, id: "broken"))
        let reopened = WorkoutStore()
        await reopened.attach(documents)
        #expect(reopened.loadFailed)
        #expect(reopened.interrupted == checkpoint)
    }

    @Test("Failures show up as an error without losing the Workout in memory")
    func errors() async throws {
        documents.failsLoading = true
        let store = WorkoutStore()
        await store.attach(documents)
        #expect(store.saveError == "sem conexão")
        documents.failsLoading = false
        await store.attach(documents)
        #expect(store.saveError == nil)
        documents.failsWriting = true
        store.add(makeRecord())
        try await eventually { store.saveError == "sem conexão" }
        #expect(store.records.count == 1)
    }
}

@Suite("Athlete data")
struct AthleteStoreTests {
    private let documents = MemoryDocumentStore()
    private let defaults: UserDefaults

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "rowmieTests-\(UUID().uuidString)"))
    }

    private func finish(_ store: AthleteStore) async { for task in store.saveTasks.values { await task.value } }

    @Test("Onboarding saves profile, calendar and pace, and all of it comes back on relaunch")
    func onboardingRoundTrip() async {
        let store = AthleteStore(defaults: defaults)
        await store.attach(documents)
        #expect(store.profileSummary == "Não configurado")
        #expect(store.referencePaceSummary == "Não definido")
        await store.completeOnboarding(restingHR: 60, maxHR: 190, age: 34, useAge: false, fromHealth: false,
                                       publishCalendar: true, eventMinutes: 450, referenceTime2000: 496)
        store.appearance = .light
        store.voiceCues.enabled = false
        store.recordBackup(folder: .init(name: "Backup", location: "iCloud"), lastBackup: day(2026, 10, 12))
        await finish(store)

        let reopened = AthleteStore(defaults: defaults)
        // Theme and onboarding apply from the first frame, before loading.
        #expect(reopened.appearance == .light)
        #expect(reopened.didFinishOnboarding)
        await reopened.attach(documents)
        #expect(reopened.isLoaded)
        #expect(reopened.profileSummary == "FC máx. 190 bpm · Z1–Z5")
        #expect(reopened.zones.map(\.low) == [125, 139, 152, 165, 178])
        #expect(reopened.referencePaceSummary == "2:04,0 /500 m")
        #expect(reopened.referencePaceCurrent?.source == .manual)
        #expect(reopened.calendarSummary == "Ativo · 07:30")
        #expect(!reopened.voiceCues.enabled)
        #expect(reopened.backup.folderName == "Backup")
    }

    @Test("Each new pace is added to the history")
    func paceHistory() async {
        let store = AthleteStore(defaults: defaults)
        #expect(await store.saveReferencePace(time2000: 520, date: day(2026, 9, 1)))
        await store.attach(documents)
        #expect(await store.saveReferencePace(time2000: 496, source: .testSession, date: day(2026, 10, 12)))
        #expect(store.referencePaceHistory.map(\.paceSeconds) == [130, 124])
        documents.failsWriting = true
        #expect(await store.saveReferencePace(time2000: 480) == false)
        #expect(store.saveError == "sem conexão")
    }

    /// Fills the three documents the way a previous launch would have.
    private func saveAthlete() async {
        let store = AthleteStore(defaults: defaults)
        await store.attach(documents)
        await store.completeOnboarding(restingHR: 60, maxHR: 190, age: 34, useAge: false, fromHealth: false,
                                       publishCalendar: true, eventMinutes: 450, referenceTime2000: 496)
        await finish(store)
    }

    @Test("After a failed load no saved document is overwritten, and a successful load brings them back",
          arguments: [[AthleteDataDocumentKind.profile, .referencePace, .settings], [.profile], [.referencePace], [.settings]])
    func failedLoadKeepsSavedData(unreadable: [AthleteDataDocumentKind]) async throws {
        await saveAthlete()
        documents.unreadable = Set(unreadable.map(\.ref))
        let store = AthleteStore(defaults: defaults)
        await store.attach(documents)
        #expect(store.loadFailed)
        // The Onboarding writes all three documents.
        await store.completeOnboarding(restingHR: 50, maxHR: 170, age: 40, useAge: false, fromHealth: false,
                                       publishCalendar: false, eventMinutes: 600, referenceTime2000: 600)
        #expect(await store.saveReferencePace(time2000: 700) == false)
        await finish(store)
        #expect(store.saveError == "sem conexão")

        documents.unreadable = []
        await store.attach(documents)
        #expect(!store.loadFailed)
        #expect(store.profileSummary == "FC máx. 190 bpm · Z1–Z5")
        #expect(store.referencePaceHistory.map(\.paceSeconds) == [124])
        #expect(store.calendarSummary == "Ativo · 07:30")

        // Writing works again.
        #expect(await store.saveReferencePace(time2000: 480))
        let reopened = AthleteStore(defaults: defaults)
        await reopened.attach(documents)
        #expect(reopened.referencePaceHistory.map(\.paceSeconds) == [124, 120])
    }

    @Test("Load and save failures show up as an error")
    func errors() async {
        documents.failsLoading = true
        let store = AthleteStore(defaults: defaults)
        await store.attach(documents)
        #expect(store.saveError == "sem conexão")
        #expect(store.isLoaded)
        documents.failsLoading = false
        await store.attach(documents)
        await finish(store)
        #expect(store.saveError == nil)
        documents.failsWriting = true
        store.saveProfile(store.profileForEditing)
        await finish(store)
        #expect(store.saveError == "sem conexão")
    }

    @Test("Calendar times with exceptions survive the conversion")
    func calendar() {
        let store = AthleteStore(defaults: defaults)
        #expect(store.calendarSummary == "Desligado")
        let state = CalendarScheduleState(publishEnabled: true, defaultTime: .init(hour: 6, minute: 30),
                                          exceptions: [.sunday: .init(hour: 9, minute: 15)])
        store.setCalendar(state)
        #expect(store.calendar.exceptions == ["6": 555])
        #expect(store.calendar.state == state)
    }

    @Test("Settings screen summaries")
    func settings() {
        let store = AthleteStore(defaults: defaults)
        #expect(store.settingsState().backupLastDate == nil)
        store.recordBackup(folder: nil, lastBackup: day(2025, 10, 12).addingTimeInterval(7 * 3600 + 720))
        let s = store.settingsState()
        #expect(s.restingHRSummary == "Não configurado")
        #expect(s.voiceCuesOn)
        #expect(s.backupLastDate == "12 out, 07:12")
        store.recordBackup(folder: nil, lastBackup: .now)
        #expect(store.settingsState().backupLastDate?.hasPrefix("Hoje, ") == true)
    }

    @Test("The pace card on the Plan screen uses the athlete's pace")
    func planCard() async {
        let store = AthleteStore(defaults: defaults)
        let state = PlanStore.preview().planState
        func card(_ s: PlanState) -> PlanReferencePace? { if case .active(let a) = s { a.reference } else { nil } }
        #expect(card(store.applyingReference(to: state))?.pace == "Não definido")
        await store.saveReferencePace(time2000: 496, date: day(2026, 10, 12))
        #expect(card(store.applyingReference(to: state))?.pace == "2:04,0 /500 m")
        #expect(card(store.applyingReference(to: state))?.detail == "2000 m em 8:16,0 · 12 out")
        #expect(card(store.applyingReference(to: .empty)) == nil)
    }

    @Test("Settings passed at creation take priority over the cache")
    func injectedSettings() {
        var settings = AthleteDataSettingsDocument()
        settings.appearance = .system; settings.didFinishOnboarding = true
        let store = AthleteStore(defaults: defaults, settings: settings)
        #expect(store.appearance == .system)
        #expect(store.didFinishOnboarding)
    }
}
