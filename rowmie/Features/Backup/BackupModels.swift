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
        case .exporting: "Fazendo backup…"
        case .importing: "Importando backup…"
        }
    }
}

enum BackupFailure: Equatable {
    case inaccessibleFolder
    case invalidFile
    case noSpace

    var title: String {
        switch self {
        case .inaccessibleFolder: "Não foi possível acessar a pasta"
        case .invalidFile: "Backup inválido"
        case .noSpace: "Sem espaço na pasta"
        }
    }

    var message: String {
        switch self {
        case .inaccessibleFolder: "Escolha a pasta de novo no app Arquivos. Seus dados continuam neste aparelho."
        case .invalidFile: "O arquivo não parece um backup do Rowmie. Seus dados atuais não foram alterados."
        case .noSpace: "Libere espaço no local escolhido ou escolha outra pasta."
        }
    }
}

enum BackupMock {
    static let folder = BackupFolder(name: "Rowmie Backup", location: "iCloud Drive")
    static let lastBackup = Date(timeIntervalSinceNow: -3 * 3600)
}

enum BackupFormat {
    static func lastBackup(_ date: Date?) -> String {
        guard let date else { return "Nenhum backup ainda" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_BR")
        f.dateFormat = "d 'de' MMM 'às' HH:mm"
        return f.string(from: date)
    }
}
