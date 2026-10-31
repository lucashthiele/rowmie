import SwiftUI

/// Origem do Pace de referência atual.
enum PaceReferenciaOrigem: Equatable {
    case sessaoTeste
    case manual

    var rotulo: String {
        switch self {
        case .sessaoTeste: "Sessão de teste"
        case .manual: "Informado manualmente"
        }
    }
}

/// Ponto da evolução do Pace de referência (segundos por 500 m).
struct PaceReferenciaPonto: Identifiable, Equatable {
    let id = UUID()
    let data: Date
    let paceSegundos: Double
}

struct PaceReferenciaAtual: Equatable {
    /// Tempo nos 2000 m, em segundos.
    let tempo2000: Double
    let data: Date
    let origem: PaceReferenciaOrigem
    var pace: Double { tempo2000 / 4 }
}

/// Sessão usada como exemplo do antes/depois da recalibração.
struct PaceReferenciaSessaoExemplo: Equatable {
    let nome: String
    /// Alvo relativo ao Pace de referência (segundos a somar ao pace de referência).
    let deslocamento: Double
    func alvo(para pace: Double) -> Double { pace + deslocamento }
}

enum PaceReferenciaFormato {
    /// "2:07,3 /500 m" sem a unidade: m:ss,d
    static func pace(_ s: Double) -> String {
        let decimos = Int((s * 10).rounded())
        return String(format: "%d:%02d,%d", decimos / 600, (decimos / 10) % 60, decimos % 10)
    }
    /// "8:29,2" — tempo dos 2000 m.
    static func tempo(_ s: Double) -> String { pace(s) }
    static func variacao(_ s: Double) -> String {
        let sinal = s < 0 ? "−" : "+"
        return "\(sinal)\(String(format: "%.1f", abs(s)).replacingOccurrences(of: ".", with: ",")) s"
    }
    /// Aceita "8:29", "8:29,2" ou "8:29.2". Devolve segundos.
    static func interpretar(_ texto: String) -> Double? {
        let t = texto.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        let partes = t.split(separator: ":", omittingEmptySubsequences: false)
        guard partes.count == 2, let m = Int(partes[0]), let s = Double(partes[1]),
              s >= 0, s < 60, partes[1].count >= 2 else { return nil }
        return Double(m) * 60 + s
    }
    static let dataCurta: Date.FormatStyle = .dateTime.day().month(.abbreviated).locale(Locale(identifier: "pt_BR"))
}

enum PaceReferenciaFase: Equatable {
    case carregando
    case vazio                 // sem Pace de referência ainda
    case exibindo
    case informando            // campo manual aberto
    case confirmando           // aviso de recalibração com antes/depois
    case salvando
    case testeAgendado         // Sessão de teste agendada
    case erro
}

@MainActor @Observable
final class PaceReferenciaViewModel {
    private(set) var fase: PaceReferenciaFase
    private(set) var atual: PaceReferenciaAtual?
    let historico: [PaceReferenciaPonto]
    let exemplo: PaceReferenciaSessaoExemplo
    var textoManual = ""
    private(set) var novoTempo: Double?
    private(set) var erroCampo: String?
    private let salvar: (Double) async -> Bool

    var onFechar: () -> Void = {}
    var onAgendarTeste: () -> Void = {}

    init(atual: PaceReferenciaAtual?, historico: [PaceReferenciaPonto],
         exemplo: PaceReferenciaSessaoExemplo = .mock, fase: PaceReferenciaFase? = nil,
         salvar: @escaping (Double) async -> Bool = { _ in try? await Task.sleep(for: .milliseconds(600)); return true }) {
        self.atual = atual
        self.historico = historico
        self.exemplo = exemplo
        self.salvar = salvar
        self.fase = fase ?? (atual == nil ? .vazio : .exibindo)
        if let f = fase, f == .confirmando || f == .salvando || f == .erro { novoTempo = 8 * 60 + 24 }
    }

    var variacaoPeriodo: Double? {
        guard let a = historico.first, let b = historico.last, historico.count > 1 else { return nil }
        return b.paceSegundos - a.paceSegundos
    }

    var paceNovo: Double? { novoTempo.map { $0 / 4 } }

    func agendarTeste() { fase = .testeAgendado; onAgendarTeste() }
    func abrirManual() { textoManual = ""; erroCampo = nil; fase = .informando }
    func cancelar() { erroCampo = nil; fase = atual == nil ? .vazio : .exibindo }

    func validarManual() {
        guard let t = PaceReferenciaFormato.interpretar(textoManual), t >= 360, t <= 900 else {
            erroCampo = "Informe um tempo entre 6:00 e 15:00, como 8:29."
            return
        }
        erroCampo = nil
        novoTempo = t
        fase = .confirmando
    }

    func confirmar() async {
        guard let t = novoTempo else { return }
        fase = .salvando
        if await salvar(t) {
            atual = PaceReferenciaAtual(tempo2000: t, data: .now, origem: .manual)
            fase = .exibindo
        } else {
            fase = .erro
        }
    }

    func voltarDoAviso() { fase = .informando }
}

extension PaceReferenciaAtual {
    static let mock = PaceReferenciaAtual(tempo2000: 8 * 60 + 29.2, data: Date(timeIntervalSinceNow: -12 * 86400), origem: .sessaoTeste)
}

extension PaceReferenciaSessaoExemplo {
    static let mock = PaceReferenciaSessaoExemplo(nome: "Intervalado 4×500 m", deslocamento: -2.5)
}

extension Array where Element == PaceReferenciaPonto {
    static var mock: [PaceReferenciaPonto] {
        let pontos: [(Int, Double)] = [(-42, 2 * 60 + 12.8), (-28, 2 * 60 + 10.4), (-12, 2 * 60 + 7.3)]
        return pontos.map { PaceReferenciaPonto(data: Date(timeIntervalSinceNow: Double($0.0) * 86400), paceSegundos: $0.1) }
    }
}
