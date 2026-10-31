import SwiftUI

/// Onboarding steps (docs/telas.md, screen 1).
enum OnboardingStep: Int, CaseIterable {
    case welcome, health, hrProfile, rower, calendar, referencePace, firstPlan

    var isSkippable: Bool { self == .rower || self == .calendar }
}

enum OnboardingPermission: Equatable {
    case undetermined, granted, denied
}

enum OnboardingReferenceChoice: Equatable {
    case testSession, manualTime
}

/// Heart Rate Zone computed from heart rate reserve (Karvonen).
struct OnboardingHRZone: Identifiable {
    let id: Int          // 1...5
    let lower: Int
    let upper: Int
    var label: String { "Z\(id)" }

    var color: Color {
        switch id {
        case 1: RW.Palette.zone1
        case 2: RW.Palette.zone2
        case 3: RW.Palette.zone3
        case 4: RW.Palette.zone4
        default: RW.Palette.zone5
        }
    }

    static func zones(resting: Int, maxHR: Int) -> [OnboardingHRZone] {
        let reserve = max(maxHR - resting, 1)
        let cuts = [0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
        return (1...5).map { z in
            let lo = resting + Int((Double(reserve) * cuts[z - 1]).rounded())
            let hi = resting + Int((Double(reserve) * cuts[z]).rounded())
            return OnboardingHRZone(id: z, lower: z == 1 ? lo : lo + 1, upper: hi)
        }
    }
}
