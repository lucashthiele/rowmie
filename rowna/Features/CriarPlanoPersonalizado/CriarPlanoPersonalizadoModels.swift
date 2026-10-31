import SwiftUI

enum CriarPlanoPersonalizadoTipoBloco: String, CaseIterable {
    case aquecimento, trabalho, descanso, desaquecimento

    var nome: String {
        switch self {
        case .aquecimento: "Aquecimento"
        case .trabalho: "Trabalho"
        case .descanso: "Descanso"
        case .desaquecimento: "Desaquecimento"
        }
    }
    var color: Color {
        switch self {
        case .aquecimento: RW.Palette.blockWarmup
        case .trabalho: RW.Palette.blockWork
        case .descanso: RW.Palette.blockRest
        case .desaquecimento: RW.Palette.blockCooldown
        }
    }
    var intensity: CGFloat {
        switch self {
        case .aquecimento: 0.45
        case .trabalho: 1.0
        case .descanso: 0.22
        case .desaquecimento: 0.35
        }
    }
}

struct CriarPlanoPersonalizadoBloco: Identifiable, Hashable {
    let id = UUID()
    var tipo: CriarPlanoPersonalizadoTipoBloco
    var minutos: Double
}

struct CriarPlanoPersonalizadoSessao: Identifiable, Hashable {
    let id = UUID()
    var nome: String
    /// 0 = segunda … 6 = domingo.
    var dia: Int
    var blocos: [CriarPlanoPersonalizadoBloco] = []
    var ehTeste = false

    var duracaoMinutos: Int { Int(blocos.reduce(0) { $0 + $1.minutos }) }

    /// Cópia com novo id (id é `let`, então reconstruímos).
    func copia(dia novoDia: Int) -> CriarPlanoPersonalizadoSessao {
        var c = CriarPlanoPersonalizadoSessao(nome: nome, dia: novoDia, blocos: blocos.map {
            CriarPlanoPersonalizadoBloco(tipo: $0.tipo, minutos: $0.minutos)
        })
        c.ehTeste = false
        return c
    }
}

struct CriarPlanoPersonalizadoSemana: Identifiable, Hashable {
    let id = UUID()
    var sessoes: [CriarPlanoPersonalizadoSessao] = []
}

enum CriarPlanoPersonalizadoDia {
    static let curto = ["Seg", "Ter", "Qua", "Qui", "Sex", "Sáb", "Dom"]
    static let longo = ["segunda-feira", "terça-feira", "quarta-feira", "quinta-feira", "sexta-feira", "sábado", "domingo"]
}

enum CriarPlanoPersonalizadoEstado: Equatable {
    case editando, salvando, erro(String)
}

@Observable
final class CriarPlanoPersonalizadoViewModel {
    var nome = ""
    var objetivo = ""
    var semanas: [CriarPlanoPersonalizadoSemana] = [CriarPlanoPersonalizadoSemana()]
    var inicio = Calendar.current.startOfDay(for: .now)
    var incluirTeste = true
    var estado: CriarPlanoPersonalizadoEstado = .editando
    var mostrarConfirmacaoEncerrar = false
    var tentouSalvar = false

    let temPlanoAtivo: Bool
    let paceReferenciaSegundos: Int?
    /// Para pré-visualizar o estado de erro.
    let simularErro: Bool

    static let limiteSemanas = 24

    init(temPlanoAtivo: Bool = false, paceReferenciaSegundos: Int? = nil, simularErro: Bool = false) {
        self.temPlanoAtivo = temPlanoAtivo
        self.paceReferenciaSegundos = paceReferenciaSegundos
        self.simularErro = simularErro
        self.incluirTeste = paceReferenciaSegundos == nil
    }

    var testeObrigatorio: Bool { paceReferenciaSegundos == nil }
    var testeAtivo: Bool { testeObrigatorio || incluirTeste }
    var totalSessoes: Int { semanas.reduce(0) { $0 + $1.sessoes.count } }
    var nomeValido: Bool { !nome.trimmingCharacters(in: .whitespaces).isEmpty }
    var temSessao: Bool { totalSessoes > 0 }
    var podeSalvar: Bool { nomeValido && temSessao && estado != .salvando }

    var fim: Date {
        Calendar.current.date(byAdding: .day, value: semanas.count * 7 - 1, to: inicio) ?? inicio
    }

