import SwiftUI

/// Tela 14 — lista de Planos encerrados. Presumir `NavigationStack` no pai.
struct PlanosEncerradosView: View {
    var state: PlanosEncerradosState = .ready(PlanosEncerradosMock.planos)
    var onRetry: () -> Void = {}

    var body: some View {
        Group {
            switch state {
            case .loading: PlanosEncerradosLoading()
            case .error:
                PlanosEncerradosMessage(icon: "exclamationmark.triangle", title: "Não foi possível carregar",
                                        message: "Tente novamente em instantes.", retryTitle: "Tentar de novo", onRetry: onRetry)
            case .ready(let planos):
                if planos.isEmpty {
                    PlanosEncerradosMessage(icon: "archivebox", title: "Nenhum Plano encerrado",
                                            message: "Planos concluídos ou encerrados aparecerão aqui.")
                } else {
                    List(planos) { plano in
                        NavigationLink { PlanosEncerradosDetalheView(plano: plano) } label: { PlanosEncerradosRow(plano: plano) }
                            .listRowBackground(RW.Palette.surface)
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                }
            }
        }
        .background(RW.Palette.bg)
        .navigationTitle("Planos encerrados")
        .navigationBarTitleDisplayMode(.large)
    }
}

struct PlanosEncerradosRow: View {
    let plano: PlanosEncerradosPlano

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            HStack(alignment: .firstTextBaseline) {
                Text(plano.name).font(.headline).foregroundStyle(RW.Palette.ink)
                Spacer(minLength: RW.Space.s2)
                PlanosEncerradosMotivoBadge(motivo: plano.motivo)
            }
            Text(PlanosEncerradosFormat.period(plano.start, plano.end))
                .font(.footnote).foregroundStyle(RW.Palette.ink2)
            HStack(spacing: RW.Space.s2) {
                Text("Aderência").metricLabel()
                Text("\(plano.percent)%").metricMD().foregroundStyle(RW.Palette.ink)
            }
        }
        .padding(.vertical, RW.Space.s1)
        .frame(minHeight: RW.Size.tap, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(plano.name), \(PlanosEncerradosFormat.period(plano.start, plano.end)), \(plano.motivo.label), Aderência \(plano.percent) por cento")
        .accessibilityHint("Abre o detalhe do Plano")
    }
}

struct PlanosEncerradosMotivoBadge: View {
    let motivo: PlanosEncerradosMotivo
    var body: some View {
        Label(motivo.label, systemImage: motivo.symbol)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(motivo.fg)
            .padding(.horizontal, 10).frame(minHeight: 24)
            .background(motivo.bg, in: Capsule())
    }
}

/// Detalhe somente leitura: semanas, Sessões e status. Sem ação de reativar na v1.
struct PlanosEncerradosDetalheView: View {
    let plano: PlanosEncerradosPlano

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: RW.Space.s2) {
                    Text("Aderência final").metricLabel()
                    Text("\(plano.percent)%").metricXL().foregroundStyle(RW.Palette.ink)
                    HStack {
                        PlanosEncerradosMotivoBadge(motivo: plano.motivo)
                        Text(PlanosEncerradosFormat.period(plano.start, plano.end))
                            .font(.footnote).foregroundStyle(RW.Palette.ink2)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Aderência final \(plano.percent) por cento, \(plano.motivo.label), \(PlanosEncerradosFormat.period(plano.start, plano.end))")
                .listRowBackground(RW.Palette.surface)
            }
            ForEach(plano.semanas) { semana in
                Section(semana.title) {
                    ForEach(semana.sessoes) { s in
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: RW.Space.s1) {
                                Text(s.name).font(.body).foregroundStyle(RW.Palette.ink)
                                Text(PlanosEncerradosFormat.day.string(from: s.date))
                                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
                            }
                            Spacer(minLength: RW.Space.s2)
                            Label(s.status.label, systemImage: s.status.symbol)
                                .font(.footnote.weight(.semibold))
                                .strikethrough(s.status == .pulada)
                                .foregroundStyle(s.status.fg)
                                .padding(.horizontal, 10).frame(minHeight: 24)
                                .background(s.status.bg, in: Capsule())
                        }
                        .frame(minHeight: RW.Size.tap)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(s.name), \(PlanosEncerradosFormat.day.string(from: s.date)), \(s.status.label)")
                        .listRowBackground(RW.Palette.surface)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(RW.Palette.bg)
        .navigationTitle(plano.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct PlanosEncerradosLoading: View {
    var body: some View {
        VStack(spacing: RW.Space.s3) {
            ProgressView()
            Text("Carregando Planos…").font(.callout).foregroundStyle(RW.Palette.ink2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

struct PlanosEncerradosMessage: View {
    let icon: String, title: String, message: String
    var retryTitle: String? = nil
    var onRetry: () -> Void = {}

    var body: some View {
        VStack(spacing: RW.Space.s3) {
            Image(systemName: icon).font(.largeTitle).foregroundStyle(RW.Palette.ink3).accessibilityHidden(true)
            Text(title).font(.headline).foregroundStyle(RW.Palette.ink)
            Text(message).font(.callout).foregroundStyle(RW.Palette.ink2).multilineTextAlignment(.center)
            if let retryTitle {
                Button(retryTitle, action: onRetry)
                    .buttonStyle(.borderedProminent).controlSize(.large).buttonBorderShape(.capsule)
            }
        }
        .padding(RW.Space.s6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview("Escuro") {
    NavigationStack { PlanosEncerradosView() }.preferredColorScheme(.dark)
}
#Preview("Claro") {
    NavigationStack { PlanosEncerradosView() }.preferredColorScheme(.light)
}
#Preview("Vazio") {
    NavigationStack { PlanosEncerradosView(state: .ready([])) }.preferredColorScheme(.dark)
}
#Preview("Erro") {
    NavigationStack { PlanosEncerradosView(state: .error) }.preferredColorScheme(.dark)
}
#Preview("Detalhe") {
    NavigationStack { PlanosEncerradosDetalheView(plano: PlanosEncerradosMock.planos[1]) }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility2)
}
