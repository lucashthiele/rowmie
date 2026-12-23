import SwiftUI

/// Session profile: completed at 35 %, current with a ring, upcoming at full strength.
struct WorkoutProfile: View {
    let blocks: [WorkoutBlock]
    let currentIndex: Int

    var body: some View {
        let total = CGFloat(max(blocks.reduce(0) { $0 + $1.seconds }, 1))
        let height: CGFloat = 36
        GeometryReader { geo in
            let usable = geo.size.width - 2 * CGFloat(max(blocks.count - 1, 0))
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(Array(blocks.enumerated()), id: \.element.id) { i, b in
                    let shape = UnevenRoundedRectangle(topLeadingRadius: RW.Radius.xs, topTrailingRadius: RW.Radius.xs, style: .continuous)
                    shape.fill(b.kind.color.opacity(i < currentIndex ? 0.35 : 1))
                        .overlay { if i == currentIndex { shape.stroke(RW.Palette.ink, lineWidth: 2) } }
                        .frame(width: max(usable * CGFloat(b.seconds) / total, 2), height: height * b.kind.intensity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityLabel("Session profile")
        .accessibilityValue("Block \(currentIndex + 1) of \(blocks.count)")
    }
}

/// Connection pill (icon + text, never color alone).
struct WorkoutConnectionPill: View {
    let name: String
    let symbol: String
    let ok: Bool
    var detail: String?
    var action: (() -> Void)?

    var body: some View {
        Button { action?() } label: {
            HStack(spacing: RW.Space.s1) {
                Image(systemName: ok ? symbol : "exclamationmark.triangle.fill")
                Text(name).font(.footnote.weight(.semibold))
                if let detail { Text(detail).font(.footnote) }
            }
            .padding(.horizontal, RW.Space.s3)
            .frame(minHeight: RW.Size.tap)
            .foregroundStyle(ok ? RW.Palette.positive : RW.Palette.danger)
            .background(ok ? RW.Palette.positiveSoft : RW.Palette.dangerSoft, in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .disabled(ok || action == nil)
        .accessibilityLabel("\(name), \(ok ? String(localized: "connected") : String(localized: "disconnected"))")
        .accessibilityHint(ok ? "" : String(localized: "Tap to reconnect"))
    }
}

/// Current pace vs the Target range (faster on the left).
struct WorkoutPaceIndicator: View {
    let pace: Double?
    let target: WorkoutPaceTarget

    var body: some View {
        let span = target.slow - target.fast
        let lo = target.fast - span, hi = target.slow + span
        let pos = pace.map { min(max(($0 - lo) / (hi - lo), 0), 1) }
        VStack(spacing: RW.Space.s1) {
            GeometryReader { geo in
                let w = geo.size.width
                ZStack(alignment: .leading) {
                    Capsule().fill(RW.Palette.surface2)
                    Capsule().fill(RW.Palette.positiveSoft).overlay(Capsule().stroke(RW.Palette.positive, lineWidth: 1))
                        .frame(width: w / 3).offset(x: w / 3)
                    if let pos {
                        Capsule().fill(RW.Palette.ink).frame(width: 6, height: 28)
                            .offset(x: pos * (w - 6))
                    }
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: 28)
            HStack {
                Text("faster"); Spacer(); Text("slower")
            }
            .font(.caption).foregroundStyle(RW.Palette.ink3)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Target range \(WorkoutFormat.paceShort(target.fast)) to \(WorkoutFormat.paceShort(target.slow))")
    }
}

/// Pace state relative to the Target.
struct WorkoutTargetState: View {
    let state: WorkoutViewModel.PaceState
    let target: WorkoutPaceTarget

    var body: some View {
        let (symbol, text, tint, soft): (String, String, Color, Color) = switch state {
        case .onTarget: ("checkmark", String(localized: "On target"), RW.Palette.positive, RW.Palette.positiveSoft)
        case .slow: ("tortoise.fill", String(localized: "Slow"), RW.Palette.caution, RW.Palette.cautionSoft)
        case .fast: ("hare.fill", String(localized: "Fast"), RW.Palette.info, RW.Palette.infoSoft)
        }
        Label("\(text) · \(WorkoutFormat.paceShort(target.fast))–\(WorkoutFormat.paceShort(target.slow))", systemImage: symbol)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, RW.Space.s3).padding(.vertical, RW.Space.s1)
            .background(soft, in: .capsule)
    }
}

/// Heart Rate Zone bar: the active zone is tall.
struct WorkoutHRZoneBar: View {
    let zone: Int?
    var dimmed = false
    var tall = false

    private static let colors = [RW.Palette.zone1, RW.Palette.zone2, RW.Palette.zone3, RW.Palette.zone4, RW.Palette.zone5]

    var body: some View {
        let full: CGFloat = tall ? 32 : 14, low: CGFloat = tall ? 10 : 5
        HStack(alignment: .bottom, spacing: 3) {
            ForEach(0..<5, id: \.self) { i in
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(Self.colors[i])
                    .frame(height: zone == i + 1 ? full : low)
            }
        }
        .frame(height: full)
        .opacity(dimmed ? 0.3 : 1)
        .accessibilityElement()
        .accessibilityLabel(zone.map { String(localized: "HR Zone \($0) of 5") } ?? String(localized: "HR Zone unavailable"))
    }
}

/// Metric tile; a nil value shows "—".
struct WorkoutMetricTile<Extra: View>: View {
    let label: String
    let value: String?
    var unit: String?
    var footnote: String?
    @ViewBuilder var extra: Extra

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s1) {
            Text(label).metricLabel()
            HStack(alignment: .firstTextBaseline, spacing: RW.Space.s1) {
                Text(value ?? "—").metricLG()
                if value != nil, let unit { Text(unit).font(.footnote).foregroundStyle(RW.Palette.ink2) }
            }
            .lineLimit(1).minimumScaleFactor(0.6)
            if let footnote { Text(footnote).font(.footnote).foregroundStyle(RW.Palette.ink2) }
            extra
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .combine)
    }
}

extension WorkoutMetricTile where Extra == EmptyView {
    init(label: String, value: String?, unit: String? = nil, footnote: String? = nil) {
        self.init(label: label, value: value, unit: unit, footnote: footnote) { EmptyView() }
    }
}

/// Informational banner (Auto-pause etc.).
struct WorkoutBanner: View {
    let symbol: String
    let text: String
    let tint: Color
    let soft: Color

    var body: some View {
        Label(text, systemImage: symbol)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity)
            .padding(RW.Space.s3)
            .background(soft, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
            .accessibilityAddTraits(.isStaticText)
    }
}
