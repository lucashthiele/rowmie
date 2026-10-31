import SwiftUI

/// Perfil da Sessão ao vivo: largura = duração, altura = intensidade, cor = tipo.
struct EditorSessaoPerfil: View {
    let blocos: [EditorSessaoBloco]
    var altura: CGFloat = 96

    private var total: Double { Double(max(1, blocos.reduce(0) { $0 + $1.duracao.segundosEstimados })) }

    var body: some View {
        Group {
            if blocos.isEmpty {
                RoundedRectangle(cornerRadius: RW.Radius.sm, style: .continuous)
                    .fill(RW.Palette.surface2).frame(height: altura)
                    .overlay(Text("Adicione Blocos para ver o perfil").font(.footnote).foregroundStyle(RW.Palette.ink2))
            } else {
                GeometryReader { geo in
                    let gaps = CGFloat(blocos.count - 1) * 2
                    HStack(alignment: .bottom, spacing: 2) {
                        ForEach(blocos) { b in
                            UnevenRoundedRectangle(topLeadingRadius: 6, topTrailingRadius: 6)
                                .fill(b.tipo.cor)
                                .frame(width: max(3, (geo.size.width - gaps) * Double(b.duracao.segundosEstimados) / total),
                                       height: altura * b.tipo.intensidade)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                }
                .frame(height: altura)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Perfil da Sessão")
        .accessibilityValue(blocos.isEmpty ? "Sem Blocos" : blocos.map { "\($0.tipo.nome) \($0.duracao.texto)" }.joined(separator: ", "))
    }
}
