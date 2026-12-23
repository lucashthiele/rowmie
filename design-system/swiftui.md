# SwiftUI

Como os tokens viram código no app. `tokens.json` é a fonte; o Swift espelha os nomes em camelCase.

## Cores → Asset Catalog

Cada token de cor vira um **Color Set** em `Assets.xcassets/Colors/` com aparência *Any* (valor `light`) e *Dark* (valor `dark`). O Asset Catalog exige *Any* como base, mas o app roda em escuro por padrão:

```swift
enum Appearance: String, CaseIterable { case dark, light, system }

@main
struct RowmieApp: App {
    @AppStorage("appearance") private var appearance: Appearance = .dark

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(appearance == .dark ? .dark : appearance == .light ? .light : nil)
        }
    }
}
```

O `fullScreenCover` do Treino aplica `.preferredColorScheme(.dark)` de novo, para ficar escuro mesmo com Claro escolhido. Em `#Preview`, use `.preferredColorScheme(.dark)` como padrão e confira o claro numa segunda prévia. O nome do asset é o token em PascalCase: `bg` → `Background`, `ink-2` → `Ink2`, `block-warmup` → `BlockWarmup`, `zone-3` → `Zone3`. `accent` é o `AccentColor` do projeto, então `.tint` e controles do sistema já saem laranja.

Com "Generate Swift Asset Symbol Extensions" ligado no target, o Xcode gera `Color.ink2`, `Color.blockWarmup` etc. Envolva num namespace para que o autocomplete mostre só o sistema:

```swift
enum RW {
    enum Palette {
        static let bg = Color.background
        static let surface = Color.surface
        static let surface2 = Color.surface2
        static let ink = Color.ink
        static let ink2 = Color.ink2
        static let ink3 = Color.ink3
        static let accent = Color.accentColor
        static let lake = Color.lake
        static let positive = Color.positive
        static let caution = Color.caution
        static let info = Color.info
        static let danger = Color.danger
    }
}

extension BlockKind {          // warmup, work, rest, cooldown
    var color: Color {
        switch self {
        case .warmup: .blockWarmup
        case .work: .accentColor
        case .rest: .blockRest
        case .cooldown: .blockCooldown
        }
    }
    /// Altura relativa no Perfil da Sessão.
    var intensity: CGFloat {
        switch self {
        case .warmup: 0.45
        case .work: 1.0
        case .rest: 0.22
        case .cooldown: 0.35
        }
    }
}
```

## Tipografia

Texto sempre por `Font.TextStyle` — nunca `.system(size:)` para texto.

| Token | SwiftUI |
|---|---|
| `largeTitle` | `.largeTitle.bold()` (vem do `.navigationTitle`) |
| `title1` | `.title.bold()` |
| `title2` | `.title2.bold()` |
| `title3` | `.title3.weight(.semibold)` |
| `headline` | `.headline` |
| `body` | `.body` |
| `callout` | `.callout` |
| `subheadline` | `.subheadline` |
| `footnote` | `.footnote` |
| `caption1` | `.caption` |
| `caption2` | `.caption2` |

Métricas usam tamanho escalável relativo a um TextStyle:

```swift
struct MetricFont: ViewModifier {
    @ScaledMetric(relativeTo: .largeTitle) private var size: CGFloat
    let weight: Font.Weight

    init(_ base: CGFloat, weight: Font.Weight = .bold) {
        _size = ScaledMetric(wrappedValue: base, relativeTo: .largeTitle)
        self.weight = weight
    }

    func body(content: Content) -> some View {
        content
            .font(.system(size: size, weight: weight, design: .rounded))
            .monospacedDigit()
    }
}

extension View {
    func metricHero() -> some View { modifier(MetricFont(88)) }   // pace atual no Treino
    func metricXL() -> some View { modifier(MetricFont(56)) }     // restante do Bloco
    func metricLG() -> some View { modifier(MetricFont(34, weight: .semibold)) }
    func metricMD() -> some View { modifier(MetricFont(22, weight: .semibold)) }
    func metricLabel() -> some View {
        font(.footnote.weight(.semibold)).textCase(.uppercase).foregroundStyle(RW.Palette.ink2)
    }
}
```

Na tela de Treino limite o Dynamic Type do número herói (`.dynamicTypeSize(...DynamicTypeSize.accessibility2)`) para ele nunca quebrar linha.

## Espaço e forma

```swift
extension RW {
    enum Space { static let s1 = 4.0, s2 = 8.0, s3 = 12.0, s4 = 16.0, s5 = 20.0, s6 = 24.0, s8 = 32.0, s10 = 40.0 }
    enum Radius { static let xs = 6.0, sm = 10.0, md = 16.0, lg = 24.0 }
    enum Size { static let tap = 44.0, control = 54.0, controlSmall = 36.0, bar = 56.0 }
}

extension View {
    func rwCard(_ radius: CGFloat = RW.Radius.md, padding: CGFloat = RW.Space.s4) -> some View {
        self.padding(padding)
            .background(RW.Palette.surface, in: .rect(cornerRadius: radius, style: .continuous))
    }
}
```

Botões grandes: `Button { … }.buttonStyle(.borderedProminent).controlSize(.extraLarge).buttonBorderShape(.capsule)` com `.frame(maxWidth: .infinity)`. O estilo do sistema já pega `AccentColor`; não reescreva um `ButtonStyle` só para pintar.

## Gráficos

Use **Swift Charts**. Pace no eixo Y é invertido (`.chartYScale(domain: .automatic(reversed: true))`): mais rápido fica em cima. Linha de pace em `ink`, faixa do Alvo como `RectangleMark` em `positive-soft`, FC em `zone-*` por zona, Pace de referência em `lake`.
