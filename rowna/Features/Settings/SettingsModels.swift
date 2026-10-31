import Foundation

enum SettingsAppearance: String, Codable, CaseIterable, Identifiable {
    case dark, light, system
    var id: String { rawValue }
    var title: String {
        switch self {
        case .dark: "Escuro"
        case .light: "Claro"
        case .system: "Igual ao sistema"
        }
    }
}

enum SettingsHealthStatus {
    case authorized, partial, denied, notDetermined
    var label: String {
        switch self {
        case .authorized: "Permitido"
        case .partial: "Parcial"
        case .denied: "Negado"
        case .notDetermined: "Não solicitado"
        }
    }
    var symbol: String {
        switch self {
        case .authorized: "checkmark.circle.fill"
        case .partial: "exclamationmark.circle.fill"
        case .denied: "xmark.circle.fill"
        case .notDetermined: "questionmark.circle.fill"
        }
    }
}

enum SettingsWatchStatus {
    case paired, notPaired
    var label: String { self == .paired ? "Pareado" : "Não pareado" }
}

/// Push destinations from Settings (screens 20–24 and 13).
enum SettingsDestination: Hashable {
    case profileZones, referencePace, rower, watch, voiceCues, healthPermissions, calendar, backup, exportImport
}

struct SettingsState {
    var restingHRSummary: String = "FC máx. 188 bpm · Z1–Z5"
    var referencePace: String = "2:05 /500 m"
    var rowerName: String? = "Bolin HCJ-CK06"
    var watchStatus: SettingsWatchStatus = .paired
    var voiceCuesOn: Bool = true
    var health: SettingsHealthStatus = .authorized
    var calendarSummary: String = "Ativo · 18:30"
    /// nil = no backup configured.
    var backupLastDate: String? = "Hoje, 07:12"
    var version: String = "1.0 (1)"
    var daysUntilExpiry: Int = 5
}

enum SettingsMock {
    static let normal = SettingsState()
    static let empty = SettingsState(
        rowerName: nil, watchStatus: .notPaired, voiceCuesOn: false, health: .notDetermined,
        calendarSummary: "Desligado", backupLastDate: nil, daysUntilExpiry: 7)
    static let expiring = SettingsState(health: .denied, daysUntilExpiry: 1)
}
