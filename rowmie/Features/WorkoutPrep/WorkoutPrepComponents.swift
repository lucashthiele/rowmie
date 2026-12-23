import SwiftUI

/// Session profile (bars: width = duration, height = intensity, color = kind).
struct WorkoutPrepProfile: View {
    let blocks: [WorkoutPrepBlock]
    let label: String
    var height: CGFloat = 56

    var body: some View {
        let total = CGFloat(max(blocks.reduce(0) { $0 + $1.seconds }, 1))
        GeometryReader { geo in
            let usable = geo.size.width - 2 * CGFloat(max(blocks.count - 1, 0))
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(blocks) { b in
                    UnevenRoundedRectangle(topLeadingRadius: RW.Radius.xs, topTrailingRadius: RW.Radius.xs, style: .continuous)
                        .fill(b.kind.color)
                        .frame(width: max(usable * CGFloat(b.seconds) / total, 2), height: height * b.kind.intensity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityLabel(label)
    }
}

/// Connection pill with a reconnect action.
struct WorkoutPrepPill: View {
    enum Kind { case connected, connecting, disconnected }

    let device: String
    let symbol: String
    let kind: Kind
    let detail: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: RW.Space.s2) {
                Image(systemName: icon)
                    .foregroundStyle(tint)
                    .symbolEffect(.pulse, isActive: kind == .connecting)
                Text(device).font(.subheadline.weight(.semibold))
                Text(detail).font(.footnote)
                    .foregroundStyle(kind == .disconnected ? RW.Palette.danger : RW.Palette.ink2)
                    .lineLimit(2)
                Spacer(minLength: 0)
                if kind == .disconnected {
                    Image(systemName: "arrow.clockwise").foregroundStyle(RW.Palette.danger)
                }
            }
            .padding(.horizontal, RW.Space.s3)
            .frame(minHeight: RW.Size.tap)
            .foregroundStyle(kind == .disconnected ? RW.Palette.danger : RW.Palette.ink)
            .background(kind == .disconnected ? RW.Palette.dangerSoft : RW.Palette.surface2, in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(device), \(stateWord), \(detail)")
        .accessibilityHint(kind == .connected ? "" : String(localized: "Tap to reconnect"))
        .accessibilityAddTraits(.isButton)
    }

    private var icon: String {
        switch kind {
        case .connected: "checkmark.circle.fill"
        case .connecting: "antenna.radiowaves.left.and.right"
        case .disconnected: "exclamationmark.triangle.fill"
        }
    }
    private var tint: Color {
        switch kind {
        case .connected: RW.Palette.positive
        case .connecting: RW.Palette.caution
        case .disconnected: RW.Palette.danger
        }
    }
    private var stateWord: String {
        switch kind {
        case .connected: String(localized: "connected")
        case .connecting: String(localized: "connecting")
        case .disconnected: String(localized: "disconnected")
        }
    }
}

/// Notice/tip card with an icon.
struct WorkoutPrepNotice: View {
    let symbol: String
    let tint: Color
    let soft: Color
    let title: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: symbol)
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(soft, in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: RW.Space.s1) {
                Text(title).font(.callout.weight(.semibold))
                Text(message).font(.subheadline).foregroundStyle(RW.Palette.ink2)
            }
            Spacer(minLength: 0)
        }
        .rwCard()
        .accessibilityElement(children: .combine)
    }
}
