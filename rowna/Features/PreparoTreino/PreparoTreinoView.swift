import SwiftUI

/// Tela 3 — Preparo do Treino (sheet a partir de Hoje/Sessão).
struct PreparoTreinoView: View {
    @State private var viewModel: PreparoTreinoViewModel
    private let onStart: () -> Void
    private let onCancel: () -> Void

    init(viewModel: PreparoTreinoViewModel,
         onStart: @escaping () -> Void = {}, onCancel: @escaping () -> Void = {}) {
        _viewModel = State(initialValue: viewModel)
        self.onStart = onStart
        self.onCancel = onCancel
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RW.Space.s6) {
                header
                connections
                notices
            }
            .padding(.horizontal, RW.Space.s4)
            .padding(.top, RW.Space.s6)
            .padding(.bottom, RW.Space.s4)
        }
        .background(RW.Palette.bg)
        .safeAreaInset(edge: .bottom) { footer }
        .animation(.default, value: viewModel.rower)
        .animation(.default, value: viewModel.watch)
    }

    // MARK: Cabeçalho

    private var header: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Preparo do Treino").metricLabel()
            Text(viewModel.session?.name ?? "Treino livre")
                .font(.title.bold())
                .foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            if let s = viewModel.session {
                Text(s.summary).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                PreparoTreinoProfile(blocks: s.blocks, label: s.accessibilityProfile)
                HStack(spacing: RW.Space.s2) {
                    Image(systemName: "dial.medium").accessibilityHidden(true)
                    Text(s.instruction)
                }
                .font(.callout.weight(.medium))
                .foregroundStyle(RW.Palette.ink)
                .accessibilityElement(children: .combine)
            } else {
                Text("Sem Sessão vinculada. Remada e FC são registradas sem Alvo.")
                    .font(.subheadline).foregroundStyle(RW.Palette.ink2)
            }
        }
        .rwCard(RW.Radius.lg, padding: RW.Space.s5)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Conexões

    private var connections: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Conexões").metricLabel().accessibilityAddTraits(.isHeader)
            PreparoTreinoPill(device: "Remadora", symbol: "figure.rower", kind: rowerKind,
                              detail: rowerDetail, action: viewModel.reconnectRower)
            PreparoTreinoPill(device: "Apple Watch", symbol: "applewatch", kind: watchKind,
                              detail: watchDetail, action: viewModel.reconnectWatch)
        }
    }

    private var rowerKind: PreparoTreinoPill.Kind {
        switch viewModel.rower {
        case .connected: .connected
        case .searching, .connecting: .connecting
        case .notFound, .inUse, .disconnected: .disconnected
        }
    }
    private var rowerDetail: String {
        switch viewModel.rower {
        case .connected: "FTMS"
        case .searching: "procurando…"
        case .connecting: "conectando…"
        case .notFound: "não encontrada · toque para reconectar"
        case .inUse: "em uso · toque para reconectar"
        case .disconnected: "toque para reconectar"
        }
    }
    private var watchKind: PreparoTreinoPill.Kind {
        switch viewModel.watch {
        case .connected: .connected
        case .connecting: .connecting
        case .disconnected, .appNotOpen: .disconnected
        }
    }
    private var watchDetail: String {
        switch viewModel.watch {
        case .connected(let bpm): "\(bpm) bpm"
        case .connecting: "conectando…"
        case .disconnected: "toque para reconectar"
        case .appNotOpen: "Rowna fechado · toque para reconectar"
        }
    }

    // MARK: Avisos

    @ViewBuilder private var notices: some View {
        VStack(spacing: RW.Space.s3) {
            switch viewModel.rower {
            case .notFound:
                PreparoTreinoNotice(symbol: "magnifyingglass", tint: RW.Palette.caution, soft: RW.Palette.cautionSoft,
                                    title: "Remadora não encontrada",
                                    message: "Ligue a máquina e feche outros apps que usem a Remadora, como o Kinomap.")
            case .inUse:
                PreparoTreinoNotice(symbol: "exclamationmark.triangle", tint: RW.Palette.caution, soft: RW.Palette.cautionSoft,
                                    title: "Remadora em uso por outro app",
                                    message: "A Remadora aceita uma conexão por vez. Feche o outro app, como o Kinomap, e toque para reconectar.")
            default: EmptyView()
            }
            if case .appNotOpen = viewModel.watch {
                PreparoTreinoNotice(symbol: "applewatch", tint: RW.Palette.info, soft: RW.Palette.infoSoft,
                                    title: "Abra o Rowna no relógio",
                                    message: "O Apple Watch só envia a FC com o app aberto.")
            }
            if let note = viewModel.watchIsOptionalNote {
                Label(note, systemImage: "info.circle")
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: Rodapé

    private var footer: some View {
        VStack(spacing: RW.Space.s2) {
            Button(action: onStart) {
                Text("Começar").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.extraLarge)
            .buttonBorderShape(.capsule)
            .disabled(!viewModel.canStart)
            .accessibilityHint(viewModel.canStart ? "" : "Conecte a Remadora para começar")

            Button(action: onCancel) {
                Text("Cancelar").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(RW.Palette.ink)
            .controlSize(.extraLarge)
            .buttonBorderShape(.capsule)
        }
        .padding(.horizontal, RW.Space.s4)
        .padding(.vertical, RW.Space.s3)
        .background(.bar)
    }
}

#Preview("Escuro · conectado") {
    PreparoTreinoView(viewModel: .init(session: .mock, rower: .connected, watch: .connected(bpm: 72)))
        .preferredColorScheme(.dark)
}
#Preview("Claro · procurando") {
    PreparoTreinoView(viewModel: .init(session: .mock, rower: .searching, watch: .connecting))
        .preferredColorScheme(.light)
}
#Preview("Escuro · Remadora em uso, Treino livre") {
    PreparoTreinoView(viewModel: .init(session: nil, rower: .inUse, watch: .appNotOpen))
        .preferredColorScheme(.dark)
}
#Preview("Claro · não encontrada, XXL") {
    PreparoTreinoView(viewModel: .init(session: .mock, rower: .notFound, watch: .disconnected))
        .preferredColorScheme(.light)
        .dynamicTypeSize(.accessibility3)
}
