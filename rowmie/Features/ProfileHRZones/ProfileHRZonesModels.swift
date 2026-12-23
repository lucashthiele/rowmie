import SwiftUI

/// Source of a profile value.
enum ProfileHRZonesSource: String, Codable, Equatable {
    case health, manual, missing
}

/// Apple Health permission status.
enum ProfileHRZonesHealthStatus: Equatable {
    case authorized, denied, loading
}

/// How the maximum heart rate is obtained.
enum ProfileHRZonesMaxMode: String, Codable, CaseIterable, Identifiable {
    case heartRate, age
    var id: String { rawValue }
    var title: String { self == .heartRate ? String(localized: "Max HR") : String(localized: "Age") }
}

struct ProfileHRZonesZone: Identifiable, Equatable {
    let n: Int
    let low: Int
    let high: Int
    var id: Int { n }

    var color: Color {
        switch n {
        case 1: RW.Palette.zone1
        case 2: RW.Palette.zone2
        case 3: RW.Palette.zone3
        case 4: RW.Palette.zone4
        default: RW.Palette.zone5
        }
    }
    var label: String {
        switch n {
        case 1: String(localized: "Recovery")
        case 2: String(localized: "Aerobic")
        case 3: String(localized: "Tempo")
        case 4: String(localized: "Threshold")
        default: String(localized: "Maximum")
        }
    }
    var range: String { "\(low)–\(high) bpm" }
}

/// Editable profile data. nil values = not provided.
struct ProfileHRZonesProfile: Codable, Equatable {
    var restingHR: Int?
    var restingSource: ProfileHRZonesSource
    var maxHR: Int?
    var maxSource: ProfileHRZonesSource
    var age: Int?
    var weightKg: Double?
    var weightSource: ProfileHRZonesSource
    var maxMode: ProfileHRZonesMaxMode = .heartRate

    /// Effective maximum heart rate: provided, or estimated from age (220 − age).
    var effectiveMaxHR: Int? {
        switch maxMode {
        case .heartRate: maxHR
        case .age: age.map { 220 - $0 }
        }
    }

    /// Validation error, if the values do not allow computing the Heart Rate Zones.
    var validationMessage: String? {
        guard let rest = restingHR, let max = effectiveMaxHR else {
            return String(localized: "Enter your resting HR and max HR (or age) to calculate your Heart Rate Zones.")
        }
        if !(30...120).contains(rest) { return String(localized: "Resting HR must be between 30 and 120 bpm.") }
        if !(120...230).contains(max) { return String(localized: "Max HR must be between 120 and 230 bpm.") }
        if max <= rest + 20 { return String(localized: "Max HR must be higher than resting HR.") }
        return nil
    }

    /// Zones by heart rate reserve (Karvonen): 50–60 %, 60–70 %, 70–80 %, 80–90 %, 90–100 %.
    var zones: [ProfileHRZonesZone] {
        guard validationMessage == nil, let rest = restingHR, let max = effectiveMaxHR else { return [] }
        let reserve = Double(max - rest)
        func bpm(_ p: Double) -> Int { rest + Int((reserve * p).rounded()) }
        return (1...5).map { n in
            let lo = 0.4 + 0.1 * Double(n)
            return ProfileHRZonesZone(n: n, low: bpm(lo) + (n == 1 ? 0 : 1), high: bpm(lo + 0.1))
        }
    }
}

enum ProfileHRZonesState: Equatable {
    case ready(health: ProfileHRZonesHealthStatus, profile: ProfileHRZonesProfile)
}

enum ProfileHRZonesMock {
    static let health = ProfileHRZonesState.ready(health: .authorized, profile: ProfileHRZonesProfile(
        restingHR: 54, restingSource: .health, maxHR: 188, maxSource: .health,
        age: 34, weightKg: 72.4, weightSource: .health))
    static let manual = ProfileHRZonesState.ready(health: .authorized, profile: ProfileHRZonesProfile(
        restingHR: 52, restingSource: .manual, maxHR: 190, maxSource: .manual,
        age: 34, weightKg: 72.4, weightSource: .health))
    static let denied = ProfileHRZonesState.ready(health: .denied, profile: ProfileHRZonesProfile(
        restingHR: nil, restingSource: .missing, maxHR: nil, maxSource: .missing,
        age: nil, weightKg: nil, weightSource: .missing))
    static let loading = ProfileHRZonesState.ready(health: .loading, profile: ProfileHRZonesProfile(
        restingHR: nil, restingSource: .missing, maxHR: nil, maxSource: .missing,
        age: nil, weightKg: nil, weightSource: .missing))
}
