import SwiftUI

struct HistoricoTreinosView: View {
    var state: HistoricoTreinosState = .ready(HistoricoTreinosMock.items)
    var onSelect: (HistoricoTreinosItem) -> Void = { _ in }

    @State private var filter: HistoricoTreinosFilter = .todos

    var body: some View {
        Group {
            switch state {
            case .loading:
                HistoricoTreinosLoading()
            case .ready(let all):
                if all.isEmpty {
                    HistoricoTreinosEmpty(
                        icon: "figure.rower",
                        title: "Nenhum Treino ainda",
                        message: "Seus Treinos concluídos, inclusive os Treinos livres, aparecerão aqui.")
                } else {
                    content(all)
                }
            }
        }
        .background(RW.Palette.bg)
        .navigationTitle("Histórico")
        .navigationBarTitleDisplayMode(.large)
    }

    private func content(_ all: [HistoricoTreinosItem]) -> some View {
        let filtered = all.filter {
            switch filter {
            case .todos: true
            case .sessao: !$0.isFree
            case .livre: $0.isFree
            }
        }
        let months = HistoricoTreinosFormat.months(from: filtered)
        return List {
            Section {
                Picker("Filtro", selection: $filter) {
                    ForEach(HistoricoTreinosFilter.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            if filtered.isEmpty {
                Section {
                    HistoricoTreinosEmpty(
                        icon: filter == .livre ? "infinity" : "calendar",
                        title: filter == .livre ? "Nenhum Treino livre" : "Nenhum Treino de Sessão",
                        message: "Mude o filtro para ver os outros Treinos.")
                    .listRowBackground(Color.clear)
                }
            }
            ForEach(months) { month in
                Section(month.title) {
                    ForEach(month.items) { item in
                        Button { onSelect(item) } label: { HistoricoTreinosRow(item: item) }
                            .buttonStyle(.plain)
                            .listRowBackground(RW.Palette.surface)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
    }
}

struct HistoricoTreinosRow: View {
    let item: HistoricoTreinosItem

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            HStack(alignment: .firstTextBaseline) {
                Text(HistoricoTreinosFormat.dayFormatter.string(from: item.date))
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
                Spacer(minLength: RW.Space.s2)
                HistoricoTreinosBadge(status: item.status)
            }
            if item.isFree {
                Label("Treino livre", systemImage: "infinity")
                    .font(.headline).foregroundStyle(RW.Palette.ink)
            } else {
                Text(item.sessionName ?? "").font(.headline).foregroundStyle(RW.Palette.ink)
            }
            HStack(spacing: RW.Space.s4) {
                metric(HistoricoTreinosFormat.distance(item.distanceMeters))
                metric(HistoricoTreinosFormat.duration(item.durationSeconds))
                metric(HistoricoTreinosFormat.pace(item.paceSeconds))
            }
        }
        .padding(.vertical, RW.Space.s1)
        .frame(minHeight: RW.Size.tap, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(a11y)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Abre o Detalhe do Treino")
    }

    private func metric(_ s: String) -> some View {
        Text(s).font(.callout.weight(.semibold)).monospacedDigit().foregroundStyle(RW.Palette.ink)
    }

    private var a11y: String {
        let name = item.sessionName ?? "Treino livre"
        let secs = item.durationSeconds
        return "\(HistoricoTreinosFormat.dayFormatter.string(from: item.date)), \(name), \(item.status.label), "
            + "\(item.distanceMeters) metros, \(secs / 60) minutos e \(secs % 60) segundos, "
            + "pace médio \(item.paceSeconds / 60) minutos e \(item.paceSeconds % 60) segundos por 500 metros"
    }
}

struct HistoricoTreinosBadge: View {
    let status: HistoricoTreinosStatus

    var body: some View {
        Label(status.label, systemImage: status.symbol)
            .font(.footnote.weight(.semibold))
            .strikethrough(status == .pulada)
            .foregroundStyle(status.fg)
            .padding(.horizontal, 10)
            .frame(minHeight: 24)
            .background(status.bg, in: Capsule())
    }
}

extension HistoricoTreinosStatus {
    var label: String {
        switch self { case .realizada: "Realizada"; case .parcial: "Parcial"; case .pulada: "Pulada" }
    }
    var symbol: String {
        switch self { case .realizada: "checkmark"; case .parcial: "circle.lefthalf.filled"; case .pulada: "minus" }
    }
    var fg: Color {
        switch self { case .realizada: RW.Palette.positive; case .parcial: RW.Palette.caution; case .pulada: RW.Palette.ink3 }
    }
    var bg: Color {
        switch self { case .realizada: RW.Palette.positiveSoft; case .parcial: RW.Palette.cautionSoft; case .pulada: RW.Palette.surface2 }
    }
}

struct HistoricoTreinosEmpty: View {
    let icon: String, title: String, message: String

    var body: some View {
        VStack(spacing: RW.Space.s3) {
            Image(systemName: icon).font(.largeTitle).foregroundStyle(RW.Palette.ink3)
                .accessibilityHidden(true)
            Text(title).font(.title3.weight(.semibold)).foregroundStyle(RW.Palette.ink)
            Text(message).font(.subheadline).foregroundStyle(RW.Palette.ink2).multilineTextAlignment(.center)
        }
        .padding(RW.Space.s8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

struct HistoricoTreinosLoading: View {
    var body: some View {
        VStack(spacing: RW.Space.s3) {
            ProgressView()
            Text("Carregando Treinos…").font(.subheadline).foregroundStyle(RW.Palette.ink2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Escuro") {
    NavigationStack { HistoricoTreinosView() }.preferredColorScheme(.dark)
}
#Preview("Claro") {
    NavigationStack { HistoricoTreinosView() }.preferredColorScheme(.light)
}
#Preview("Vazio") {
    NavigationStack { HistoricoTreinosView(state: .ready([])) }.preferredColorScheme(.dark)
}
#Preview("Carregando · texto grande") {
    NavigationStack { HistoricoTreinosView(state: .loading) }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
