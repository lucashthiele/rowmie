import SwiftUI

/// Screen 21 — Rower (connection).
struct RowerView: View {
    @State private var viewModel: RowerViewModel

    init(viewModel: RowerViewModel? = nil) {
        _viewModel = State(initialValue: viewModel ?? RowerViewModel())
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: RW.Space.s6) {
                    RowerStatusCard(viewModel: viewModel)
                    if viewModel.phase == .connected || viewModel.phase == .disconnected { diagnostics }
                    RowerNotice(icon: "info.circle.fill", title: "Conexão única",
                                  text: "A Remadora aceita um aparelho por vez. Se outro app ou iPhone estiver conectado, feche-o antes de procurar.",
                                  tint: RW.Palette.info, background: RW.Palette.infoSoft)
                }
                .padding(.horizontal, RW.Space.s4)
                .padding(.vertical, RW.Space.s4)
            }
            .background(RW.Palette.bg)
            .navigationTitle("Remadora")
            .navigationBarTitleDisplayMode(.large)
        }
        .animation(.smooth, value: viewModel.phase)
        .confirmationDialog("Esquecer a Remadora?", isPresented: $viewModel.confirmingForget, titleVisibility: .visible) {
            Button("Esquecer", role: .destructive) { viewModel.forget() }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Você precisará procurar e conectar de novo antes do próximo Treino.")
        }
    }

    @ViewBuilder private var diagnostics: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Toggle(isOn: $viewModel.diagnosticsEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Modo de diagnóstico").font(.headline)
                    Text("Mostra o que a Remadora envia (FTMS).").font(.subheadline).foregroundStyle(RW.Palette.ink2)
                }
            }
            .tint(RW.Palette.accent)
            .frame(minHeight: RW.Size.tap)
            .rwCard()

            if viewModel.diagnosticsEnabled {
                Text("Campos enviados").metricLabel().accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    ForEach(Array(viewModel.fields.enumerated()), id: \.element.id) { i, c in
                        RowerFieldRow(field: c, stale: viewModel.phase == .disconnected)
                        if i < viewModel.fields.count - 1 { Divider().overlay(RW.Palette.separator) }
                    }
                }
                .rwCard(padding: RW.Space.s2)
                if viewModel.missingFieldCount > 0 {
                    Text("Campos ausentes marcados como “app calcula” são derivados da distância e do tempo.")
                        .font(.footnote).foregroundStyle(RW.Palette.ink2)
                }
            }
        }
    }
}

private struct RowerStatusCard: View {
    @Bindable var viewModel: RowerViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s4) {
            HStack(spacing: RW.Space.s3) {
                Image(systemName: "figure.rower").font(.title2).foregroundStyle(RW.Palette.lake)
                    .frame(width: 44, height: 44).background(RW.Palette.lakeSoft, in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.hasDevice ? viewModel.aparelho : "Nenhuma Remadora").font(.headline)
                    RowerPill(phase: viewModel.phase)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)

            Text(descriptionText).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)

            actions
        }
        .rwCard(RW.Radius.md)
    }

    private var descriptionText: String {
        switch viewModel.phase {
        case .unpaired: "Ligue a Remadora e toque em Procurar para parear."
        case .searching: "Procurando a Remadora por Bluetooth…"
        case .connecting: "Conectando à \(viewModel.aparelho)…"
        case .connected: "Pronta para o Treino. Os dados chegam a cada golpe."
        case .disconnected: "A conexão foi perdida. Remar de novo não reconecta sozinho fora de um Treino."
        case .bluetoothOff: "O Bluetooth está desligado. Ative-o em Ajustes para conectar."
        case .noPermission: "O Rowna não tem permissão de Bluetooth. Permita em Ajustes do iPhone."
        }
    }

    @ViewBuilder private var actions: some View {
        switch viewModel.phase {
        case .unpaired:
            button("Procurar Remadora", "magnifyingglass", prominent: true) { viewModel.search() }
        case .searching, .connecting:
            HStack(spacing: RW.Space.s3) { ProgressView(); Text(viewModel.phase == .searching ? "Procurando…" : "Conectando…").font(.body) }
                .frame(minHeight: RW.Size.tap)
                .accessibilityElement(children: .combine)
        case .connected:
            button("Procurar Remadora", "magnifyingglass", prominent: false) { viewModel.search() }
            forgetButton
        case .disconnected:
            button("Reconectar", "arrow.clockwise", prominent: true) { viewModel.reconnect() }
            forgetButton
        case .bluetoothOff, .noPermission:
            Button { if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) } } label: {
                Label("Abrir Ajustes", systemImage: "gear").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.extraLarge).buttonBorderShape(.capsule)
        }
    }

    private var forgetButton: some View {
        Button(role: .destructive) { viewModel.confirmingForget = true } label: {
            Text("Esquecer").frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered).controlSize(.large).buttonBorderShape(.capsule)
    }

    @ViewBuilder private func button(_ t: String, _ s: String, prominent: Bool, _ a: @escaping () -> Void) -> some View {
        if prominent {
            Button(action: a) { Label(t, systemImage: s).frame(maxWidth: .infinity) }
                .buttonStyle(.borderedProminent).controlSize(.extraLarge).buttonBorderShape(.capsule)
        } else {
            Button(action: a) { Label(t, systemImage: s).frame(maxWidth: .infinity) }
                .buttonStyle(.bordered).controlSize(.large).buttonBorderShape(.capsule)
        }
    }
}

