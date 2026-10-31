import SwiftUI

/// Standard header for each step: symbol, title and text.
struct OnboardingHeader: View {
    let symbol: String
    let title: String
    let message: String
    var tint: Color = RW.Palette.accent

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Image(systemName: symbol)
                .font(.largeTitle)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(tint)
                .accessibilityHidden(true)
            Text(title)
                .font(.title.bold())
                .foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .font(.body)
                .foregroundStyle(RW.Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// "What the app reads / writes" row.
struct OnboardingInfoRow: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: symbol)
                .foregroundStyle(RW.Palette.accent)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: RW.Space.s1) {
                Text(title).font(.headline).foregroundStyle(RW.Palette.ink)
                Text(detail).font(.subheadline).foregroundStyle(RW.Palette.ink2)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Notice for denied permission / no Bluetooth, with a shortcut to iOS Settings.
struct OnboardingNotice: View {
    let title: String
    let message: String
    var showSettings = true
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Label(title, systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
                .foregroundStyle(RW.Palette.caution)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(RW.Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
            if showSettings {
                Button("Abrir Ajustes") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .buttonBorderShape(.capsule)
                .frame(minHeight: RW.Size.tap)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(RW.Space.s4)
        .background(RW.Palette.cautionSoft, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
    }
}

struct OnboardingPrimaryButton: View {
    let title: String
    var symbol: String?
    var disabled = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                if let symbol { Image(systemName: symbol) }
                Text(title)
            }
            .frame(maxWidth: .infinity, minHeight: RW.Size.control - 20)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.extraLarge)
        .buttonBorderShape(.capsule)
        .disabled(disabled)
    }
}

struct OnboardingSecondaryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).frame(maxWidth: .infinity, minHeight: RW.Size.control - 20)
        }
        .buttonStyle(.bordered)
        .controlSize(.extraLarge)
        .buttonBorderShape(.capsule)
        .tint(RW.Palette.ink2)
    }
}

/// Strip of the 5 Heart Rate Zones (HRZoneBar with no active zone) + list of limits.
struct OnboardingZoneList: View {
    let zones: [OnboardingHRZone]

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(zones) { z in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(z.color)
                        .frame(height: CGFloat(8 + z.id * 4))
                }
            }
            .accessibilityHidden(true)
            ForEach(zones) { z in
                HStack {
                    Text(z.label).font(.headline).foregroundStyle(RW.Palette.ink)
                    Spacer()
                    Text("\(z.lower)–\(z.upper) bpm")
                        .font(.body).monospacedDigit().foregroundStyle(RW.Palette.ink2)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Zona \(z.id), \(z.lower) a \(z.upper) batimentos por minuto")
            }
        }
        .rwCard()
    }
}
