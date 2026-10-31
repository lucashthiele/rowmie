import SwiftUI

struct SessionEditorBlockRow: View {
    let block: SessionEditorBlock
    let reference: Double
    @ScaledMetric private var mark = 44.0

    var body: some View {
        HStack(spacing: RW.Space.s3) {
            RoundedRectangle(cornerRadius: 3, style: .continuous).fill(block.kind.color)
                .frame(width: 12, height: mark * block.kind.intensity + 12)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(block.kind.name) · \(block.duration.text)").font(.headline)
                if let a = block.target {
                    Text(SessionEditorFormat.target(a, reference: reference))
                        .font(.subheadline).foregroundStyle(RW.Palette.ink2).monospacedDigit()
                }
                if !block.text.isEmpty {
                    Text(block.text).font(.footnote).foregroundStyle(RW.Palette.ink3)
                }
            }
            Spacer(minLength: RW.Space.s2)
            Text((block.duration.byDistance ? "≈ " : "") + SessionEditorFormat.time(block.duration.secondsEstimated))
                .font(.subheadline).monospacedDigit().foregroundStyle(RW.Palette.ink2)
        }
        .padding(.vertical, RW.Space.s1)
        .accessibilityElement(children: .combine)
    }
}
