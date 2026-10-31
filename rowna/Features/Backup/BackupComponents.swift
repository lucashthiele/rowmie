import SwiftUI

/// Aviso reutilizável (também mostrado no Onboarding e em Ajustes).
struct BackupNotice: View {
    let icon: String
    let title: String
    let message: String
    var tint: Color = RW.Palette.caution
    var background: Color = RW.Palette.cautionSoft

    var body: some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(tint)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: RW.Space.s1) {
                Text(title).font(.headline).foregroundStyle(RW.Palette.ink)
                Text(message).font(.subheadline).foregroundStyle(RW.Palette.ink2)
            }
            Spacer(minLength: 0)
        }
        .padding(RW.Space.s4)
        .background(background, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct BackupInfoRow: View {
    let icon: String
    let label: String
    let value: String
    var tint: Color = RW.Palette.ink2

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: RW.Space.s3) {
            Image(systemName: icon)
                .foregroundStyle(tint)
                .frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).metricLabel()
                Text(value).font(.body).foregroundStyle(RW.Palette.ink)
            }
            Spacer(minLength: 0)
        }
        .frame(minHeight: RW.Size.tap)
        .accessibilityElement(children: .combine)
    }
}
