import SwiftUI
import Charts

/// Screen 15 — Progress.
struct ProgressTabView: View {
    @State private var viewModel: ProgressTabViewModel
    var onOpenPersonalBest: (ProgressTabPersonalBestDistance) -> Void = { _ in }
    var onSeeAllWorkouts: () -> Void = {}

    init(viewModel: ProgressTabViewModel = ProgressTabViewModel(),
         onOpenPersonalBest: @escaping (ProgressTabPersonalBestDistance) -> Void = { _ in },
         onSeeAllWorkouts: @escaping () -> Void = {}) {
        _viewModel = State(initialValue: viewModel)
        self.onOpenPersonalBest = onOpenPersonalBest
        self.onSeeAllWorkouts = onSeeAllWorkouts
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: RW.Space.s4) {
                    switch viewModel.state {
                    case .empty: ProgressTabEmpty()
                    case .loaded(let d):
                        ProgressTabPaceCard(data: d)
                        ProgressTabVolumeCard(data: d)
                        ProgressTabAdherenceCard(data: d)
                        ProgressTabPersonalBestsGrid(personalBests: d.personalBests, onOpen: onOpenPersonalBest)
                        Button(action: onSeeAllWorkouts) {
                            HStack { Text("Ver todos os Treinos"); Spacer(); Image(systemName: "chevron.right").accessibilityHidden(true) }
                                .frame(minHeight: RW.Size.tap)
                        }
                        .rwCard()
                        .foregroundStyle(RW.Palette.accent)
                    }
                }
                .padding(.horizontal, RW.Space.s4)
                .padding(.vertical, RW.Space.s4)
            }
            .background(RW.Palette.bg)
            .navigationTitle("Progresso")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

struct ProgressTabEmpty: View {
    var body: some View {
        VStack(spacing: RW.Space.s3) {
            Image(systemName: "chart.line.uptrend.xyaxis").font(.largeTitle).foregroundStyle(RW.Palette.ink3).accessibilityHidden(true)
            Text("Ainda sem Treinos").font(.title3.weight(.semibold)).foregroundStyle(RW.Palette.ink)
            Text("Depois do primeiro Treino, aqui aparecem a evolução do Pace de referência, o volume semanal, a aderência ao Plano e seus Recordes pessoais.")
                .font(.subheadline).foregroundStyle(RW.Palette.ink2).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .rwCard(padding: RW.Space.s8)
        .accessibilityElement(children: .combine)
    }
}

struct ProgressTabPaceCard: View {
    let data: ProgressTabData
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            ViewThatFits(in: .horizontal) {
                HStack { label; Spacer(); change }
                VStack(alignment: .leading, spacing: 2) { label; change }
            }
            Chart(data.pace) { p in
                LineMark(x: .value("Semanas atrás", -p.weeksAgo), y: .value("Pace", p.seconds))
                    .foregroundStyle(RW.Palette.lake).lineStyle(StrokeStyle(lineWidth: 2.5, lineJoin: .round))
                PointMark(x: .value("Semanas atrás", -p.weeksAgo), y: .value("Pace", p.seconds))
                    .foregroundStyle(RW.Palette.lake)
                    .annotation(position: .top) {
                        Text(ProgressTabViewModel.formatPace(p.seconds)).font(.caption2)
                            .foregroundStyle(p.weeksAgo == 0 ? RW.Palette.ink : RW.Palette.ink2)
                    }
            }
            .chartYScale(domain: .automatic(includesZero: false, reversed: true))
            .chartXAxis(.hidden).chartYAxis(.hidden)
            .frame(height: 120)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Evolução do Pace de referência")
        .accessibilityValue(summary)
    }
    private var label: some View { Text("Pace de referência").metricLabel().foregroundStyle(RW.Palette.lake) }
    private var change: some View {
        Text(changeText).font(.footnote).foregroundStyle(RW.Palette.ink2)
    }
    private var changeText: String {
        guard let v = data.paceChange, let weeks = data.pace.first?.weeksAgo else { return "Sem variação" }
        let sign = v < 0 ? "−" : "+"
        return "\(sign)\(ProgressTabViewModel.formatKm(abs(v))) s em \(weeks) semanas"
    }
    private var summary: String {
        let p = data.pace.map { ProgressTabViewModel.formatPace($0.seconds) }.joined(separator: ", ")
        return "\(p). \(changeText)"
    }
}

