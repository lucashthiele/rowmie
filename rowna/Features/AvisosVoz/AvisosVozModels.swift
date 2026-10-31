import Foundation

/// Intervalo do resumo periódico.
enum AvisosVozSummaryInterval: Int, CaseIterable, Identifiable, Equatable {
    case min5 = 5, min10 = 10, min15 = 15
    var id: Int { rawValue }
    var label: String { "A cada \(rawValue) min" }
}

struct AvisosVozState: Equatable {
    var enabled = true
    var blockChange = true
    var countdown = true
    var targetDeviation = true
    var periodicSummary = false
    var summaryInterval: AvisosVozSummaryInterval = .min10
    /// Volume da voz em relação à música (0 = música em destaque, 1 = voz em destaque).
    var volume: Double = 0.7
}

enum AvisosVozMock {
    static let on = AvisosVozState()
    static let off = AvisosVozState(enabled: false)
    static let summary = AvisosVozState(periodicSummary: true)
}
