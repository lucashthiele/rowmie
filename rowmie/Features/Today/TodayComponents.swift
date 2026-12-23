import SwiftUI

// MARK: - Session profile

struct TodaySessionProfile: View {
    let blocks: [TodayBlock]
    var height: CGFloat = 56

    var body: some View {
        GeometryReader { geo in
            let total = blocks.reduce(0) { $0 + $1.weight }
            let gaps = CGFloat(max(blocks.count - 1, 0)) * 2
            let unit = (geo.size.width - gaps) / total
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(blocks) { b in
                    UnevenRoundedRectangle(topLeadingRadius: RW.Radius.xs, bottomLeadingRadius: 2,
                                           bottomTrailingRadius: 2, topTrailingRadius: RW.Radius.xs,
                                           style: .continuous)
                        .fill(b.kind.color)
                        .frame(width: max(3, unit * b.weight), height: height * b.kind.intensity)
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityLabel("Session profile")
    }
}

// MARK: - Target

struct TodayTargetChip: View {
    let target: TodayTarget
    var body: some View {
        HStack(spacing: 6) {
            Text(target.name).foregroundStyle(RW.Palette.ink2).fontWeight(.medium)
            Text(target.value).foregroundStyle(RW.Palette.ink)
        }
        .font(.footnote.weight(.semibold))
        .padding(.horizontal, RW.Space.s3).padding(.vertical, 6)
        .background(RW.Palette.surface2, in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Status badge

struct TodayStatusBadge: View {
    enum Kind { case done, test }
    let kind: Kind

    private var text: String { kind == .done ? String(localized: "Completed") : String(localized: "Test Session") }
    private var symbol: String { kind == .done ? "checkmark" : "stopwatch" }
    private var fg: Color { kind == .done ? RW.Palette.positive : RW.Palette.lake }
    private var bg: Color { kind == .done ? RW.Palette.positiveSoft : RW.Palette.lakeSoft }

    var body: some View {
        Label(text, systemImage: symbol)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(fg)
            .padding(.horizontal, 10).frame(minHeight: 24)
            .background(bg, in: Capsule())
    }
}

// MARK: - Suggestion banner

struct TodaySuggestionBanner: View {
    let suggestion: TodaySuggestion
    let onPrimary: () -> Void
    let onSecondary: () -> Void

    private var fg: Color { suggestion.tone == .lake ? RW.Palette.lake : RW.Palette.caution }
    private var bg: Color { suggestion.tone == .lake ? RW.Palette.lakeSoft : RW.Palette.cautionSoft }

    var body: some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: suggestion.icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(fg)
                .frame(width: 36, height: 36)
                .background(bg, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: RW.Space.s1) {
                Text(suggestion.title).font(.callout.weight(.semibold)).foregroundStyle(RW.Palette.ink)
                Text(suggestion.body).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: RW.Space.s2) { buttons }
                    VStack(alignment: .leading, spacing: RW.Space.s2) { buttons }
                }
                .padding(.top, RW.Space.s2)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder private var buttons: some View {
        Button(suggestion.primary, action: onPrimary)
            .buttonStyle(.bordered).tint(RW.Palette.accent)
            .buttonBorderShape(.capsule).controlSize(.small)
        Button(suggestion.secondary, action: onSecondary)
            .buttonStyle(.bordered).tint(RW.Palette.ink2)
            .buttonBorderShape(.capsule).controlSize(.small)
    }
}

// MARK: - Week strip

struct TodayWeekStrip: View {
    let days: [TodayWeekDay]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(days) { day in
                VStack(spacing: RW.Space.s1) {
                    Text(day.letter).font(.caption.weight(.medium)).foregroundStyle(RW.Palette.ink2)
                    Text("\(day.number)")
                        .font(.system(.body, design: .rounded).weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(day.isToday ? RW.Palette.onAccent : RW.Palette.ink)
                        .frame(minWidth: 32, minHeight: 32)
                        .background { if day.isToday { Circle().fill(RW.Palette.accent) } }
                    marker(day.marker).frame(height: 12)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Self.label(for: day))
            }
        }
        .padding(.vertical, RW.Space.s2)
    }

    @ViewBuilder private func marker(_ m: TodayDayMarker) -> some View {
        switch m {
        case .none: Color.clear.frame(width: 8, height: 8)
        case .done: Circle().fill(RW.Palette.positive).frame(width: 8, height: 8)
        case .partial: Circle().fill(RW.Palette.caution).frame(width: 8, height: 8)
        case .pending: Circle().strokeBorder(RW.Palette.ink3, lineWidth: 1.5).frame(width: 8, height: 8)
        case .test: Circle().fill(RW.Palette.lake).frame(width: 8, height: 8)
        case .skipped: Text("–").font(.caption2.weight(.bold)).foregroundStyle(RW.Palette.ink3)
        }
    }

    private static func label(for day: TodayWeekDay) -> String {
        let status: String
        switch day.marker {
        case .none: status = String(localized: "rest")
        case .done: status = String(localized: "Session completed")
        case .partial: status = String(localized: "Session partially completed")
        case .pending: status = String(localized: "Session pending")
        case .test: status = String(localized: "Test Session")
        case .skipped: status = String(localized: "Session skipped")
        }
        return day.isToday ? String(localized: "Today, day \(day.number), \(status)") : String(localized: "Day \(day.number), \(status)")
    }
}
