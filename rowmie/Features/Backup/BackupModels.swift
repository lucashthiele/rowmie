import Foundation

/// Backup screen state.
enum BackupState: Equatable {
    /// No folder chosen: data exists only on this device.
    case noBackup
    /// Folder chosen; `lastBackup` is nil if no backup has happened yet.
    case configured(BackupFolder, lastBackup: Date?)
    /// Backup or import in progress.
    case running(BackupFolder, BackupOperation)
    /// Last operation failed (e.g. inaccessible folder).
    case failed(BackupFolder, BackupFailure)
}

struct BackupFolder: Equatable {
    var name: String
    var location: String
}

enum BackupOperation: Equatable {
    case exporting, importing

    var label: String {
        switch self {
        case .exporting: String(localized: "Backing up…")
        case .importing: String(localized: "Importing backup…")
        }
    }
}

enum BackupFailure: Equatable {
    case inaccessibleFolder
    case invalidFile
    case noSpace

    var title: String {
        switch self {
        case .inaccessibleFolder: String(localized: "Could not open the folder")
        case .invalidFile: String(localized: "Invalid backup")
        case .noSpace: String(localized: "No space in the folder")
        }
    }

    var message: String {
        switch self {
        case .inaccessibleFolder: String(localized: "Choose the folder again in the Files app. Your data is still on this device.")
        case .invalidFile: String(localized: "This file does not look like a Rowmie backup. Your current data was not changed.")
        case .noSpace: String(localized: "Free up space in the chosen location or choose another folder.")
        }
    }
}

enum BackupMock {
    static let folder = BackupFolder(name: "Rowmie Backup", location: "iCloud Drive")
    static let lastBackup = Date(timeIntervalSinceNow: -3 * 3600)
}

enum BackupFormat {
    static func lastBackup(_ date: Date?) -> String {
        guard let date else { return String(localized: "No backup yet") }
        return RWFormat.shortDateTime(date)
    }
}
