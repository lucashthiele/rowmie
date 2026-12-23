import SwiftUI

/// Session Profile at `lg` size (96 pt) with caption.
struct SessionDetailProfile: View {
    let blocks: [SessionDetailBlock]
    let description: String

    @ScaledMetric(relativeTo: .body) private var height = 96.0
    private let spacing = 2.0

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            GeometryReader { geo in
                let total = max(blocks.reduce(0) { $0 + $1.seconds }, 1)
                let usable = geo.size.width - spacing * Double(max(blocks.count - 1, 0))
                HStack(alignment: .bottom, spacing: spacing) {
                    ForEach(blocks) { b in
                        UnevenRoundedRectangle(topLeadingRadius: 6, bottomLeadingRadius: 0,
                                               bottomTrailingRadius: 0, topTrailingRadius: 6,
                                               style: .continuous)
                            .fill(b.kind.color)
                            .frame(width: max(usable * b.seconds / total, 2), height: height * b.kind.intensity)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            }
            .frame(height: height)
            .accessibilityElement()
            .accessibilityLabel("Perfil da Sessão")
            .accessibilityValue(description)

            caption
                .accessibilityHidden(true)
        }
    }

    private var caption: some View {
        let kinds: [SessionDetailBlockKind] = [.warmup, .work, .rest, .cooldown]
        return HStack(spacing: RW.Space.s3) {
            ForEach(Array(kinds.enumerated()), id: \.offset) { _, t in
                Label {
                    Text(t.name).font(.caption).foregroundStyle(RW.Palette.ink2)
                } icon: {
                    RoundedRectangle(cornerRadius: 2, style: .continuous).fill(t.color).frame(width: 10, height: 10)
                }
                .labelStyle(.titleAndIcon)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
