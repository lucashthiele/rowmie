import SwiftUI

struct EditorSessaoBlocoLinha: View {
    let bloco: EditorSessaoBloco
    let referencia: Double
    @ScaledMetric private var marca = 44.0

    var body: some View {
        HStack(spacing: RW.Space.s3) {
            RoundedRectangle(cornerRadius: 3, style: .continuous).fill(bloco.tipo.cor)
                .frame(width: 12, height: marca * bloco.tipo.intensidade + 12)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(bloco.tipo.nome) · \(bloco.duracao.texto)").font(.headline)
                if let a = bloco.alvo {
                    Text(EditorSessaoFormato.alvo(a, referencia: referencia))
                        .font(.subheadline).foregroundStyle(RW.Palette.ink2).monospacedDigit()
                }
                if !bloco.texto.isEmpty {
                    Text(bloco.texto).font(.footnote).foregroundStyle(RW.Palette.ink3)
                }
            }
            Spacer(minLength: RW.Space.s2)
            Text((bloco.duracao.porDistancia ? "≈ " : "") + EditorSessaoFormato.tempo(bloco.duracao.segundosEstimados))
                .font(.subheadline).monospacedDigit().foregroundStyle(RW.Palette.ink2)
        }
        .padding(.vertical, RW.Space.s1)
        .accessibilityElement(children: .combine)
    }
}
