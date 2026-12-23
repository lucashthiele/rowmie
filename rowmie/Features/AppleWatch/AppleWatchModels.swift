import SwiftUI

/// Screen 25 — Apple Watch app states (heart rate sensor, ADR 0001).
enum AppleWatchState: Equatable {
    /// Waiting for the iPhone to start the workout session.
    case waiting
    /// Active session, sending heart rate to the iPhone. `bpm` nil = sensor has no reading yet.
    case sending(bpm: Int?)
    /// iPhone/connection lost during the session; heart rate is stored and resent on reconnect.
    case noConnection(bpm: Int?)
    /// Heart rate sensor without permission (HealthKit denied).
    case noPermission
}

enum AppleWatchMock {
    static let states: [AppleWatchState] = [
        .waiting, .sending(bpm: 148), .sending(bpm: nil), .noConnection(bpm: 152), .noPermission,
    ]
}

/// Local tokens (no UIKit) — mirror the dark values of `RW.Palette`,
/// since the watchOS target does not share `rowmie/Shared/RWTheme.swift` (it uses UIKit).
enum AppleWatchTheme {
    static let bg = Color(red: 0x0a / 255, green: 0x0d / 255, blue: 0x0f / 255)
    static let surface = Color(red: 0x15 / 255, green: 0x19 / 255, blue: 0x1c / 255)
    static let ink = Color(red: 0xf2 / 255, green: 0xf0 / 255, blue: 0xeb / 255)
    static let ink2 = Color(red: 0xa7 / 255, green: 0xb0 / 255, blue: 0xb6 / 255)
    static let accent = Color(red: 1, green: 0x7a / 255, blue: 0x3d / 255)
    static let positive = Color(red: 0x45 / 255, green: 0xd3 / 255, blue: 0x9c / 255)
    static let caution = Color(red: 0xf5 / 255, green: 0xa5 / 255, blue: 0x24 / 255)
    static let danger = Color(red: 1, green: 0x6b / 255, blue: 0x5e / 255)
    static let s1 = 4.0, s2 = 8.0, s3 = 12.0
    static let radius = 16.0
}
