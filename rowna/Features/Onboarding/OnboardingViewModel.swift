import SwiftUI
import Observation

@Observable
final class OnboardingViewModel {
    var step: OnboardingStep = .welcome

    // Permissions (mock; the real integration comes later).
    var health: OnboardingPermission = .undetermined
    var bluetooth: OnboardingPermission = .undetermined
    var calendar: OnboardingPermission = .undetermined
    var bluetoothEnabled = true
    var rowerFound = false
    var isSearchingRower = false

    // Heart rate profile
    var restingHR = 60
    var maxHR = 190
    var ageText = ""
    var useAge = false
    var hrFromHealth = false

    // Calendar
    var eventTime = Calendar.current.date(from: DateComponents(hour: 6, minute: 30)) ?? .now

    // Reference Pace
    var referenceChoice: OnboardingReferenceChoice = .testSession
    var manualMinutes = 8
    var manualSeconds = 0

    var zones: [OnboardingHRZone] { OnboardingHRZone.zones(resting: restingHR, maxHR: effectiveMaxHR) }

    var effectiveMaxHR: Int {
        if useAge, let age = Int(ageText), (10...100).contains(age) { return 220 - age }
        return maxHR
    }

    var hrIsValid: Bool { restingHR >= 30 && effectiveMaxHR > restingHR + 20 }

    var progress: Double { Double(step.rawValue + 1) / Double(OnboardingStep.allCases.count) }

    func next() {
        guard let n = OnboardingStep(rawValue: step.rawValue + 1) else { return }
        withAnimation(.smooth) { step = n }
    }

    func back() {
        guard let p = OnboardingStep(rawValue: step.rawValue - 1) else { return }
        withAnimation(.smooth) { step = p }
    }

    func requestHealth() {
        health = .granted
        hrFromHealth = true
        restingHR = 58
        maxHR = 188
        next()
    }

    func denyHealth() {
        health = .denied
        hrFromHealth = false
        next()
    }

    func searchRower() {
        guard bluetoothEnabled else { return }
        bluetooth = .granted
        isSearchingRower = true
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))
            rowerFound = true
            isSearchingRower = false
        }
    }
}
