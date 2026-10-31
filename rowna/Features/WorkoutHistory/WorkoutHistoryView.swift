import SwiftUI

struct WorkoutHistoryView: View {
    var state: WorkoutHistoryState = .ready(WorkoutHistoryMock.items)
    var onSelect: (WorkoutHistoryItem) -> Void = { _ in }

    @State private var filter: WorkoutHistoryFilter = .all

    var body: some View {
        Group {
            switch state {
            case .loading:
                WorkoutHistoryLoading()
            case .ready(let all):
                if all.isEmpty {
                    WorkoutHistoryEmpty(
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

    private func content(_ all: [WorkoutHistoryItem]) -> some View {
        let filtered = all.filter {
            switch filter {
            case .all: true
            case .session: !$0.isFree
            case .free: $0.isFree
            }
        }
        let months = WorkoutHistoryFormat.months(from: filtered)
        return List {
            Section {
                Picker("Filtro", selection: $filter) {
                    ForEach(WorkoutHistoryFilter.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            if filtered.isEmpty {
                Section {
                    WorkoutHistoryEmpty(
                        icon: filter == .free ? "infinity" : "calendar",
                        title: filter == .free ? "Nenhum Treino livre" : "Nenhum Treino de Sessão",
                        message: "Mude o filtro para ver os outros Treinos.")
                    .listRowBackground(Color.clear)
                }
            }
            ForEach(months) { month in
                Section(month.title) {
                    ForEach(month.items) { item in
                        Button { onSelect(item) } label: { WorkoutHistoryRow(item: item) }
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

struct WorkoutHistoryRow: View {
    let item: WorkoutHistoryItem

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            HStack(alignment: .firstTextBaseline) {
                Text(WorkoutHistoryFormat.dayFormatter.string(from: item.date))
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
                Spacer(minLength: RW.Space.s2)
                WorkoutHistoryBadge(status: item.status)
            }
            if item.isFree {
                Label("Treino livre", systemImage: "infinity")
                    .font(.headline).foregroundStyle(RW.Palette.ink)
            } else {
                Text(item.sessionName ?? "").font(.headline).foregroundStyle(RW.Palette.ink)
            }
            HStack(spacing: RW.Space.s4) {
                metric(WorkoutHistoryFormat.distance(item.distanceMeters))
                metric(WorkoutHistoryFormat.duration(item.durationSeconds))
                metric(WorkoutHistoryFormat.pace(item.paceSeconds))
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
        return "\(WorkoutHistoryFormat.dayFormatter.string(from: item.date)), \(name), \(item.status.label), "
            + "\(item.distanceMeters) metros, \(secs / 60) minutos e \(secs % 60) segundos, "
            + "pace médio \(item.paceSeconds / 60) minutos e \(item.paceSeconds % 60) segundos por 500 metros"
    }
}

struct WorkoutHistoryBadge: View {
    let status: WorkoutHistoryStatus

    var body: some View {
        Label(status.label, systemImage: status.symbol)
            .font(.footnote.weight(.semibold))
            .strikethrough(status == .skipped)
            .foregroundStyle(status.fg)
            .padding(.horizontal, 10)
            .frame(minHeight: 24)
            .background(status.bg, in: Capsule())
    }
}

extension WorkoutHistoryStatus {
    var label: String {
        switch self { case .completed: "Realizada"; case .partial: "Parcial"; case .skipped: "Pulada" }
    }
    var symbol: String {
        switch self { case .completed: "checkmark"; case .partial: "circle.lefthalf.filled"; case .skipped: "minus" }
    }
    var fg: Color {
        switch self { case .completed: RW.Palette.positive; case .partial: RW.Palette.caution; case .skipped: RW.Palette.ink3 }
    }
    var bg: Color {
        switch self { case .completed: RW.Palette.positiveSoft; case .partial: RW.Palette.cautionSoft; case .skipped: RW.Palette.surface2 }
    }
}

struct WorkoutHistoryEmpty: View {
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

struct WorkoutHistoryLoading: View {
    var body: some View {
        VStack(spacing: RW.Space.s3) {
            ProgressView()
            Text("Carregando Treinos…").font(.subheadline).foregroundStyle(RW.Palette.ink2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Dark") {
    NavigationStack { WorkoutHistoryView() }.preferredColorScheme(.dark)
}
#Preview("Light") {
    NavigationStack { WorkoutHistoryView() }.preferredColorScheme(.light)
}
#Preview("Empty") {
    NavigationStack { WorkoutHistoryView(state: .ready([])) }.preferredColorScheme(.dark)
}
#Preview("Loading · large text") {
    NavigationStack { WorkoutHistoryView(state: .loading) }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
