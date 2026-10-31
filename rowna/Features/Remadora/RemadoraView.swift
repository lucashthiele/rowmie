import SwiftUI

/// Tela 21 — Remadora (conexão).
struct RemadoraView: View {
    @State private var viewModel: RemadoraViewModel

    init(viewModel: RemadoraViewModel? = nil) {
        _viewModel = State(initialValue: viewModel ?? RemadoraViewModel())
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: RW.Space.s6) {
                    RemadoraEstadoCard(viewModel: viewModel)
                    if viewModel.fase == .conectado || viewModel.fase == .desconectado { diagnostico }
                    RemadoraAviso(icone: "info.circle.fill", titulo: "Conexão única",
                                  texto: "A Remadora aceita um aparelho por vez. Se outro app ou iPhone estiver conectado, feche-o antes de procurar.",
                                  cor: RW.Palette.info, fundo: RW.Palette.infoSoft)
                }
                .padding(.horizontal, RW.Space.s4)
                .padding(.vertical, RW.Space.s4)
            }
            .background(RW.Palette.bg)
            .navigationTitle("Remadora")
            .navigationBarTitleDisplayMode(.large)
        }
        .animation(.smooth, value: viewModel.fase)
        .confirmationDialog("Esquecer a Remadora?", isPresented: $viewModel.confirmandoEsquecer, titleVisibility: .visible) {
            Button("Esquecer", role: .destructive) { viewModel.esquecer() }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Você precisará procurar e conectar de novo antes do próximo Treino.")
        }
    }

    @ViewBuilder private var diagnostico: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Toggle(isOn: $viewModel.diagnosticoAtivo) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Modo de diagnóstico").font(.headline)
                    Text("Mostra o que a Remadora envia (FTMS).").font(.subheadline).foregroundStyle(RW.Palette.ink2)
                }
            }
            .tint(RW.Palette.accent)
            .frame(minHeight: RW.Size.tap)
            .rwCard()

            if viewModel.diagnosticoAtivo {
                Text("Campos enviados").metricLabel().accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    ForEach(Array(viewModel.campos.enumerated()), id: \.element.id) { i, c in
                        RemadoraCampoLinha(campo: c, desatualizado: viewModel.fase == .desconectado)
                        if i < viewModel.campos.count - 1 { Divider().overlay(RW.Palette.separator) }
                    }
                }
                .rwCard(padding: RW.Space.s2)
                if viewModel.camposAusentes > 0 {
                    Text("Campos ausentes marcados como “app calcula” são derivados da distância e do tempo.")
                        .font(.footnote).foregroundStyle(RW.Palette.ink2)
                }
            }
        }
    }
}

private struct RemadoraEstadoCard: View {
    @Bindable var viewModel: RemadoraViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s4) {
            HStack(spacing: RW.Space.s3) {
                Image(systemName: "figure.rower").font(.title2).foregroundStyle(RW.Palette.lake)
                    .frame(width: 44, height: 44).background(RW.Palette.lakeSoft, in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.temAparelho ? viewModel.aparelho : "Nenhuma Remadora").font(.headline)
                    RemadoraPill(fase: viewModel.fase)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)

            Text(descricao).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)

            acoes
        }
        .rwCard(RW.Radius.md)
    }

    private var descricao: String {
        switch viewModel.fase {
        case .semPareamento: "Ligue a Remadora e toque em Procurar para parear."
        case .procurando: "Procurando a Remadora por Bluetooth…"
        case .conectando: "Conectando à \(viewModel.aparelho)…"
        case .conectado: "Pronta para o Treino. Os dados chegam a cada golpe."
        case .desconectado: "A conexão foi perdida. Remar de novo não reconecta sozinho fora de um Treino."
        case .bluetoothDesligado: "O Bluetooth está desligado. Ative-o em Ajustes para conectar."
        case .semPermissao: "O Rowna não tem permissão de Bluetooth. Permita em Ajustes do iPhone."
        }
    }

    @ViewBuilder private var acoes: some View {
        switch viewModel.fase {
        case .semPareamento:
            botao("Procurar Remadora", "magnifyingglass", prominente: true) { viewModel.procurar() }
        case .procurando, .conectando:
            HStack(spacing: RW.Space.s3) { ProgressView(); Text(viewModel.fase == .procurando ? "Procurando…" : "Conectando…").font(.body) }
                .frame(minHeight: RW.Size.tap)
                .accessibilityElement(children: .combine)
        case .conectado:
            botao("Procurar Remadora", "magnifyingglass", prominente: false) { viewModel.procurar() }
            esquecer
        case .desconectado:
            botao("Reconectar", "arrow.clockwise", prominente: true) { viewModel.reconectar() }
            esquecer
        case .bluetoothDesligado, .semPermissao:
            Button { if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) } } label: {
                Label("Abrir Ajustes", systemImage: "gear").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.extraLarge).buttonBorderShape(.capsule)
        }
    }

    private var esquecer: some View {
        Button(role: .destructive) { viewModel.confirmandoEsquecer = true } label: {
            Text("Esquecer").frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered).controlSize(.large).buttonBorderShape(.capsule)
    }

    @ViewBuilder private func botao(_ t: String, _ s: String, prominente: Bool, _ a: @escaping () -> Void) -> some View {
        if prominente {
            Button(action: a) { Label(t, systemImage: s).frame(maxWidth: .infinity) }
                .buttonStyle(.borderedProminent).controlSize(.extraLarge).buttonBorderShape(.capsule)
        } else {
            Button(action: a) { Label(t, systemImage: s).frame(maxWidth: .infinity) }
                .buttonStyle(.bordered).controlSize(.large).buttonBorderShape(.capsule)
        }
    }
}

