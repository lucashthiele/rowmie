import Foundation

/// Periodic summary interval.
enum VoiceCuesSummaryInterval: Int, Codable, CaseIterable, Identifiable, Equatable {
    case min5 = 5, min10 = 10, min15 = 15
    var id: Int { rawValue }
    var label: String { String(localized: "Every \(rawValue) min") }
}

struct VoiceCuesState: Codable, Equatable {
    var enabled = true
    var blockChange = true
    var countdown = true
    var targetDeviation = true
    var periodicSummary = false
    var summaryInterval: VoiceCuesSummaryInterval = .min10
    /// Voice volume relative to the music (0 = music prominent, 1 = voice prominent).
    var volume: Double = 0.7
}

enum VoiceCuesMock {
    static let on = VoiceCuesState()
    static let off = VoiceCuesState(enabled: false)
    static let summary = VoiceCuesState(periodicSummary: true)
}
