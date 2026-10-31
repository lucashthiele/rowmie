import Foundation

/// Estado da tela Backup.
enum BackupState: Equatable {
    /// Nenhuma pasta escolhida: os dados só existem neste aparelho.
    case semBackup
    /// Pasta escolhida; `lastBackup` é nil se ainda não houve backup.
    case configurado(BackupFolder, lastBackup: Date?)
    /// Backup ou importação em andamento.
    case executando(BackupFolder, BackupOperation)
    /// Falha na última operação (ex.: pasta inacessível).
    case erro(BackupFolder, BackupFailure)
}

struct BackupFolder: Equatable {
    var name: String
    var location: String
}

enum BackupOperation: Equatable {
    case exportando, importando

    var label: String {
        switch self {
        case .exportando: "Fazendo backup…"
        case .importando: "Importando backup…"
        }
    }
}

enum BackupFailure: Equatable {
    case pastaInacessivel
    case arquivoInvalido
    case semEspaco

    var title: String {
        switch self {
        case .pastaInacessivel: "Não foi possível acessar a pasta"
        case .arquivoInvalido: "Backup inválido"
        case .semEspaco: "Sem espaço na pasta"
        }
    }

    var message: String {
        switch self {
        case .pastaInacessivel: "Escolha a pasta de novo no app Arquivos. Seus dados continuam neste aparelho."
        case .arquivoInvalido: "O arquivo não parece um backup do Rowna. Seus dados atuais não foram alterados."
        case .semEspaco: "Libere espaço no local escolhido ou escolha outra pasta."
        }
    }
}

enum BackupMock {
    static let folder = BackupFolder(name: "Rowna Backup", location: "iCloud Drive")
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
