import SwiftUI

/// Estado da conexão com a Remadora (tela 21).
enum RemadoraFase: Equatable {
    case semPareamento
    case procurando
    case conectando
    case conectado
    case desconectado
    case bluetoothDesligado
    case semPermissao
}

/// Campo do Rower Data (FTMS) no diagnóstico.
struct RemadoraCampo: Identifiable, Equatable {
    enum Estado: Equatable { case enviado(String), ausente, aguardando }
    let id: String
    let nome: String
    let estado: Estado
    /// Quando ausente, o app calcula o valor.
    let calculadoPeloApp: Bool
}

@MainActor @Observable
final class RemadoraViewModel {
    var fase: RemadoraFase
    var campos: [RemadoraCampo]
    var diagnosticoAtivo: Bool
    var confirmandoEsquecer = false
    let aparelho = "Bolin HCJ-CK06"

    init(fase: RemadoraFase = .conectado, campos: [RemadoraCampo] = RemadoraViewModel.camposExemplo, diagnosticoAtivo: Bool = true) {
        self.fase = fase
        self.campos = campos
        self.diagnosticoAtivo = diagnosticoAtivo
    }

    var temAparelho: Bool { fase != .semPareamento && fase != .procurando }
    var camposAusentes: Int { campos.filter { $0.estado == .ausente }.count }

    // Mock: ações locais até existir a camada Bluetooth.
    func procurar() {
        fase = .procurando
        Task { try? await Task.sleep(for: .seconds(1.5)); if fase == .procurando { fase = .conectando
            try? await Task.sleep(for: .seconds(1)); if fase == .conectando { fase = .conectado } } }
    }
    func reconectar() { procurar() }
    func esquecer() { fase = .semPareamento }

    nonisolated static let camposExemplo: [RemadoraCampo] = [
        .init(id: "dist", nome: "Distância", estado: .enviado("1 240 m"), calculadoPeloApp: false),
        .init(id: "spm", nome: "Golpes por minuto", estado: .enviado("22"), calculadoPeloApp: false),
        .init(id: "pace", nome: "Pace", estado: .ausente, calculadoPeloApp: true),
        .init(id: "pot", nome: "Potência", estado: .ausente, calculadoPeloApp: true),
        .init(id: "tempo", nome: "Tempo decorrido", estado: .enviado("5:42"), calculadoPeloApp: false),
        .init(id: "fc", nome: "Frequência cardíaca", estado: .ausente, calculadoPeloApp: false),
    ]
}
