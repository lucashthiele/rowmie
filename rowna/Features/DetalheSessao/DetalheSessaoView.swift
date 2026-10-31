import SwiftUI

/// Tela 7 — Detalhe da Sessão (push no NavigationStack).
struct DetalheSessaoView: View {
    var dados: DetalheSessaoDados = .intervalos
    var onComecar: () -> Void = {}
    var onVerTreino: () -> Void = {}
    var onReagendar: () -> Void = {}
    var onEditar: () -> Void = {}
    var onPular: () -> Void = {}
    var onRemover: () -> Void = {}

    @State private var confirmaRemocao = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RW.Space.s6) {
                cabecalho
                DetalheSessaoPerfil(blocos: dados.blocosExpandidos, descricao: dados.descricaoPerfil)
                metricas
                avisoStatus
                blocos
                if let texto = dados.instrucoes {
                    Text(texto)
                        .font(.callout).foregroundStyle(RW.Palette.ink2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .rwCard()
                }
            }
            .padding(.horizontal, RW.Space.s4)
            .padding(.top, RW.Space.s2)
            .padding(.bottom, RW.Space.s6)
        }
        .background(RW.Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { menuAcoes } }
        .safeAreaInset(edge: .bottom, spacing: 0) { rodape }
        .confirmationDialog("Remover Sessão de teste?", isPresented: $confirmaRemocao, titleVisibility: .visible) {
            Button("Remover", role: .destructive, action: onRemover)
            Button("Cancelar", role: .cancel) {}
        }
    }

    // MARK: Cabeçalho

    private var cabecalho: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Text("\(dados.data) · \(dados.semana)")
                .font(.subheadline).foregroundStyle(RW.Palette.ink2)
            Text(dados.titulo)
                .font(.title.bold()).foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: RW.Space.s2) {
                if dados.status != .pendente { selo(dados.status.nome, dados.status.simbolo, dados.status.cor, dados.status.corFundo, riscado: dados.status == .pulada) }
                if dados.ehTeste { selo("Sessão de teste", "stopwatch", RW.Palette.lake, RW.Palette.lakeSoft) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func selo(_ texto: String, _ simbolo: String, _ cor: Color, _ fundo: Color, riscado: Bool = false) -> some View {
        Label(texto, systemImage: simbolo)
            .font(.footnote.weight(.semibold))
            .strikethrough(riscado)
            .foregroundStyle(cor)
            .padding(.horizontal, RW.Space.s3).padding(.vertical, RW.Space.s1)
            .background(fundo, in: Capsule())
    }

    // MARK: Métricas

    private var metricas: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: RW.Space.s2) { tiles }
                VStack(spacing: RW.Space.s2) { tiles }
            }
        }
    }

    @ViewBuilder private var tiles: some View {
        tile("Duração", dados.duracao)
        tile("Distância", dados.distancia)
        tile("Trabalho", dados.distanciaTrabalho)
    }

    private func tile(_ rotulo: String, _ valor: String) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s1) {
            Text(rotulo).metricLabel()
            Text(valor).metricMD().foregroundStyle(RW.Palette.ink)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard(RW.Radius.md, padding: RW.Space.s3)
        .accessibilityElement(children: .combine)
    }

    // MARK: Avisos por status

    @ViewBuilder private var avisoStatus: some View {
        if dados.ehTeste {
            aviso("stopwatch", RW.Palette.lake, RW.Palette.lakeSoft,
                  "O resultado desta Sessão de teste redefine o Pace de referência" +
                  (dados.paceReferencia.map { " (hoje \($0))." } ?? ". Ainda não há Pace de referência no Plano."))
        }
        if dados.temTreino {
            VStack(alignment: .leading, spacing: RW.Space.s2) {
                Text("Alvos congelados do dia. Eles não mudam se o Pace de referência mudar depois.")
                    .font(.callout).foregroundStyle(RW.Palette.ink2)
                Button(action: onVerTreino) {
                    Label("Ver Detalhe do Treino", systemImage: "chevron.right")
                        .labelStyle(.titleAndIcon).font(.body.weight(.semibold))
                }
                .frame(minHeight: RW.Size.tap, alignment: .leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .rwCard()
        }
        if dados.status == .pulada {
            aviso("minus", RW.Palette.ink2, RW.Palette.surface2,
                  "Você pulou esta Sessão. Dá para reagendar dentro da semana.")
        }
    }

    private func aviso(_ simbolo: String, _ cor: Color, _ fundo: Color, _ texto: String) -> some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: simbolo).foregroundStyle(cor).accessibilityHidden(true)
            Text(texto).font(.callout).foregroundStyle(RW.Palette.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(RW.Space.s4)
        .background(fundo, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // MARK: Blocos

    private var blocos: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                Text("Blocos").font(.title3.weight(.semibold)).foregroundStyle(RW.Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if let ref = dados.paceReferencia {
                    Text("Pace de referência \(ref)")
                        .font(.footnote).foregroundStyle(dados.ehTeste ? RW.Palette.lake : RW.Palette.ink2)
                        .multilineTextAlignment(.trailing)
                }
            }
            DetalheSessaoBlocosLista(itens: dados.itens)
        }
    }

    // MARK: Ações

    private var menuAcoes: some View {
        Menu {
            if dados.status == .pendente || dados.status == .pulada {
                Button("Reagendar", systemImage: "calendar.badge.clock", action: onReagendar)
            }
            if dados.status == .pendente {
                Button("Editar", systemImage: "pencil", action: onEditar)
                Button("Pular", systemImage: "forward", action: onPular)
            }
            if dados.podeRemover {
                Button("Remover", systemImage: "trash", role: .destructive) { confirmaRemocao = true }
            }
        } label: {
            Image(systemName: "ellipsis").frame(minWidth: RW.Size.tap, minHeight: RW.Size.tap)
        }
        .accessibilityLabel("Ações da Sessão")
        .disabled(dados.temTreino && !dados.podeRemover)
    }

    @ViewBuilder private var rodape: some View {
        if dados.podeComecar || dados.status == .pulada {
            VStack(spacing: 0) {
                Button(action: dados.podeComecar ? onComecar : onReagendar) {
                    Label(dados.podeComecar ? "Começar treino" : "Reagendar",
                          systemImage: dados.podeComecar ? "play.fill" : "calendar.badge.clock")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.extraLarge)
                .buttonBorderShape(.capsule)
                .padding(RW.Space.s4)
            }
            .frame(maxWidth: .infinity)
            .background(RW.Palette.bg)
            .overlay(alignment: .top) { Rectangle().fill(RW.Palette.separator).frame(height: 0.5) }
        }
    }
}

// MARK: - Previews

#Preview("Pendente · escuro") {
    NavigationStack { DetalheSessaoView() }.preferredColorScheme(.dark)
}
#Preview("Pendente · claro") {
    NavigationStack { DetalheSessaoView() }.preferredColorScheme(.light)
}
#Preview("Realizada · escuro") {
    NavigationStack { DetalheSessaoView(dados: .realizada) }.preferredColorScheme(.dark)
}
#Preview("Parcial · claro") {
    NavigationStack { DetalheSessaoView(dados: .parcial) }.preferredColorScheme(.light)
}
#Preview("Pulada · escuro") {
    NavigationStack { DetalheSessaoView(dados: .pulada) }.preferredColorScheme(.dark)
}
#Preview("Teste · escuro") {
    NavigationStack { DetalheSessaoView(dados: .teste) }.preferredColorScheme(.dark)
}
#Preview("Teste sem referência · claro") {
    NavigationStack { DetalheSessaoView(dados: .testeSemReferencia) }.preferredColorScheme(.light)
}
#Preview("Dynamic Type XXXL · escuro") {
    NavigationStack { DetalheSessaoView() }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
