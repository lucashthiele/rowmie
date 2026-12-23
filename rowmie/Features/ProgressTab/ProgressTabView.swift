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
        Group {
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
                            HStack { Text("See all Workouts"); Spacer(); Image(systemName: "chevron.right").accessibilityHidden(true) }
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
            .navigationTitle("Progress")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

struct ProgressTabEmpty: View {
    var body: some View {
        VStack(spacing: RW.Space.s3) {
            Image(systemName: "chart.line.uptrend.xyaxis").font(.largeTitle).foregroundStyle(RW.Palette.ink3).accessibilityHidden(true)
            Text("No Workouts yet").font(.title3.weight(.semibold)).foregroundStyle(RW.Palette.ink)
            Text("After your first Workout, this shows your Reference Pace trend, weekly volume, Plan Adherence and Personal Bests.")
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
                LineMark(x: .value("Weeks ago", -p.weeksAgo), y: .value("Pace", p.seconds))
                    .foregroundStyle(RW.Palette.lake).lineStyle(StrokeStyle(lineWidth: 2.5, lineJoin: .round))
                PointMark(x: .value("Weeks ago", -p.weeksAgo), y: .value("Pace", p.seconds))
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
        .accessibilityLabel("Reference Pace trend")
        .accessibilityValue(summary)
    }
    private var label: some View { Text("Reference Pace").metricLabel().foregroundStyle(RW.Palette.lake) }
    private var change: some View {
        Text(changeText).font(.footnote).foregroundStyle(RW.Palette.ink2)
    }
    private var changeText: String {
        guard let v = data.paceChange, let weeks = data.pace.first?.weeksAgo else { return String(localized: "No change") }
        let sign = v < 0 ? "−" : "+"
        return String(localized: "\(sign)\(ProgressTabViewModel.formatKm(abs(v))) s in \(weeks) weeks")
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
                BarMark(x: .value("Week", s.label), y: .value("km", s.km))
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
        .accessibilityLabel("Weekly volume")
        .accessibilityValue(data.volume.map { String(localized: "\($0.label) \(ProgressTabViewModel.formatKm($0.km)) kilometers") }.joined(separator: ", "))
    }
    private var title: some View { Text("Weekly volume").font(.headline) }
    private var total: some View {
        Text("\(ProgressTabViewModel.formatKm(data.lastWeekTotalKm)) km last week")
            .font(.footnote).foregroundStyle(RW.Palette.ink2)
    }
}

struct ProgressTabAdherenceCard: View {
    let data: ProgressTabData
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Plan Adherence").font(.headline)
            ForEach(data.adherence) { s in
                HStack(spacing: RW.Space.s3) {
                    Text(s.label).font(.footnote).foregroundStyle(RW.Palette.ink2)
                        .fixedSize().frame(minWidth: RW.Size.tap, alignment: .leading)
                    ProgressView(value: s.fraction).tint(s.fraction >= 1 ? RW.Palette.positive : RW.Palette.accent)
                    Text("\(s.completed)/\(s.planned)").font(.footnote.monospacedDigit()).foregroundStyle(RW.Palette.ink)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Week of \(s.label)")
                .accessibilityValue("\(s.completed) of \(s.planned) Sessions completed")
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
                Text("Personal Bests").font(.title3.weight(.semibold))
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
                    Text("new").font(.caption.weight(.semibold))
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .background(RW.Palette.positiveSoft, in: .capsule).foregroundStyle(RW.Palette.positive)
                }
            }
            Text(personalBest.value ?? "—").metricMD().foregroundStyle(personalBest.value == nil ? RW.Palette.ink3 : RW.Palette.ink)
                .minimumScaleFactor(0.7).lineLimit(1)
            Text(personalBest.date ?? String(localized: "Not recorded yet")).font(.footnote).foregroundStyle(RW.Palette.ink3)
        }
        .frame(maxWidth: .infinity, minHeight: RW.Size.tap, alignment: .leading)
        .rwCard()
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(personalBest.kind.rawValue) record")
        .accessibilityValue(personalBest.value.map { "\($0), \(personalBest.date ?? "")\(personalBest.isNew ? ", " + String(localized: "new") : "")" } ?? String(localized: "Not recorded yet"))
        .accessibilityHint("Opens the record details")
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
