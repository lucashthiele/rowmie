import SwiftUI

/// Perfil da Sessão: concluídos a 35 %, atual com anel, futuros plenos.
struct TreinoProfile: View {
    let blocks: [TreinoBlock]
    let currentIndex: Int

    var body: some View {
        let total = CGFloat(max(blocks.reduce(0) { $0 + $1.seconds }, 1))
        let height: CGFloat = 36
        GeometryReader { geo in
            let usable = geo.size.width - 2 * CGFloat(max(blocks.count - 1, 0))
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(Array(blocks.enumerated()), id: \.element.id) { i, b in
                    let shape = UnevenRoundedRectangle(topLeadingRadius: RW.Radius.xs, topTrailingRadius: RW.Radius.xs, style: .continuous)
                    shape.fill(b.kind.color.opacity(i < currentIndex ? 0.35 : 1))
                        .overlay { if i == currentIndex { shape.stroke(RW.Palette.ink, lineWidth: 2) } }
                        .frame(width: max(usable * CGFloat(b.seconds) / total, 2), height: height * b.kind.intensity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityLabel("Perfil da Sessão")
        .accessibilityValue("Bloco \(currentIndex + 1) de \(blocks.count)")
    }
}

/// Pílula de conexão (ícone + texto, nunca só cor).
struct TreinoConnectionPill: View {
    let name: String
    let symbol: String
    let ok: Bool
    var detail: String?
    var action: (() -> Void)?

    var body: some View {
        Button { action?() } label: {
            HStack(spacing: RW.Space.s1) {
                Image(systemName: ok ? symbol : "exclamationmark.triangle.fill")
                Text(name).font(.footnote.weight(.semibold))
                if let detail { Text(detail).font(.footnote) }
            }
            .padding(.horizontal, RW.Space.s3)
            .frame(minHeight: RW.Size.tap)
            .foregroundStyle(ok ? RW.Palette.positive : RW.Palette.danger)
            .background(ok ? RW.Palette.positiveSoft : RW.Palette.dangerSoft, in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .disabled(ok || action == nil)
        .accessibilityLabel("\(name), \(ok ? "conectado" : "desconectado")")
        .accessibilityHint(ok ? "" : "Toque para reconectar")
    }
}

/// Pace atual vs faixa do Alvo (mais rápido à esquerda).
struct TreinoPaceIndicator: View {
    let pace: Double?
    let target: TreinoPaceTarget

    var body: some View {
        let span = target.slow - target.fast
        let lo = target.fast - span, hi = target.slow + span
        let pos = pace.map { min(max(($0 - lo) / (hi - lo), 0), 1) }
        VStack(spacing: RW.Space.s1) {
            GeometryReader { geo in
                let w = geo.size.width
                ZStack(alignment: .leading) {
                    Capsule().fill(RW.Palette.surface2)
                    Capsule().fill(RW.Palette.positiveSoft).overlay(Capsule().stroke(RW.Palette.positive, lineWidth: 1))
                        .frame(width: w / 3).offset(x: w / 3)
                    if let pos {
                        Capsule().fill(RW.Palette.ink).frame(width: 6, height: 28)
                            .offset(x: pos * (w - 6))
                    }
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: 28)
            HStack {
                Text("mais rápido"); Spacer(); Text("mais lento")
            }
            .font(.caption).foregroundStyle(RW.Palette.ink3)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Faixa do Alvo \(TreinoFormat.paceShort(target.fast)) a \(TreinoFormat.paceShort(target.slow))")
    }
}

/// Estado do pace em relação ao Alvo.
struct TreinoTargetState: View {
    let state: TreinoViewModel.PaceState
    let target: TreinoPaceTarget

    var body: some View {
        let (symbol, text, tint, soft): (String, String, Color, Color) = switch state {
        case .onTarget: ("checkmark", "No alvo", RW.Palette.positive, RW.Palette.positiveSoft)
        case .slow: ("tortoise.fill", "Lento", RW.Palette.caution, RW.Palette.cautionSoft)
        case .fast: ("hare.fill", "Rápido", RW.Palette.info, RW.Palette.infoSoft)
        }
        Label("\(text) · \(TreinoFormat.paceShort(target.fast))–\(TreinoFormat.paceShort(target.slow))", systemImage: symbol)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, RW.Space.s3).padding(.vertical, RW.Space.s1)
            .background(soft, in: .capsule)
    }
}

/// Barra de Zonas de FC: a zona ativa fica alta.
struct TreinoHRZoneBar: View {
    let zone: Int?
    var dimmed = false
    var tall = false

    private static let colors = [RW.Palette.zone1, RW.Palette.zone2, RW.Palette.zone3, RW.Palette.zone4, RW.Palette.zone5]

    var body: some View {
        let full: CGFloat = tall ? 32 : 14, low: CGFloat = tall ? 10 : 5
        HStack(alignment: .bottom, spacing: 3) {
            ForEach(0..<5, id: \.self) { i in
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(Self.colors[i])
                    .frame(height: zone == i + 1 ? full : low)
            }
        }
        .frame(height: full)
        .opacity(dimmed ? 0.3 : 1)
        .accessibilityElement()
        .accessibilityLabel(zone.map { "Zona de FC \($0) de 5" } ?? "Zona de FC indisponível")
    }
}

/// Tile de métrica; valor nil mostra "—".
struct TreinoMetricTile<Extra: View>: View {
    let label: String
    let value: String?
    var unit: String?
    var footnote: String?
    @ViewBuilder var extra: Extra

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s1) {
            Text(label).metricLabel()
            HStack(alignment: .firstTextBaseline, spacing: RW.Space.s1) {
                Text(value ?? "—").metricLG()
                if value != nil, let unit { Text(unit).font(.footnote).foregroundStyle(RW.Palette.ink2) }
            }
            .lineLimit(1).minimumScaleFactor(0.6)
            if let footnote { Text(footnote).font(.footnote).foregroundStyle(RW.Palette.ink2) }
            extra
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .combine)
    }
}

extension TreinoMetricTile where Extra == EmptyView {
    init(label: String, value: String?, unit: String? = nil, footnote: String? = nil) {
        self.init(label: label, value: value, unit: unit, footnote: footnote) { EmptyView() }
    }
}

/// Faixa informativa (Pausa automática etc.).
struct TreinoBanner: View {
    let symbol: String
    let text: String
    let tint: Color
    let soft: Color

    var body: some View {
        Label(text, systemImage: symbol)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity)
            .padding(RW.Space.s3)
            .background(soft, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
            .accessibilityAddTraits(.isStaticText)
    }
}
