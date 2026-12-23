import SwiftUI

/// Screen 3 — Workout Prep (sheet presented from Today/Session).
struct WorkoutPrepView: View {
    @State private var viewModel: WorkoutPrepViewModel
    private let onStart: () -> Void
    private let onCancel: () -> Void

    init(viewModel: WorkoutPrepViewModel,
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

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Preparo do Treino").metricLabel()
            Text(viewModel.session?.name ?? "Treino livre")
                .font(.title.bold())
                .foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            if let s = viewModel.session {
                Text(s.summary).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                WorkoutPrepProfile(blocks: s.blocks, label: s.accessibilityProfile)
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

    // MARK: Connections

    private var connections: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Conexões").metricLabel().accessibilityAddTraits(.isHeader)
            WorkoutPrepPill(device: "Remadora", symbol: "figure.rower", kind: rowerKind,
                              detail: rowerDetail, action: viewModel.reconnectRower)
            WorkoutPrepPill(device: "Apple Watch", symbol: "applewatch", kind: watchKind,
                              detail: watchDetail, action: viewModel.reconnectWatch)
        }
    }

    private var rowerKind: WorkoutPrepPill.Kind {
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
    private var watchKind: WorkoutPrepPill.Kind {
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
        case .appNotOpen: "Rowmie fechado · toque para reconectar"
        }
    }

    // MARK: Notices

    @ViewBuilder private var notices: some View {
        VStack(spacing: RW.Space.s3) {
            switch viewModel.rower {
            case .notFound:
                WorkoutPrepNotice(symbol: "magnifyingglass", tint: RW.Palette.caution, soft: RW.Palette.cautionSoft,
                                    title: "Remadora não encontrada",
                                    message: "Ligue a máquina e feche outros apps que usem a Remadora, como o Kinomap.")
            case .inUse:
                WorkoutPrepNotice(symbol: "exclamationmark.triangle", tint: RW.Palette.caution, soft: RW.Palette.cautionSoft,
                                    title: "Remadora em uso por outro app",
                                    message: "A Remadora aceita uma conexão por vez. Feche o outro app, como o Kinomap, e toque para reconectar.")
            default: EmptyView()
            }
            if case .appNotOpen = viewModel.watch {
                WorkoutPrepNotice(symbol: "applewatch", tint: RW.Palette.info, soft: RW.Palette.infoSoft,
                                    title: "Abra o Rowmie no relógio",
                                    message: "O Apple Watch só envia a FC com o app aberto.")
            }
            if let note = viewModel.watchIsOptionalNote {
                Label(note, systemImage: "info.circle")
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: Footer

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

#Preview("Dark · connected") {
    WorkoutPrepView(viewModel: .init(session: .mock, rower: .connected, watch: .connected(bpm: 72)))
        .preferredColorScheme(.dark)
}
#Preview("Light · searching") {
    WorkoutPrepView(viewModel: .init(session: .mock, rower: .searching, watch: .connecting))
        .preferredColorScheme(.light)
}
#Preview("Dark · Rower in use, Free Workout") {
    WorkoutPrepView(viewModel: .init(session: nil, rower: .inUse, watch: .appNotOpen))
        .preferredColorScheme(.dark)
}
#Preview("Light · not found, XXL") {
    WorkoutPrepView(viewModel: .init(session: .mock, rower: .notFound, watch: .disconnected))
        .preferredColorScheme(.light)
        .dynamicTypeSize(.accessibility3)
}
