import SwiftUI

struct DetalheSessaoBlocoRow: View {
    let bloco: DetalheSessaoBloco
    @ScaledMetric(relativeTo: .headline) private var alturaMarca = 36.0

    var body: some View {
        HStack(spacing: RW.Space.s3) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(bloco.tipo.cor)
                .frame(width: 12, height: alturaMarca * bloco.tipo.intensidade)
                .frame(width: 12, height: alturaMarca, alignment: .bottom)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(bloco.titulo).font(.headline).foregroundStyle(RW.Palette.ink)
                if let alvo = bloco.alvo {
                    Text(alvo).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                }
            }
            Spacer(minLength: RW.Space.s2)
            Text(bloco.duracao).font(.body.monospacedDigit()).foregroundStyle(RW.Palette.ink2)
        }
        .padding(.vertical, RW.Space.s2)
        .frame(minHeight: RW.Size.tap)
        .accessibilityElement(children: .combine)
    }
}

/// Lista de Blocos com Repetições agrupadas em "N× repetir".
struct DetalheSessaoBlocosLista: View {
    let itens: [DetalheSessaoItem]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(itens.enumerated()), id: \.element.id) { i, item in
                if i > 0 { Divider().overlay(RW.Palette.separator) }
                switch item {
                case .bloco(let b):
                    DetalheSessaoBlocoRow(bloco: b)
                case .repeticao(let vezes, let blocos):
                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(vezes)× repetir")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(RW.Palette.ink2)
                            .padding(.top, RW.Space.s2)
                        ForEach(Array(blocos.enumerated()), id: \.element.id) { j, b in
                            if j > 0 { Divider().overlay(RW.Palette.separator) }
                            DetalheSessaoBlocoRow(bloco: b)
                        }
                    }
                    .padding(.horizontal, RW.Space.s3)
                    .background(RW.Palette.surface2, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
                    .padding(.vertical, RW.Space.s2)
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("Repetição, \(vezes) vezes")
                }
            }
        }
        .rwCard()
    }
}
