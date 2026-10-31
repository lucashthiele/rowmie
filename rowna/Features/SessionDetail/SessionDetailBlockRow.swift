import SwiftUI

struct SessionDetailBlockRow: View {
    let block: SessionDetailBlock
    @ScaledMetric(relativeTo: .headline) private var heightMark = 36.0

    var body: some View {
        HStack(spacing: RW.Space.s3) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(block.kind.color)
                .frame(width: 12, height: heightMark * block.kind.intensity)
                .frame(width: 12, height: heightMark, alignment: .bottom)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(block.title).font(.headline).foregroundStyle(RW.Palette.ink)
                if let target = block.target {
                    Text(target).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                }
            }
            Spacer(minLength: RW.Space.s2)
            Text(block.duration).font(.body.monospacedDigit()).foregroundStyle(RW.Palette.ink2)
        }
        .padding(.vertical, RW.Space.s2)
        .frame(minHeight: RW.Size.tap)
        .accessibilityElement(children: .combine)
    }
}

/// List of Blocks with Repeats grouped as "N× repetir".
struct SessionDetailBlocksList: View {
    let items: [SessionDetailItem]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { i, item in
                if i > 0 { Divider().overlay(RW.Palette.separator) }
                switch item {
                case .block(let b):
                    SessionDetailBlockRow(block: b)
                case .repeatGroup(let times, let blocks):
                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(times)× repetir")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(RW.Palette.ink2)
                            .padding(.top, RW.Space.s2)
                        ForEach(Array(blocks.enumerated()), id: \.element.id) { j, b in
                            if j > 0 { Divider().overlay(RW.Palette.separator) }
                            SessionDetailBlockRow(block: b)
                        }
                    }
                    .padding(.horizontal, RW.Space.s3)
                    .background(RW.Palette.surface2, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
                    .padding(.vertical, RW.Space.s2)
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("Repetição, \(times) vezes")
                }
            }
        }
        .rwCard()
    }
}
