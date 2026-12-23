import SwiftUI

/// Live Session Profile: width = duration, height = intensity, color = kind.
struct SessionEditorProfile: View {
    let blocks: [SessionEditorBlock]
    var height: CGFloat = 96

    private var total: Double { Double(max(1, blocks.reduce(0) { $0 + $1.duration.secondsEstimated })) }

    var body: some View {
        Group {
            if blocks.isEmpty {
                RoundedRectangle(cornerRadius: RW.Radius.sm, style: .continuous)
                    .fill(RW.Palette.surface2).frame(height: height)
                    .overlay(Text("Add Blocks to see the profile").font(.footnote).foregroundStyle(RW.Palette.ink2))
            } else {
                GeometryReader { geo in
                    let gaps = CGFloat(blocks.count - 1) * 2
                    HStack(alignment: .bottom, spacing: 2) {
                        ForEach(blocks) { b in
                            UnevenRoundedRectangle(topLeadingRadius: 6, topTrailingRadius: 6)
                                .fill(b.kind.color)
                                .frame(width: max(3, (geo.size.width - gaps) * Double(b.duration.secondsEstimated) / total),
                                       height: height * b.kind.intensity)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                }
                .frame(height: height)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Session profile")
        .accessibilityValue(blocks.isEmpty ? String(localized: "No Blocks") : blocks.map { "\($0.kind.name) \($0.duration.text)" }.joined(separator: ", "))
    }
}