/// Local ConnectionPill (the shared one does not exist in Shared yet).
private struct RowerPill: View {
    let phase: RowerPhase

    private var info: (text: String, icon: String, tint: Color, isError: Bool) {
        switch phase {
        case .connected: ("Conectada · FTMS", "checkmark.circle.fill", RW.Palette.positive, false)
        case .connecting: ("Conectando…", "antenna.radiowaves.left.and.right", RW.Palette.caution, false)
        case .searching: ("Procurando…", "magnifyingglass", RW.Palette.caution, false)
        case .unpaired: ("Sem pareamento", "link.badge.plus", RW.Palette.ink2, false)
        case .disconnected: ("Desconectada · toque para reconectar", "exclamationmark.triangle.fill", RW.Palette.danger, true)
        case .bluetoothOff: ("Bluetooth desligado", "exclamationmark.triangle.fill", RW.Palette.danger, true)
        case .noPermission: ("Sem permissão de Bluetooth", "exclamationmark.triangle.fill", RW.Palette.danger, true)
        }
    }

    var body: some View {
        let i = info
        Label(i.text, systemImage: i.icon)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(i.isError ? RW.Palette.danger : RW.Palette.ink)
            .symbolRenderingMode(.monochrome)
            .padding(.horizontal, RW.Space.s3).padding(.vertical, RW.Space.s1 + 2)
            .background(i.isError ? RW.Palette.dangerSoft : RW.Palette.surface2, in: .capsule)
            .overlay(alignment: .leading) { EmptyView() }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Estado da Remadora: \(i.text)")
    }
}

private struct RowerFieldRow: View {
    let field: RowerField
    let stale: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: RW.Space.s3) {
            Image(systemName: icon).foregroundStyle(tint).frame(width: 24).accessibilityHidden(true)
            Text(field.name).font(.body)
            Spacer(minLength: RW.Space.s2)
            Text(value).font(.body.monospacedDigit()).foregroundStyle(RW.Palette.ink2)
                .multilineTextAlignment(.trailing)
        }
        .padding(RW.Space.s3)
        .frame(minHeight: RW.Size.tap)
        .accessibilityElement(children: .combine)
    }

    private var icon: String {
        switch field.status {
        case .sent: "checkmark.circle.fill"
        case .missing: field.computedByApp ? "function" : "minus.circle"
        case .waiting: "hourglass"
        }
    }
    private var tint: Color {
        switch field.status {
        case .sent: stale ? RW.Palette.ink3 : RW.Palette.positive
        case .missing: field.computedByApp ? RW.Palette.info : RW.Palette.caution
        case .waiting: RW.Palette.ink3
        }
    }
    private var value: String {
        switch field.status {
        case .sent(let v): stale ? "\(v) (último)" : v
        case .missing: field.computedByApp ? "app calcula" : "não enviado"
        case .waiting: "aguardando"
        }
    }
}

private struct RowerNotice: View {
    let icon: String, title: String, text: String, tint: Color, background: Color
    var body: some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: icon).foregroundStyle(tint).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(text).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(RW.Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(background, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview("Connected · dark") { RowerView().preferredColorScheme(.dark) }
#Preview("Connected · light") { RowerView().preferredColorScheme(.light) }
#Preview("Unpaired · dark") { RowerView(viewModel: .init(phase: .unpaired)).preferredColorScheme(.dark) }
#Preview("Disconnected · light") { RowerView(viewModel: .init(phase: .disconnected)).preferredColorScheme(.light) }
#Preview("Bluetooth off · dark") { RowerView(viewModel: .init(phase: .bluetoothOff)).preferredColorScheme(.dark) }
