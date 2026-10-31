import SwiftUI

@Observable
final class CriarPlanoCatalogoViewModel {
    // Contexto (mock local; o app real injeta estes valores)
    var temPlanoAtivo: Bool
    var paceReferenciaSegundos: Int?
    var calendarioAtivado: Bool

    // Escolhas
    var modelo: CriarPlanoCatalogoModelo?
    var frequencia = 3
    var dias: Set<Int> = []              // Calendar weekday: 1 = domingo … 7 = sábado
    var data = Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now
    var incluirSessaoTeste = true
    var paceManual = false
    var paceManualSegundos = 127

    var path: [CriarPlanoCatalogoPasso] = []
    var criacao: CriarPlanoCatalogoCriacao = .ocioso
    var confirmandoEncerrar = false

    init(temPlanoAtivo: Bool = true, paceReferenciaSegundos: Int? = nil, calendarioAtivado: Bool = true) {
        self.temPlanoAtivo = temPlanoAtivo
        self.paceReferenciaSegundos = paceReferenciaSegundos
        self.calendarioAtivado = calendarioAtivado
    }

    func escolher(_ m: CriarPlanoCatalogoModelo) {
        guard modelo?.id != m.id else { return }
        modelo = m
        frequencia = m.frequenciaPadrao
        dias = Self.diasPadrao(m.frequenciaPadrao)
    }

    static func diasPadrao(_ n: Int) -> Set<Int> {
        switch n {
        case 2: [3, 6]
        case 3: [2, 4, 6]
        default: [2, 3, 5, 6]
        }
    }

    func mudarFrequencia(_ n: Int) {
        frequencia = n
        if dias.count > n { dias = Set(dias.sorted().prefix(n)) }
    }

    func alternarDia(_ d: Int) {
        if dias.contains(d) { dias.remove(d) } else if dias.count < frequencia { dias.insert(d) }
    }

    var diasOrdenados: [Int] { dias.sorted() }
    var diasCompletos: Bool { dias.count == frequencia }

    // Datas
    private var hoje: Date { Calendar.current.startOfDay(for: .now) }

    var inicio: Date {
        guard let m = modelo else { return data }
        if m.dataTipo == .inicio { return data }
        return Calendar.current.date(byAdding: .weekOfYear, value: -m.semanas, to: data) ?? data
    }
    var fim: Date {
        guard let m = modelo else { return data }
        if m.dataTipo == .prova { return data }
        return Calendar.current.date(byAdding: .weekOfYear, value: m.semanas, to: data) ?? data
    }
    var datasValidas: Bool {
        guard let m = modelo else { return false }
        return m.dataTipo == .inicio ? data >= hoje : inicio >= hoje
    }
    var erroDatas: String? {
        guard let m = modelo, !datasValidas else { return nil }
        return m.dataTipo == .inicio
            ? "A data de início já passou. Escolha hoje ou uma data futura."
            : "A prova está perto demais: este modelo precisa de \(m.semanas) semanas. Escolha uma data mais distante."
    }

    // Pace
    var paceValido: Bool { !(paceReferenciaSegundos == nil && paceManual && !(90...200).contains(paceManualSegundos)) }
    var paceEfetivo: Int? { paceReferenciaSegundos ?? (paceManual ? paceManualSegundos : nil) }
    var comecaComSessaoTeste: Bool { paceReferenciaSegundos == nil ? !paceManual : incluirSessaoTeste }

    func proximo(de passo: CriarPlanoCatalogoPasso) -> Bool {
        switch passo {
        case .modelo: modelo != nil
        case .frequencia: diasCompletos
        case .datas: datasValidas
        case .pace: paceValido
        default: true
        }
    }

    func avancar(_ passo: CriarPlanoCatalogoPasso) {
        let next: CriarPlanoCatalogoPasso? = switch passo {
        case .modelo: .frequencia
        case .frequencia: .datas
        case .datas: .pace
        case .pace: .previa
        default: nil
        }
        if let next { path.append(next) }
    }

    func criar(onFinish: @escaping () -> Void) {
        if temPlanoAtivo { confirmandoEncerrar = true } else { confirmarCriacao(onFinish: onFinish) }
    }

    func confirmarCriacao(onFinish: @escaping () -> Void) {
        criacao = .criando
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(600))
            temPlanoAtivo = false
            criacao = .ocioso
            if calendarioAtivado { path.append(.calendario) } else { onFinish() }
        }
    }
}
