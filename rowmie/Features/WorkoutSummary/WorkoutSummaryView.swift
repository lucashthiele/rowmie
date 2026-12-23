import SwiftUI
import Charts

struct WorkoutSummaryView: View {
    var data: WorkoutSummaryData = .mock(.standard)
    var onDone: () -> Void = {}
    var onUpdateReferencePace: () -> Void = {}
    var onRetry: () -> Void = {}

    @State private var healthFailure: Bool

    init(data: WorkoutSummaryData = .mock(.standard), onDone: @escaping () -> Void = {},
         onUpdateReferencePace: @escaping () -> Void = {}, onRetry: @escaping () -> Void = {}) {
        self.data = data
        self.onDone = onDone
        self.onUpdateReferencePace = onUpdateReferencePace
        self.onRetry = onRetry
        _healthFailure = State(initialValue: data.healthFailure)
    }

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: RW.Space.s3)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: RW.Space.s5) {
                    header
                    if healthFailure { failureBanner }
                    if let info = data.partialInfo { partialBanner(info) }
                    LazyVGrid(columns: columns, spacing: RW.Space.s3) {
                        ForEach(data.metrics) { WorkoutSummaryMetricTile(metric: $0) }
                    }
                    if let time = data.testTime { testCard(time) }
                    if data.showsTargets { chart }
                    if !data.blocks.isEmpty { blocksList }
                    if !data.zones.isEmpty { zones }
                    if let r = data.personalBest { personalBest(r) }
                }
                .padding(.horizontal, RW.Space.s4)
                .padding(.bottom, RW.Space.s8)
            }
            .background(RW.Palette.bg)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Concluir", action: onDone).fontWeight(.semibold)
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Text(data.title).font(.title.bold()).foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: RW.Space.s2) { badge; session }
                VStack(alignment: .leading, spacing: RW.Space.s2) { badge; session }
            }
            if !healthFailure {
                Label("Salvo no Apple Health", systemImage: "heart.text.square")
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
            }
        }
    }

    private var badge: some View {
        Label(data.statusLabel, systemImage: data.partialInfo == nil ? "checkmark" : "circle.lefthalf.filled")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(RW.Palette.positive)
            .padding(.horizontal, RW.Space.s2 + 2).padding(.vertical, RW.Space.s1)
            .background(RW.Palette.positiveSoft, in: .capsule)
    }
    private var session: some View {
        Text(data.session).font(.footnote).foregroundStyle(RW.Palette.ink2)
    }

    private var failureBanner: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Label("Não foi possível salvar no Apple Health", systemImage: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.semibold)).foregroundStyle(RW.Palette.caution)
            Text("O Treino já está salvo no aparelho.").font(.footnote).foregroundStyle(RW.Palette.ink2)
            Button("Tentar de novo") { onRetry() }
                .font(.subheadline.weight(.semibold)).tint(RW.Palette.accent)
                .frame(minHeight: RW.Size.tap)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .background(RW.Palette.cautionSoft, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    private func partialBanner(_ text: String) -> some View {
        Label(text, systemImage: "info.circle")
            .font(.subheadline).foregroundStyle(RW.Palette.info)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(RW.Space.s3)
            .background(RW.Palette.infoSoft, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
    }

    private func testCard(_ time: String) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Sessão de teste").metricLabel()
            Text(time).metricLG().foregroundStyle(RW.Palette.lake)
            Text("Atualizar Pace de referência para 2:04,0?")
                .font(.callout).foregroundStyle(RW.Palette.ink)
            Text("O Pace de referência só muda se você confirmar.")
                .font(.footnote).foregroundStyle(RW.Palette.ink2)
            Button("Atualizar Pace de referência", action: onUpdateReferencePace)
                .buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
                .tint(RW.Palette.lake)
                .frame(minHeight: RW.Size.tap)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(RW.Space.s4)
        .background(RW.Palette.lakeSoft, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
    }

    private var chart: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            ViewThatFits(in: .horizontal) {
                HStack { Text("Pace × Alvo").font(.headline); Spacer(); Text(data.onTargetSummary).font(.footnote).foregroundStyle(RW.Palette.ink2) }
                VStack(alignment: .leading) { Text("Pace × Alvo").font(.headline); Text(data.onTargetSummary).font(.footnote).foregroundStyle(RW.Palette.ink2) }
            }
            Chart {
                RectangleMark(yStart: .value("Alvo mín.", data.targetLower), yEnd: .value("Alvo máx.", data.targetUpper))
                    .foregroundStyle(RW.Palette.positiveSoft)
                ForEach(data.series) { p in
                    LineMark(x: .value("Tempo", p.second), y: .value("Pace", p.pace))
                        .foregroundStyle(RW.Palette.ink)
                        .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                }
            }
            .chartYScale(domain: .automatic(includesZero: false, reversed: true))
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks(values: [data.targetLower, data.targetUpper]) { v in
                    AxisValueLabel {
                        if let s = v.as(Double.self) { Text(Self.pace(s)).font(.caption).foregroundStyle(RW.Palette.ink2) }
                    }
                }
            }
            .frame(height: 140)
            .accessibilityElement()
            .accessibilityLabel("Pace por tiro")
            .accessibilityValue("\(data.onTargetSummary). Alvo entre \(Self.pace(data.targetLower)) e \(Self.pace(data.targetUpper))")
        }
        .rwCard()
    }

    private static func pace(_ s: Double) -> String {
        String(format: "%d:%02d", Int(s) / 60, Int(s) % 60)
    }

    private var blocksList: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Text("Blocos de trabalho").font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(data.blocks.enumerated()), id: \.element.id) { i, b in
                    WorkoutSummaryBlockRow(block: b)
                    if i < data.blocks.count - 1 { Divider().overlay(RW.Palette.separator) }
                }
            }
            .padding(.horizontal, RW.Space.s4)
            .background(RW.Palette.surface, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        }
    }

    private var zones: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Tempo por Zona de FC").font(.headline)
            ForEach(data.zones) { z in
                HStack(spacing: RW.Space.s3) {
                    Text("Z\(z.id)").font(.footnote.weight(.semibold)).foregroundStyle(RW.Palette.ink2)
                        .frame(width: 28, alignment: .leading)
                    GeometryReader { g in
                        Capsule().fill(RW.Palette.surface2)
                            .overlay(alignment: .leading) {
                                Capsule().fill(z.color).frame(width: max(8, g.size.width * z.fraction))
                            }
                    }
                    .frame(height: 10)
                    Text(z.time).font(.footnote.monospacedDigit()).foregroundStyle(RW.Palette.ink)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Zona \(z.id)")
                .accessibilityValue(z.time)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
    }

    private func personalBest(_ text: String) -> some View {
        HStack(spacing: RW.Space.s3) {
            Image(systemName: "trophy.fill").font(.title2).foregroundStyle(RW.Palette.accent)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Novo recorde pessoal").font(.headline).foregroundStyle(RW.Palette.ink)
                Text(text).font(.subheadline).foregroundStyle(RW.Palette.ink2)
            }
            Spacer(minLength: 0)
        }
        .padding(RW.Space.s4)
        .background(RW.Palette.accentSoft, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct WorkoutSummaryMetricTile: View {
    let metric: WorkoutSummaryMetric
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s1) {
            Text(metric.label).metricLabel().lineLimit(2).minimumScaleFactor(0.8)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(metric.value).metricMD().foregroundStyle(RW.Palette.ink)
                    .lineLimit(1).minimumScaleFactor(0.6)
                if let u = metric.unit {
                    Text(u).font(.footnote).foregroundStyle(RW.Palette.ink2)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard(RW.Radius.sm, padding: RW.Space.s3)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(metric.label)
        .accessibilityValue("\(metric.value) \(metric.unit ?? "")")
    }
}

struct WorkoutSummaryBlockRow: View {
    let block: WorkoutSummaryBlock
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack { text; Spacer(minLength: RW.Space.s2); chip }
            VStack(alignment: .leading, spacing: RW.Space.s2) { text; chip }
        }
        .padding(.vertical, RW.Space.s3)
        .frame(minHeight: RW.Size.tap)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(block.name), \(block.time)")
        .accessibilityValue("\(block.result.label), \(block.detail)")
    }
    private var text: some View {
        HStack(spacing: RW.Space.s1) {
            Text(block.name).font(.body.weight(.bold)).foregroundStyle(RW.Palette.ink)
            Text("· \(block.time)").font(.body.monospacedDigit()).foregroundStyle(RW.Palette.ink2)
        }
    }
    private var chip: some View {
        HStack(spacing: RW.Space.s1) {
            Image(systemName: block.result.icon).font(.footnote.weight(.bold))
            Text(block.result.label).font(.footnote)
            Text(block.detail).font(.footnote.weight(.semibold).monospacedDigit())
        }
        .foregroundStyle(block.result.color)
        .padding(.horizontal, RW.Space.s2).padding(.vertical, RW.Space.s1)
        .background(RW.Palette.surface2, in: .rect(cornerRadius: RW.Radius.xs, style: .continuous))
    }
}

#Preview("Dark") { WorkoutSummaryView().preferredColorScheme(.dark) }
#Preview("Light") { WorkoutSummaryView().preferredColorScheme(.light) }
#Preview("Test Session") { WorkoutSummaryView(data: .mock(.test)).preferredColorScheme(.dark) }
#Preview("Free Workout") { WorkoutSummaryView(data: .mock(.free)).preferredColorScheme(.dark) }
#Preview("Partial") { WorkoutSummaryView(data: .mock(.partial)).preferredColorScheme(.dark) }
#Preview("Health failure · A11y") {
    WorkoutSummaryView(data: .mock(.healthFailure)).preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility3)
}
