import Foundation
import Testing
@testable import rowmie

@Suite("Weight unit")
struct WeightUnitTests {
    @Test("The suggested unit follows the region", arguments: [
        ("en_US", AthleteWeightUnit.lb), ("en_GB", .kg), ("pt_BR", .kg), ("en_BR", .kg),
    ])
    func suggested(region: String, unit: AthleteWeightUnit) {
        #expect(AthleteWeightUnit.suggested(for: Locale(identifier: region)) == unit)
    }

    @Test("The stored weight is always in kg, whatever the unit shown")
    func conversion() throws {
        withRegion("en_US") {
            #expect(AthleteWeightUnit.lb.text(kg: 72.4) == "159.6 lb")
            #expect(AthleteWeightUnit.kg.text(kg: 72.4) == "72.4 kg")
        }
        withRegion("pt_BR") { #expect(AthleteWeightUnit.kg.text(kg: 72.4) == "72,4 kg") }
        let kg = try #require(AthleteWeightUnit.lb.kg(typed: "160"))
        #expect(abs(kg - 72.5748) < 0.001)
        #expect(AthleteWeightUnit.kg.kg(typed: "72,4") == 72.4)
        #expect(AthleteWeightUnit.kg.kg(typed: "abc") == nil)
    }

    @Test("The chosen unit is saved; settings saved before it existed still load")
    func persistence() async throws {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let documents = MemoryDocumentStore()
        try await documents.save(LegacySettings(), to: AthleteDataDocumentKind.settings.ref)
        let store = AthleteStore(defaults: defaults)
        await store.attach(documents)
        #expect(store.saveError == nil)
        #expect(store.didFinishOnboarding)
        #expect(store.weightUnit == .lb) // the suite runs in the US region

        store.weightUnit = .kg
        await store.saveTasks[.settings]?.value
        let reopened = AthleteStore(defaults: defaults)
        await reopened.attach(documents)
        #expect(reopened.weightUnit == .kg)
    }

    private struct LegacySettings: Codable {
        var version = 1
        var appearance = SettingsAppearance.light
        var voiceCues = VoiceCuesState()
        var calendar = AthleteDataCalendarPrefs()
        var backup = AthleteDataBackupPrefs()
        var didFinishOnboarding = true
        var updatedAt = Date.now
    }
}

@Suite("App language")
struct LanguageTests {
    private func portuguese() throws -> Bundle { try #require(RWLocale.bundle(for: "pt-BR")) }

    @Test("The voice sample is spoken in the app's language", arguments: [
        ("en", "Next Block: four minutes at a Target of two oh five per five hundred.", "en-US"),
        ("pt-BR", "Próximo Bloco: quatro minutos no Alvo de dois minutos e cinco por quinhentos.", "pt-BR"),
        ("de", "Next Block: four minutes at a Target of two oh five per five hundred.", "en-US"),
    ])
    func voice(language: String, text: String, voice: String) {
        let sample = VoiceCuesSpeech.sample(language: language)
        #expect(sample.text == text)
        #expect(sample.voice == voice)
    }

    @Test("Portuguese texts, with singular and plural")
    func plurals() throws {
        let pt = try portuguese(), locale = Locale(identifier: "pt_BR")
        #expect(String(localized: "\(1) Sessions", bundle: pt, locale: locale) == "1 Sessão")
        #expect(String(localized: "\(3) Sessions", bundle: pt, locale: locale) == "3 Sessões")
        #expect(String(localized: "\(1) of \(3) completed", bundle: pt, locale: locale) == "1 de 3 realizadas")
        #expect(String(localized: "\(1) of \(1) intervals on target", bundle: pt, locale: locale) == "1 de 1 tiro no alvo")
        #expect(String(localized: "Steady Row", bundle: pt, locale: locale) == "Rodagem")
    }

    @Test("English texts, with singular and plural")
    func englishPlurals() {
        #expect(String(localized: "\(1) Sessions") == "1 Session")
        #expect(String(localized: "\(3) Sessions") == "3 Sessions")
        #expect(String(localized: "\(1) of \(1) work Blocks completed") == "1 of 1 work Block completed")
        #expect(String(localized: "\(2) of \(4) work Blocks completed") == "2 of 4 work Blocks completed")
    }

    // MARK: Plans saved in Portuguese

    private func reopened(_ plan: PlanActionsPlan) async throws -> PlanStore {
        let documents = MemoryDocumentStore()
        try await documents.save(PlanSnapshot(plan: plan, sessions: [], closedPlans: []), to: PlanStore.snapshotRef)
        let store = PlanStore(clock: { day(2026, 11, 2) })
        await store.attach(documents)
        return store
    }

    private func savedPlan(name: String, goal: String) -> PlanActionsPlan {
        PlanActionsPlan(name: name, goal: goal, start: day(2026, 10, 26), totalWeeks: 8, raceText: "prova 21 dez", daysPerWeek: 3,
                        weekdays: [3, 5, 7], phases: [], reference: PlanReferencePace(pace: "2:07,0 /500 m", detail: "x"),
                        referenceSeconds: 127)
    }

    @Test("What the app wrote in a saved Plan follows the language")
    func generatedPlanTexts() async throws {
        let store = try await reopened(savedPlan(name: "2000 m — melhorar o tempo", goal: "Melhorar o tempo"))
        guard case .active(let a) = store.planState else { Issue.record("expected an active Plan"); return }
        #expect(a.subtitle == "Improve your time · 3 days per week")
        #expect(a.progressTrailing == "race Dec 21")
        #expect(a.reference.pace == "2:07.0 /500 m")
        #expect(store.planEditorModel().name == "2000 m — improve your time")
        // Closing the Plan stores the name shown at that moment.
        store.endPlan()
        #expect(store.closedPlans.first?.name == "2000 m — improve your time")
    }

    @Test("What the athlete typed is never translated")
    func typedPlanTexts() async throws {
        let store = try await reopened(savedPlan(name: "Meu plano", goal: "Melhorar o tempo"))
        #expect(store.plan?.displayName == "Meu plano")
        #expect(store.plan?.displayGoal == "Melhorar o tempo")
    }

    @Test("Renaming a Catalog Plan keeps the typed name; saving without changes keeps it translatable")
    func renamedPlan() async throws {
        let store = try await reopened(savedPlan(name: "2000 m — melhorar o tempo", goal: "Melhorar o tempo"))
        store.applyEdit(name: "2000 m — improve your time", goal: "Improve your time", weeks: [])
        #expect(store.plan?.templateID == "2000")
        store.applyEdit(name: "Meu plano", goal: "Improve your time", weeks: [])
        #expect(store.plan?.templateID == nil)
        #expect(store.plan?.displayName == "Meu plano")
    }

    @Test("Blocks saved in Portuguese get their name in the app's language")
    func savedBlocks() {
        var r = makeRecord(name: "Tiros")
        r.blocks = [.init(name: "Tiro 1", kind: "work", start: 0, end: 60, seconds: 60, averagePace: 127, result: .onTarget),
                    .init(name: "Descanso", kind: "rest", start: 60, end: 90, seconds: 30, averagePace: nil, result: nil),
                    .init(name: "Tiro 2", kind: "work", start: 90, end: 150, seconds: 60, averagePace: 127, result: .onTarget)]
        #expect(r.summaryData().blocks.map(\.name) == ["Interval 1", "Interval 2"])
        #expect(r.detailData().blocks.map(\.name) == ["Interval 1", "Interval 2"])
        #expect(r.detailData().session == "Tiros")
    }
}
