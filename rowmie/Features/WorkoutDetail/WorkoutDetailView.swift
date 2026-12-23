import SwiftUI
import Charts

struct WorkoutDetailView: View {
    var data: WorkoutDetailData = .mock(.standard)
    var onRetry: () -> Void = {}

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: RW.Space.s3)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RW.Space.s5) {
                header
                if data.health == .failed { failureBanner }
                LazyVGrid(columns: columns, spacing: RW.Space.s3) {
                    ForEach(data.metrics) { WorkoutDetailMetricTile(metric: $0) }
                }
                paceChart
                strokeChart
                heartRateChart
                if !data.blocks.isEmpty { blocksList }
                zones
            }
            .padding(.horizontal, RW.Space.s4)
            .padding(.bottom, RW.Space.s8)
        }
        .background(RW.Palette.bg)
        .navigationTitle("Workout details")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Text(data.session).font(.title.bold()).foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: RW.Space.s2) { badge; Text(data.date).font(.footnote).foregroundStyle(RW.Palette.ink2) }
                VStack(alignment: .leading, spacing: RW.Space.s2) { badge; Text(data.date).font(.footnote).foregroundStyle(RW.Palette.ink2) }
            }
            if data.health == .saved {
                Label("Saved to Apple Health", systemImage: "heart.text.square")
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
            }
        }
    }

    private var badge: some View {
        Label(data.statusLabel, systemImage: "checkmark")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(RW.Palette.positive)
            .padding(.horizontal, RW.Space.s2 + 2).padding(.vertical, RW.Space.s1)
            .background(RW.Palette.positiveSoft, in: .capsule)
    }

    private var failureBanner: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Label("Could not save to Apple Health", systemImage: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.semibold)).foregroundStyle(RW.Palette.caution)
            Text("The Workout is already saved on this device.").font(.footnote).foregroundStyle(RW.Palette.ink2)
            Button("Try again", action: onRetry)
                .font(.subheadline.weight(.semibold)).tint(RW.Palette.accent)
                .frame(minHeight: RW.Size.tap)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(RW.Space.s4)
        .background(RW.Palette.cautionSoft, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    // MARK: Charts

    private var paceChart: some View {
        WorkoutDetailChart(
            title: String(localized: "Pace"), summary: data.showsTargets ? data.onTargetSummary : nil,
            points: data.pace, bands: data.bands, color: RW.Palette.ink, isInverted: true,
            target: data.showsTargets ? data.paceTargetLower...data.paceTargetUpper : nil,
            format: { WorkoutDetailData.formatPace($0) },
            a11yDescription: String(localized: "Pace from \(WorkoutDetailData.formatPace(data.pace.map(\.value).min() ?? 0)) to \(WorkoutDetailData.formatPace(data.pace.map(\.value).max() ?? 0)) per 500 meters")
                + (data.showsTargets ? String(localized: ". Target between \(WorkoutDetailData.formatPace(data.paceTargetLower)) and \(WorkoutDetailData.formatPace(data.paceTargetUpper)). \(data.onTargetSummary)") : ""))
    }

    private var strokeChart: some View {
        WorkoutDetailChart(
            title: String(localized: "Stroke rate"), summary: nil,
            points: data.strokeRate, bands: data.bands, color: RW.Palette.lake, isInverted: false,
            target: nil, format: { String(format: "%.0f", $0) },
            a11yDescription: String(localized: "Stroke rate from \(Int(data.strokeRate.map(\.value).min() ?? 0)) to \(Int(data.strokeRate.map(\.value).max() ?? 0)) strokes per minute"))
    }

    @ViewBuilder private var heartRateChart: some View {
        if let hr = data.heartRate {
            WorkoutDetailChart(
                title: String(localized: "Heart rate"), summary: nil,
                points: hr, bands: data.bands, color: RW.Palette.zone4, isInverted: false,
                target: nil, format: { String(format: "%.0f", $0) },
                a11yDescription: String(localized: "HR from \(Int(hr.map(\.value).min() ?? 0)) to \(Int(hr.map(\.value).max() ?? 0)) beats per minute"))
        } else {
            VStack(alignment: .leading, spacing: RW.Space.s2) {
                Text("Heart rate").font(.headline)
                Text("No HR data in this Workout. The Apple Watch was not connected.")
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .rwCard()
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: Blocks

    private var blocksList: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Text("Work Blocks").font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(data.blocks.enumerated()), id: \.element.id) { i, b in
                    WorkoutDetailBlockRow(block: b)
                    if i < data.blocks.count - 1 { Divider().overlay(RW.Palette.separator) }
                }
            }
            .padding(.horizontal, RW.Space.s4)
            .background(RW.Palette.surface, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        }
    }

    // MARK: Zones

    @ViewBuilder private var zones: some View {
        if !data.zones.isEmpty {
            VStack(alignment: .leading, spacing: RW.Space.s3) {
                Text("Time in each HR Zone").font(.headline).accessibilityAddTraits(.isHeader)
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
                    .accessibilityLabel("Zone \(z.id), \(z.range) beats")
                    .accessibilityValue(z.time)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .rwCard()
        }
    }
}

extension WorkoutDetailData {
    static func formatPace(_ s: Double) -> String {
        String(format: "%d:%02d", Int(s) / 60, Int(s) % 60)
    }
}

// MARK: - Sub-views

struct WorkoutDetailChart: View {
    let title: String
    let summary: String?
    let points: [WorkoutDetailPoint]
    let bands: [WorkoutDetailBand]
    let color: Color
    let isInverted: Bool
    let target: ClosedRange<Double>?
    let format: (Double) -> String
    let a11yDescription: String

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            ViewThatFits(in: .horizontal) {
                HStack { Text(title).font(.headline); Spacer(); summaryText }
                VStack(alignment: .leading) { Text(title).font(.headline); summaryText }
            }
            Chart {
                ForEach(bands) { f in
                    RectangleMark(xStart: .value("Start", f.start), xEnd: .value("Finish", f.end))
                        .foregroundStyle(f.kind.color.opacity(0.14))
                }
                if let target {
                    RectangleMark(yStart: .value("Min. target", target.lowerBound), yEnd: .value("Max. target", target.upperBound))
                        .foregroundStyle(RW.Palette.positive.opacity(0.28))
                }
                ForEach(points) { p in
                    LineMark(x: .value("Time", p.second), y: .value(title, p.value))
                        .foregroundStyle(color)
                        .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                }
            }
            .chartYScale(domain: .automatic(includesZero: false, reversed: isInverted))
            .chartXAxis {
                AxisMarks(values: .stride(by: 600)) { v in
                    AxisValueLabel {
                        if let s = v.as(Double.self) { Text("\(Int(s) / 60) min").font(.caption).foregroundStyle(RW.Palette.ink2) }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { v in
                    AxisGridLine().foregroundStyle(RW.Palette.separator)
                    AxisValueLabel {
                        if let s = v.as(Double.self) { Text(format(s)).font(.caption).foregroundStyle(RW.Palette.ink2) }
                    }
                }
            }
            .frame(height: 150)
            .accessibilityElement()
            .accessibilityLabel(title)
            .accessibilityValue(a11yDescription)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
    }

    @ViewBuilder private var summaryText: some View {
        if let summary { Text(summary).font(.footnote).foregroundStyle(RW.Palette.ink2) }
    }
}

struct WorkoutDetailMetricTile: View {
    let metric: WorkoutDetailMetric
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

struct WorkoutDetailBlockRow: View {
    let block: WorkoutDetailBlock
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack { text; Spacer(minLength: RW.Space.s2); chips }
            VStack(alignment: .leading, spacing: RW.Space.s2) { text; chips }
        }
        .padding(.vertical, RW.Space.s3)
        .frame(minHeight: RW.Size.tap)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(block.name), \(block.time), target \(block.target)")
        .accessibilityValue(block.result.map { "\($0.label), \(block.detail)" } ?? block.detail)
    }
    private var text: some View {
        HStack(spacing: RW.Space.s1) {
            Text(block.name).font(.body.weight(.bold)).foregroundStyle(RW.Palette.ink)
            Text("· \(block.time)").font(.body.monospacedDigit()).foregroundStyle(RW.Palette.ink2)
        }
    }
    private var chips: some View {
        HStack(spacing: RW.Space.s2) {
            HStack(spacing: RW.Space.s1) {
                Text("Target").font(.footnote).foregroundStyle(RW.Palette.ink2)
                Text(block.target).font(.footnote.weight(.semibold).monospacedDigit()).foregroundStyle(RW.Palette.ink)
            }
            .chipBackground()
            if let r = block.result {
                HStack(spacing: RW.Space.s1) {
                    Image(systemName: r.icon).font(.footnote.weight(.bold))
                    Text(r.label).font(.footnote)
                    Text(block.detail).font(.footnote.weight(.semibold).monospacedDigit())
                }
                .foregroundStyle(r.color)
                .chipBackground()
            }
        }
    }
}

private extension View {
    func chipBackground() -> some View {
        padding(.horizontal, RW.Space.s2).padding(.vertical, RW.Space.s1)
            .background(RW.Palette.surface2, in: .rect(cornerRadius: RW.Radius.xs, style: .continuous))
    }
}

#Preview("Dark") { NavigationStack { WorkoutDetailView() }.preferredColorScheme(.dark) }
#Preview("Light") { NavigationStack { WorkoutDetailView() }.preferredColorScheme(.light) }
#Preview("Free") { NavigationStack { WorkoutDetailView(data: .mock(.free)) }.preferredColorScheme(.dark) }
#Preview("No HR") { NavigationStack { WorkoutDetailView(data: .mock(.noHeartRate)) }.preferredColorScheme(.dark) }
#Preview("Health failure · A11y") {
    NavigationStack { WorkoutDetailView(data: .mock(.healthFailure)) }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