    var paceTexto: String? {
        paceReferenciaSegundos.map { String(format: "%d:%02d /500 m", $0 / 60, $0 % 60) }
    }

    // MARK: Semanas

    func definirSemanas(_ n: Int) {
        let alvo = min(max(n, 1), Self.limiteSemanas)
        if alvo > semanas.count {
            semanas += (semanas.count..<alvo).map { _ in CriarPlanoPersonalizadoSemana() }
        } else if alvo < semanas.count {
            semanas.removeLast(semanas.count - alvo)
        }
    }

    func duplicarSemana(_ id: UUID) {
        guard semanas.count < Self.limiteSemanas, let i = semanas.firstIndex(where: { $0.id == id }) else { return }
        let copia = CriarPlanoPersonalizadoSemana(sessoes: semanas[i].sessoes.map { $0.copia(dia: $0.dia) })
        semanas.insert(copia, at: i + 1)
    }

    func limparSemana(_ id: UUID) {
        guard let i = semanas.firstIndex(where: { $0.id == id }) else { return }
        semanas[i].sessoes.removeAll()
    }

    func removerSemana(_ id: UUID) {
        guard semanas.count > 1 else { return }
        semanas.removeAll { $0.id == id }
    }

    // MARK: Sessões

    func diasLivres(_ semana: CriarPlanoPersonalizadoSemana) -> [Int] {
        (0..<7).filter { d in !semana.sessoes.contains { $0.dia == d } }
    }

    func adicionarSessao(semana id: UUID, dia: Int) {
        guard let i = semanas.firstIndex(where: { $0.id == id }) else { return }
        semanas[i].sessoes.append(.init(nome: "Nova Sessão", dia: dia))
        semanas[i].sessoes.sort { $0.dia < $1.dia }
    }

    func copiarSessao(_ sessao: CriarPlanoPersonalizadoSessao, semana id: UUID, paraDia dia: Int) {
        guard let i = semanas.firstIndex(where: { $0.id == id }) else { return }
        semanas[i].sessoes.append(sessao.copia(dia: dia))
        semanas[i].sessoes.sort { $0.dia < $1.dia }
    }

    func excluirSessao(_ sessao: UUID, semana id: UUID) {
        guard let i = semanas.firstIndex(where: { $0.id == id }) else { return }
        semanas[i].sessoes.removeAll { $0.id == sessao }
    }

    // MARK: Salvar

    func salvar(onFinish: () -> Void) async {
        tentouSalvar = true
        guard podeSalvar else { return }
        estado = .salvando
        try? await Task.sleep(for: .milliseconds(900))
        if simularErro {
            estado = .erro("Não foi possível salvar o Plano. Seus dados continuam aqui — tente de novo.")
        } else {
            estado = .editando
            onFinish()
        }
    }

    static func mock() -> CriarPlanoPersonalizadoViewModel {
        let vm = CriarPlanoPersonalizadoViewModel(temPlanoAtivo: true, paceReferenciaSegundos: 127)
        vm.nome = "Rumo aos 2000 m"
        vm.objetivo = "Baixar 10 s no 2000 m até dezembro"
        let intervalado: [CriarPlanoPersonalizadoBloco] = [
            .init(tipo: .aquecimento, minutos: 10), .init(tipo: .trabalho, minutos: 4), .init(tipo: .descanso, minutos: 2),
            .init(tipo: .trabalho, minutos: 4), .init(tipo: .descanso, minutos: 2), .init(tipo: .trabalho, minutos: 4),
            .init(tipo: .desaquecimento, minutos: 8),
        ]
        let leve: [CriarPlanoPersonalizadoBloco] = [
            .init(tipo: .aquecimento, minutos: 8), .init(tipo: .trabalho, minutos: 30), .init(tipo: .desaquecimento, minutos: 6),
        ]
        vm.semanas = [
            .init(sessoes: [.init(nome: "Intervalado", dia: 1, blocos: intervalado), .init(nome: "Base leve", dia: 4, blocos: leve)]),
            .init(sessoes: [.init(nome: "Base leve", dia: 1, blocos: leve), .init(nome: "Nova Sessão", dia: 5)]),
            .init(),
        ]
        return vm
    }
}
