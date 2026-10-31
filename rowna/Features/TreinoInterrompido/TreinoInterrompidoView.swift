import SwiftUI

/// Tela 5 — Treino interrompido (retomada). Banner em Hoje no próximo launch.
struct TreinoInterrompidoView: View {
    @State private var viewModel: TreinoInterrompidoViewModel

    init(viewModel: TreinoInterrompidoViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        TreinoInterrompidoBanner(viewModel: viewModel)
            .padding(.horizontal, RW.Space.s4)
            .padding(.top, RW.Space.s4)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(RW.Palette.bg)
            .animation(.default, value: viewModel.phase)
    }
}

struct TreinoInterrompidoBanner: View {
    let viewModel: TreinoInterrompidoViewModel

    private var phase: TreinoInterrompidoPhase { viewModel.phase }
    private var isError: Bool { phase == .erroSaude }
    private var fg: Color { isError ? RW.Palette.danger : phase == .encerrado ? RW.Palette.positive : RW.Palette.caution }
    private var bg: Color { isError ? RW.Palette.dangerSoft : phase == .encerrado ? RW.Palette.positiveSoft : RW.Palette.cautionSoft }
    private var icon: String {
        switch phase {
        case .erroSaude: "exclamationmark.triangle.fill"
        case .encerrado: "checkmark"
        default: "figure.rower"
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: icon)
                .font(.body.weight(.semibold)).foregroundStyle(fg)
                .frame(width: 36, height: 36).background(bg, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: RW.Space.s1) {
                Text(title).font(.callout.weight(.semibold)).foregroundStyle(RW.Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text(message).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                actions.padding(.top, RW.Space.s2)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .contain)
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private var title: String {
        switch phase {
        case .confirmandoEncerrar: "Encerrar este Treino?"
        case .gravando: "Gravando no Apple Health…"
        case .retomando: "Retomando…"
        case .encerrado: "Treino encerrado"
        case .erroSaude: "Não foi possível gravar"
        case .aguardando: viewModel.info.title
        }
    }

    private var message: String {
        switch phase {
        case .aguardando: viewModel.info.body
        case .confirmandoEncerrar: "O que foi feito até \(viewModel.info.elapsed) será gravado no Apple Health e você verá o Resumo."
        case .gravando: "Aguarde um instante."
        case .retomando: "Abrindo o Preparo do Treino."
        case .encerrado: "Gravado no Apple Health. Abrindo o Resumo."
        case .erroSaude: "O Treino continua salvo no app. Tente de novo."
        }
    }

    @ViewBuilder private var actions: some View {
        switch phase {
        case .aguardando:
            ViewThatFits(in: .horizontal) {
                HStack(spacing: RW.Space.s2) { principais }
                VStack(alignment: .leading, spacing: RW.Space.s2) { principais }
            }
        case .confirmandoEncerrar:
            ViewThatFits(in: .horizontal) {
                HStack(spacing: RW.Space.s2) { confirmacao }
                VStack(alignment: .leading, spacing: RW.Space.s2) { confirmacao }
            }
        case .gravando, .retomando:
            ProgressView().accessibilityLabel(title)
        case .erroSaude:
            Button("Tentar de novo") { Task { await viewModel.confirmarEncerrar() } }
                .buttonStyle(.bordered).tint(RW.Palette.accent)
                .buttonBorderShape(.capsule).controlSize(.small)
        case .encerrado:
            EmptyView()
        }
    }

    @ViewBuilder private var principais: some View {
        Button("Retomar") { viewModel.retomar() }
            .buttonStyle(.bordered).tint(RW.Palette.accent)
            .buttonBorderShape(.capsule).controlSize(.small)
        Button("Encerrar") { viewModel.pedirEncerrar() }
            .buttonStyle(.bordered).tint(RW.Palette.ink2)
            .buttonBorderShape(.capsule).controlSize(.small)
    }

    @ViewBuilder private var confirmacao: some View {
        Button("Encerrar Treino", role: .destructive) { Task { await viewModel.confirmarEncerrar() } }
            .buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.small)
        Button("Voltar") { viewModel.cancelarEncerrar() }
            .buttonStyle(.bordered).tint(RW.Palette.ink2)
            .buttonBorderShape(.capsule).controlSize(.small)
    }
}

#Preview("Escuro") {
    TreinoInterrompidoView(viewModel: .init(info: .mock)).preferredColorScheme(.dark)
}
#Preview("Claro") {
    TreinoInterrompidoView(viewModel: .init(info: .mock)).preferredColorScheme(.light)
}
#Preview("Treino livre · XXXL") {
    TreinoInterrompidoView(viewModel: .init(info: .mockLivre)).preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility3)
}
#Preview("Confirmar") {
    TreinoInterrompidoView(viewModel: .init(info: .mock, phase: .confirmandoEncerrar)).preferredColorScheme(.dark)
}
#Preview("Gravando") {
    TreinoInterrompidoView(viewModel: .init(info: .mock, phase: .gravando)).preferredColorScheme(.dark)
}
#Preview("Erro Health") {
    TreinoInterrompidoView(viewModel: .init(info: .mock, phase: .erroSaude)).preferredColorScheme(.dark)
}
#Preview("Encerrado") {
    TreinoInterrompidoView(viewModel: .init(info: .mock, phase: .encerrado)).preferredColorScheme(.light)
}
