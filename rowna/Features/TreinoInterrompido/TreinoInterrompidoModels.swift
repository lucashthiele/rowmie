import SwiftUI

/// Treino salvo continuamente que ficou aberto quando o app fechou.
struct TreinoInterrompidoInfo: Equatable {
    /// Nome da Sessão vinculada; nil = Treino livre.
    let sessionName: String?
    let weekday: String      // "sábado"
    let elapsed: String      // "18:42"

    var title: String { "Treino interrompido" }
    var body: String {
        let nome = sessionName == nil ? "Treino livre" : "Treino"
        return "Seu \(nome) de \(weekday) foi interrompido em \(elapsed). Retome ou encerre."
    }

    static let mock = TreinoInterrompidoInfo(sessionName: "Intervalado 4×500 m", weekday: "sábado", elapsed: "18:42")
    static let mockLivre = TreinoInterrompidoInfo(sessionName: nil, weekday: "sábado", elapsed: "18:42")
}

enum TreinoInterrompidoPhase: Equatable {
    case aguardando           // banner com Retomar / Encerrar
    case confirmandoEncerrar  // pressão longa em andamento / confirmação
    case gravando             // gravando no Apple Health (uma única vez)
    case retomando            // indo ao Preparo
    case encerrado            // gravado; segue ao Resumo
    case erroSaude            // falha ao gravar no Apple Health
}

@MainActor @Observable
final class TreinoInterrompidoViewModel {
    private(set) var phase: TreinoInterrompidoPhase
    let info: TreinoInterrompidoInfo
    /// Garante a gravação única no Apple Health.
    private var gravado = false
    private let gravarNoSaude: () async -> Bool

    var onRetomar: () -> Void = {}
    var onEncerrado: () -> Void = {}

    init(info: TreinoInterrompidoInfo, phase: TreinoInterrompidoPhase = .aguardando,
         gravarNoSaude: @escaping () async -> Bool = { true }) {
        self.info = info
        self.phase = phase
        self.gravarNoSaude = gravarNoSaude
    }

    func retomar() {
        guard phase == .aguardando else { return }
        phase = .retomando
        onRetomar()
    }

    func pedirEncerrar() {
        guard phase == .aguardando else { return }
        phase = .confirmandoEncerrar
    }

    func cancelarEncerrar() {
        if phase == .confirmandoEncerrar { phase = .aguardando }
    }

    func confirmarEncerrar() async {
        guard phase == .confirmandoEncerrar || phase == .erroSaude, !gravado else { return }
        phase = .gravando
        if await gravarNoSaude() {
            gravado = true
            phase = .encerrado
            onEncerrado()
        } else {
            phase = .erroSaude
        }
    }
}
