import SwiftUI

/// Perfil da Sessão em tamanho `lg` (96 pt) com legenda.
struct DetalheSessaoPerfil: View {
    let blocos: [DetalheSessaoBloco]
    let descricao: String

    @ScaledMetric(relativeTo: .body) private var altura = 96.0
    private let espaco = 2.0

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            GeometryReader { geo in
                let total = max(blocos.reduce(0) { $0 + $1.segundos }, 1)
                let util = geo.size.width - espaco * Double(max(blocos.count - 1, 0))
                HStack(alignment: .bottom, spacing: espaco) {
                    ForEach(blocos) { b in
                        UnevenRoundedRectangle(topLeadingRadius: 6, bottomLeadingRadius: 0,
                                               bottomTrailingRadius: 0, topTrailingRadius: 6,
                                               style: .continuous)
                            .fill(b.tipo.cor)
                            .frame(width: max(util * b.segundos / total, 2), height: altura * b.tipo.intensidade)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            }
            .frame(height: altura)
            .accessibilityElement()
            .accessibilityLabel("Perfil da Sessão")
            .accessibilityValue(descricao)

            legenda
                .accessibilityHidden(true)
        }
    }

    private var legenda: some View {
        let tipos: [DetalheSessaoBlocoTipo] = [.aquecimento, .trabalho, .descanso, .desaquecimento]
        return HStack(spacing: RW.Space.s3) {
            ForEach(Array(tipos.enumerated()), id: \.offset) { _, t in
                Label {
                    Text(t.nome).font(.caption).foregroundStyle(RW.Palette.ink2)
                } icon: {
                    RoundedRectangle(cornerRadius: 2, style: .continuous).fill(t.cor).frame(width: 10, height: 10)
                }
                .labelStyle(.titleAndIcon)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