/// ConnectionPill local (a compartilhada ainda não existe em Shared).
private struct RemadoraPill: View {
    let fase: RemadoraFase

    private var info: (texto: String, icone: String, cor: Color, erro: Bool) {
        switch fase {
        case .conectado: ("Conectada · FTMS", "checkmark.circle.fill", RW.Palette.positive, false)
        case .conectando: ("Conectando…", "antenna.radiowaves.left.and.right", RW.Palette.caution, false)
        case .procurando: ("Procurando…", "magnifyingglass", RW.Palette.caution, false)
        case .semPareamento: ("Sem pareamento", "link.badge.plus", RW.Palette.ink2, false)
        case .desconectado: ("Desconectada · toque para reconectar", "exclamationmark.triangle.fill", RW.Palette.danger, true)
        case .bluetoothDesligado: ("Bluetooth desligado", "exclamationmark.triangle.fill", RW.Palette.danger, true)
        case .semPermissao: ("Sem permissão de Bluetooth", "exclamationmark.triangle.fill", RW.Palette.danger, true)
        }
    }

    var body: some View {
        let i = info
        Label(i.texto, systemImage: i.icone)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(i.erro ? RW.Palette.danger : RW.Palette.ink)
            .symbolRenderingMode(.monochrome)
            .padding(.horizontal, RW.Space.s3).padding(.vertical, RW.Space.s1 + 2)
            .background(i.erro ? RW.Palette.dangerSoft : RW.Palette.surface2, in: .capsule)
            .overlay(alignment: .leading) { EmptyView() }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Estado da Remadora: \(i.texto)")
    }
}

private struct RemadoraCampoLinha: View {
    let campo: RemadoraCampo
    let desatualizado: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: RW.Space.s3) {
            Image(systemName: icone).foregroundStyle(cor).frame(width: 24).accessibilityHidden(true)
            Text(campo.nome).font(.body)
            Spacer(minLength: RW.Space.s2)
            Text(valor).font(.body.monospacedDigit()).foregroundStyle(RW.Palette.ink2)
                .multilineTextAlignment(.trailing)
        }
        .padding(RW.Space.s3)
        .frame(minHeight: RW.Size.tap)
        .accessibilityElement(children: .combine)
    }

    private var icone: String {
        switch campo.estado {
        case .enviado: "checkmark.circle.fill"
        case .ausente: campo.calculadoPeloApp ? "function" : "minus.circle"
        case .aguardando: "hourglass"
        }
    }
    private var cor: Color {
        switch campo.estado {
        case .enviado: desatualizado ? RW.Palette.ink3 : RW.Palette.positive
        case .ausente: campo.calculadoPeloApp ? RW.Palette.info : RW.Palette.caution
        case .aguardando: RW.Palette.ink3
        }
    }
    private var valor: String {
        switch campo.estado {
        case .enviado(let v): desatualizado ? "\(v) (último)" : v
        case .ausente: campo.calculadoPeloApp ? "app calcula" : "não enviado"
        case .aguardando: "aguardando"
        }
    }
}

private struct RemadoraAviso: View {
    let icone: String, titulo: String, texto: String, cor: Color, fundo: Color
    var body: some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: icone).foregroundStyle(cor).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(titulo).font(.subheadline.weight(.semibold))
                Text(texto).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(RW.Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(fundo, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview("Conectada · escuro") { RemadoraView().preferredColorScheme(.dark) }
#Preview("Conectada · claro") { RemadoraView().preferredColorScheme(.light) }
#Preview("Sem pareamento · escuro") { RemadoraView(viewModel: .init(fase: .semPareamento)).preferredColorScheme(.dark) }
#Preview("Desconectada · claro") { RemadoraView(viewModel: .init(fase: .desconectado)).preferredColorScheme(.light) }
#Preview("Bluetooth desligado · escuro") { RemadoraView(viewModel: .init(fase: .bluetoothDesligado)).preferredColorScheme(.dark) }
