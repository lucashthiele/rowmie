import Foundation

enum AjustesAppearance: String, CaseIterable, Identifiable {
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

enum AjustesHealthStatus {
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

enum AjustesWatchStatus {
    case paired, notPaired
    var label: String { self == .paired ? "Pareado" : "Não pareado" }
}

/// Destinos de push a partir de Ajustes (telas 20–24 e 13).
enum AjustesDestination: Hashable {
    case profileZones, referencePace, rower, watch, voiceCues, healthPermissions, calendar, backup, exportImport
}

struct AjustesState {
    var restingHRSummary: String = "FC máx. 188 bpm · Z1–Z5"
    var referencePace: String = "2:05 /500 m"
    var rowerName: String? = "Bolin HCJ-CK06"
    var watchStatus: AjustesWatchStatus = .paired
    var voiceCuesOn: Bool = true
    var health: AjustesHealthStatus = .authorized
    var calendarSummary: String = "Ativo · 18:30"
    /// nil = sem backup configurado.
    var backupLastDate: String? = "Hoje, 07:12"
    var version: String = "1.0 (1)"
    var daysUntilExpiry: Int = 5
}

enum AjustesMock {
    static let normal = AjustesState()
    static let empty = AjustesState(
        rowerName: nil, watchStatus: .notPaired, voiceCuesOn: false, health: .notDetermined,
        calendarSummary: "Desligado", backupLastDate: nil, daysUntilExpiry: 7)
    static let expiring = AjustesState(health: .denied, daysUntilExpiry: 1)
}
