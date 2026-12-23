import SwiftUI

/// Rower connection state (screen 21).
enum RowerPhase: Equatable {
    case unpaired
    case searching
    case connecting
    case connected
    case disconnected
    case bluetoothOff
    case noPermission
}

/// Rower Data (FTMS) field in diagnostics.
struct RowerField: Identifiable, Equatable {
    enum Status: Equatable { case sent(String), missing, waiting }
    let id: String
    let name: String
    let status: Status
    /// When missing, the app computes the value.
    let computedByApp: Bool
}

@MainActor @Observable
final class RowerViewModel {
    var phase: RowerPhase
    var fields: [RowerField]
    var diagnosticsEnabled: Bool
    var confirmingForget = false
    let aparelho = "Bolin HCJ-CK06"

    init(phase: RowerPhase = .connected, fields: [RowerField] = RowerViewModel.sampleFields, diagnosticsEnabled: Bool = true) {
        self.phase = phase
        self.fields = fields
        self.diagnosticsEnabled = diagnosticsEnabled
    }

    var hasDevice: Bool { phase != .unpaired && phase != .searching }
    var missingFieldCount: Int { fields.filter { $0.status == .missing }.count }

    // Mock: local actions until the Bluetooth layer exists.
    func search() {
        phase = .searching
        Task { try? await Task.sleep(for: .seconds(1.5)); if phase == .searching { phase = .connecting
            try? await Task.sleep(for: .seconds(1)); if phase == .connecting { phase = .connected } } }
    }
    func reconnect() { search() }
    func forget() { phase = .unpaired }

    nonisolated static let sampleFields: [RowerField] = [
        .init(id: "dist", name: String(localized: "Distance"), status: .sent("1240 m"), computedByApp: false),
        .init(id: "spm", name: String(localized: "Strokes per minute"), status: .sent("22"), computedByApp: false),
        .init(id: "pace", name: String(localized: "Pace"), status: .missing, computedByApp: true),
        .init(id: "pot", name: String(localized: "Power"), status: .missing, computedByApp: true),
        .init(id: "tempo", name: String(localized: "Elapsed time"), status: .sent("5:42"), computedByApp: false),
        .init(id: "fc", name: String(localized: "Heart rate"), status: .missing, computedByApp: false),
    ]
}
