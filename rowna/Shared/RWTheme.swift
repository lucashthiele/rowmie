import SwiftUI
import UIKit

extension Color {
    /// Cor dinâmica claro/escuro a partir de hex RGB.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
                  blue: CGFloat(hex & 0xff) / 255, alpha: 1)
    }
}

/// Namespace do design system (espelha design-system/tokens.json).
enum RW {
    enum Palette {
        static let bg = Color(light: 0xf4f2ee, dark: 0x0a0d0f)
        static let surface = Color(light: 0xffffff, dark: 0x15191c)
        static let surface2 = Color(light: 0xebe8e2, dark: 0x20262a)
        static let separator = Color(light: 0xdcd7ce, dark: 0x2e353a)
        static let ink = Color(light: 0x111619, dark: 0xf2f0eb)
        static let ink2 = Color(light: 0x545d64, dark: 0xa7b0b6)
        static let ink3 = Color(light: 0x5f676d, dark: 0x8c959c)
        static let accent = Color(light: 0xb53b0a, dark: 0xff7a3d)
        static let onAccent = Color(light: 0xffffff, dark: 0x1c0b02)
        static let accentSoft = Color(light: 0xfdeee5, dark: 0x3a1e10)
        static let lake = Color(light: 0x0f5257, dark: 0x5cc3c9)
        static let onLake = Color(light: 0xffffff, dark: 0x04191b)
        static let lakeSoft = Color(light: 0xdcecec, dark: 0x0f2a2c)
        static let blockWarmup = Color(light: 0xb37a00, dark: 0xf0b93a)
        static let blockWork = accent
        static let blockRest = Color(light: 0x87909a, dark: 0x66717a)
        static let blockCooldown = Color(light: 0x2b7a80, dark: 0x4fb8bf)
        static let zone1 = Color(light: 0x748e99, dark: 0x8fa9b4)
        static let zone2 = Color(light: 0x2b8a8f, dark: 0x4fc0c6)
        static let zone3 = Color(light: 0xb58300, dark: 0xf2be3d)
        static let zone4 = Color(light: 0xd9600f, dark: 0xff8a45)
        static let zone5 = Color(light: 0xb3261e, dark: 0xff5a4e)
        static let positive = Color(light: 0x13774f, dark: 0x45d39c)
        static let positiveSoft = Color(light: 0xdff3ea, dark: 0x0f2a20)
        static let caution = Color(light: 0x9a5300, dark: 0xf5a524)
        static let cautionSoft = Color(light: 0xfbeed8, dark: 0x33240b)
        static let info = Color(light: 0x1f5fae, dark: 0x6aa8ff)
        static let infoSoft = Color(light: 0xe2ecf8, dark: 0x14233a)
        static let danger = Color(light: 0xb42318, dark: 0xff6b5e)
        static let dangerSoft = Color(light: 0xfbe3e0, dark: 0x3a1512)
    }
    enum Space { static let s1 = 4.0, s2 = 8.0, s3 = 12.0, s4 = 16.0, s5 = 20.0, s6 = 24.0, s8 = 32.0, s10 = 40.0 }
    enum Radius { static let xs = 6.0, sm = 10.0, md = 16.0, lg = 24.0 }
    enum Size { static let tap = 44.0, control = 54.0, controlSmall = 36.0, bar = 56.0 }
}

extension View {
    func rwCard(_ radius: CGFloat = RW.Radius.md, padding: CGFloat = RW.Space.s4) -> some View {
        self.padding(padding)
            .background(RW.Palette.surface, in: .rect(cornerRadius: radius, style: .continuous))
    }
    func metricLabel() -> some View {
        font(.footnote.weight(.semibold)).textCase(.uppercase).foregroundStyle(RW.Palette.ink2)
    }
}

struct MetricFont: ViewModifier {
    @ScaledMetric private var size: CGFloat
    let weight: Font.Weight
    init(_ base: CGFloat, weight: Font.Weight = .bold) {
        _size = ScaledMetric(wrappedValue: base, relativeTo: .largeTitle)
        self.weight = weight
    }
    func body(content: Content) -> some View {
        content.font(.system(size: size, weight: weight, design: .rounded)).monospacedDigit()
    }
}

extension View {
    func metricHero() -> some View { modifier(MetricFont(88)) }
    func metricXL() -> some View { modifier(MetricFont(56)) }
    func metricLG() -> some View { modifier(MetricFont(34, weight: .semibold)) }
    func metricMD() -> some View { modifier(MetricFont(22, weight: .semibold)) }
}
