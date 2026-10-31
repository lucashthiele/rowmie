import SwiftUI

@Observable
final class EditorSessaoViewModel {
    var fase: EditorSessaoFase
    var rascunho: EditorSessaoRascunho
    var selecao: Set<UUID> = []
    var blocoEmEdicao: EditorSessaoBloco?
    var blocoEhNovo = false
    var tentouSalvar = false

    var onSalvar: (EditorSessaoRascunho) async throws -> Void = { _ in }
    var onFechar: () -> Void = {}

    init(fase: EditorSessaoFase = .editando, rascunho: EditorSessaoRascunho) {
        self.fase = fase
        self.rascunho = rascunho
    }

    var blocosExpandidos: [EditorSessaoBloco] { rascunho.itens.flatMap(\.expandido) }
    var temBlocoDeTrabalho: Bool { blocosExpandidos.contains { $0.tipo == .trabalho } }
    var mostrarErroValidacao: Bool { !temBlocoDeTrabalho && (tentouSalvar || !rascunho.itens.isEmpty) }
    var podeSalvar: Bool {
        !rascunho.nome.trimmingCharacters(in: .whitespaces).isEmpty && temBlocoDeTrabalho && fase != .salvando
    }
    var podeAgrupar: Bool {
        !rascunho.realizada && rascunho.itens.filter { selecao.contains($0.id) }.count >= 1
            && rascunho.itens.filter { selecao.contains($0.id) }.allSatisfy { if case .bloco = $0 { true } else { false } }
    }

    // MARK: Edição da lista

    func novoBloco() {
        blocoEhNovo = true
        blocoEmEdicao = EditorSessaoBloco(tipo: .trabalho, duracao: .distancia(metros: 1000))
    }
    func editar(_ item: EditorSessaoItem) {
        guard case .bloco(let b) = item else { return }
        blocoEhNovo = false
        blocoEmEdicao = b
    }
    func confirmarBloco(_ bloco: EditorSessaoBloco) {
        if blocoEhNovo { rascunho.itens.append(.bloco(bloco)) }
        else if let i = rascunho.itens.firstIndex(where: { $0.id == bloco.id }) { rascunho.itens[i] = .bloco(bloco) }
        blocoEmEdicao = nil
    }
    func duplicar(_ item: EditorSessaoItem) {
        guard let i = rascunho.itens.firstIndex(where: { $0.id == item.id }) else { return }
        let copia: EditorSessaoItem = switch item {
        case .bloco(var b): { b.id = UUID(); return .bloco(b) }()
        case .repeticao(_, let n, let bs): .repeticao(id: UUID(), vezes: n, blocos: bs.map { var c = $0; c.id = UUID(); return c })
        }
        rascunho.itens.insert(copia, at: i + 1)
    }
    func excluir(_ item: EditorSessaoItem) {
        rascunho.itens.removeAll { $0.id == item.id }
        selecao.remove(item.id)
    }
    func mover(de: IndexSet, para: Int) { rascunho.itens.move(fromOffsets: de, toOffset: para) }

    func agrupar(vezes: Int = 2) {
        let escolhidos = rascunho.itens.enumerated().filter { selecao.contains($0.element.id) }
        guard let primeiro = escolhidos.first?.offset else { return }
        let blocos = escolhidos.flatMap { $0.element.expandido }
        rascunho.itens.removeAll { selecao.contains($0.id) }
        rascunho.itens.insert(.repeticao(id: UUID(), vezes: vezes, blocos: blocos), at: min(primeiro, rascunho.itens.count))
        selecao = []
    }
    func ajustarVezes(_ id: UUID, delta: Int) {
        guard let i = rascunho.itens.firstIndex(where: { $0.id == id }),
              case .repeticao(let rid, let n, let bs) = rascunho.itens[i] else { return }
        let novo = min(20, n + delta)
        if novo < 2 { rascunho.itens.replaceSubrange(i...i, with: bs.map { .bloco($0) }) }
        else { rascunho.itens[i] = .repeticao(id: rid, vezes: novo, blocos: bs) }
    }

    func salvar() async {
        tentouSalvar = true
        guard podeSalvar else { return }
        fase = .salvando
        do {
            try await onSalvar(rascunho)
            fase = .editando
            onFechar()
        } catch {
            fase = .erroSalvar
        }
    }
}

extension EditorSessaoViewModel {
    static var mock: EditorSessaoViewModel {
        let aq = EditorSessaoBloco(tipo: .aquecimento, duracao: .tempo(segundos: 600))
        let tr = EditorSessaoBloco(tipo: .trabalho, duracao: .distancia(metros: 1000), alvo: .pace(de: 2, ate: 4))
        let de = EditorSessaoBloco(tipo: .descanso, duracao: .tempo(segundos: 180))
        let ds = EditorSessaoBloco(tipo: .desaquecimento, duracao: .tempo(segundos: 480))
        return EditorSessaoViewModel(rascunho: EditorSessaoRascunho(
            nome: "Intervalado 4×1000", data: .now, horario: .now, instrucao: "Resistência 5 no trabalho, 3 no descanso.",
            itens: [.bloco(aq), .repeticao(id: UUID(), vezes: 4, blocos: [tr, de]), .bloco(ds)],
            realizada: false, paceReferencia: 127.3))
    }
}