struct ProgressTabVolumeCard: View {
    let data: ProgressTabData
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            ViewThatFits(in: .horizontal) {
                HStack { title; Spacer(); total }
                VStack(alignment: .leading, spacing: 2) { title; total }
            }
            Chart(data.volume) { s in
                BarMark(x: .value("Semana", s.label), y: .value("km", s.km))
                    .foregroundStyle(RW.Palette.accent.opacity(s.isInProgress ? 0.45 : 1))
                    .cornerRadius(4)
            }
            .chartYAxis(.hidden)
            .chartXAxis { AxisMarks { _ in AxisValueLabel().font(.caption2) } }
            .frame(height: 110)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Volume semanal")
        .accessibilityValue(data.volume.map { "\($0.label) \(ProgressTabViewModel.formatKm($0.km)) quilômetros" }.joined(separator: ", "))
    }
    private var title: some View { Text("Volume semanal").font(.headline) }
    private var total: some View {
        Text("\(ProgressTabViewModel.formatKm(data.lastWeekTotalKm)) km na semana passada")
            .font(.footnote).foregroundStyle(RW.Palette.ink2)
    }
}

struct ProgressTabAdherenceCard: View {
    let data: ProgressTabData
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Aderência ao Plano").font(.headline)
            ForEach(data.adherence) { s in
                HStack(spacing: RW.Space.s3) {
                    Text(s.label).font(.footnote).foregroundStyle(RW.Palette.ink2).frame(width: 32, alignment: .leading)
                    ProgressView(value: s.fraction).tint(s.fraction >= 1 ? RW.Palette.positive : RW.Palette.accent)
                    Text("\(s.completed)/\(s.planned)").font(.footnote.monospacedDigit()).foregroundStyle(RW.Palette.ink)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Semana \(s.label)")
                .accessibilityValue("\(s.completed) de \(s.planned) Sessões concluídas")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
    }
}

struct ProgressTabPersonalBestsGrid: View {
    let personalBests: [ProgressTabPersonalBest]
    let onOpen: (ProgressTabPersonalBestDistance) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            HStack {
                Text("Recordes pessoais").font(.title3.weight(.semibold))
                Spacer()
                Image(systemName: "trophy").foregroundStyle(RW.Palette.ink2).accessibilityHidden(true)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: RW.Space.s2)], spacing: RW.Space.s2) {
                ForEach(personalBests) { r in
                    Button { onOpen(r.kind) } label: { ProgressTabPersonalBestCell(personalBest: r) }
                        .buttonStyle(.plain)
                }
            }
        }
    }
}

struct ProgressTabPersonalBestCell: View {
    let personalBest: ProgressTabPersonalBest
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s1) {
            HStack {
                Text(personalBest.kind.rawValue).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                Spacer(minLength: 4)
                if personalBest.isNew {
                    Text("novo").font(.caption.weight(.semibold))
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .background(RW.Palette.positiveSoft, in: .capsule).foregroundStyle(RW.Palette.positive)
                }
            }
            Text(personalBest.value ?? "—").metricMD().foregroundStyle(personalBest.value == nil ? RW.Palette.ink3 : RW.Palette.ink)
                .minimumScaleFactor(0.7).lineLimit(1)
            Text(personalBest.date ?? "Ainda não registrado").font(.footnote).foregroundStyle(RW.Palette.ink3)
        }
        .frame(maxWidth: .infinity, minHeight: RW.Size.tap, alignment: .leading)
        .rwCard()
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Recorde de \(personalBest.kind.rawValue)")
        .accessibilityValue(personalBest.value.map { "\($0), \(personalBest.date ?? "")\(personalBest.isNew ? ", novo" : "")" } ?? "Ainda não registrado")
        .accessibilityHint("Abre o detalhe do recorde")
        .accessibilityAddTraits(.isButton)
    }
}

#Preview("Dark") { ProgressTabView().preferredColorScheme(.dark) }
#Preview("Light") { ProgressTabView().preferredColorScheme(.light) }
#Preview("Empty") { ProgressTabView(viewModel: .init(state: .empty)).preferredColorScheme(.dark) }
#Preview("No personal bests · AX3") {
    ProgressTabView(viewModel: .init(state: .loaded(.noPersonalBests)))
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
