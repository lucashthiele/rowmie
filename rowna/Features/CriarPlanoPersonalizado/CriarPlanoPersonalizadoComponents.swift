import SwiftUI

/// Perfil da Sessão compacto (largura = duração, altura = intensidade, cor = tipo).
struct CriarPlanoPersonalizadoPerfil: View {
    let blocos: [CriarPlanoPersonalizadoBloco]
    var altura: CGFloat = 28

    var body: some View {
        let total = max(blocos.reduce(0) { $0 + $1.minutos }, 1)
        GeometryReader { geo in
            let gaps = CGFloat(max(blocos.count - 1, 0)) * 2
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(blocos) { b in
                    UnevenRoundedRectangle(topLeadingRadius: 4, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 4, style: .continuous)
                        .fill(b.tipo.color)
                        .frame(width: max((geo.size.width - gaps) * b.minutos / total, 2), height: altura * b.tipo.intensity)
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .frame(height: altura)
        .accessibilityElement()
        .accessibilityLabel("Perfil da Sessão: " + blocos.map { "\($0.tipo.nome) \(Int($0.minutos)) minutos" }.joined(separator: ", "))
    }
}

struct CriarPlanoPersonalizadoAviso: View {
    enum Tom { case caution, info, danger }
    let tom: Tom
    let symbol: String
    let texto: String

    private var cor: Color { switch tom { case .caution: RW.Palette.caution; case .info: RW.Palette.info; case .danger: RW.Palette.danger } }
    private var fundo: Color { switch tom { case .caution: RW.Palette.cautionSoft; case .info: RW.Palette.infoSoft; case .danger: RW.Palette.dangerSoft } }

    var body: some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: symbol).foregroundStyle(cor).accessibilityHidden(true)
            Text(texto).font(.subheadline).foregroundStyle(RW.Palette.ink).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(RW.Space.s3)
        .background(fundo, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct CriarPlanoPersonalizadoSecao<Content: View>: View {
    let titulo: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text(titulo).metricLabel().accessibilityAddTraits(.isHeader)
            content
        }
    }
}

/// Linha de uma Sessão dentro da semana.
struct CriarPlanoPersonalizadoSessaoLinha: View {
    let sessao: CriarPlanoPersonalizadoSessao
    let diasLivres: [Int]
    let onEditar: () -> Void
    let onCopiar: (Int) -> Void
    let onExcluir: () -> Void

    var body: some View {
        HStack(spacing: RW.Space.s3) {
            Button(action: onEditar) {
                HStack(spacing: RW.Space.s3) {
                    Text(CriarPlanoPersonalizadoDia.curto[sessao.dia])
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(RW.Palette.ink2)
                        .frame(minWidth: 36, alignment: .leading)
                    VStack(alignment: .leading, spacing: RW.Space.s1) {
                        HStack(spacing: RW.Space.s2) {
                            Text(sessao.nome).font(.headline).foregroundStyle(RW.Palette.ink)
                            if sessao.ehTeste {
                                Text("Teste").font(.caption.weight(.semibold))
                                    .padding(.horizontal, RW.Space.s2).padding(.vertical, 2)
                                    .foregroundStyle(RW.Palette.onLake)
                                    .background(RW.Palette.lake, in: .capsule)
                            }
                        }
                        if sessao.blocos.isEmpty {
                            Text("Sem Blocos — toque para montar").font(.subheadline).foregroundStyle(RW.Palette.caution)
                        } else {
                            CriarPlanoPersonalizadoPerfil(blocos: sessao.blocos, altura: 24)
                            Text("\(sessao.duracaoMinutos) min").font(.subheadline).foregroundStyle(RW.Palette.ink2)
                        }
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(RW.Palette.ink3)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: RW.Size.tap)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Abre o Editor de Sessão")

            Menu {
                if !diasLivres.isEmpty {
                    Menu("Copiar para…") {
                        ForEach(diasLivres, id: \.self) { d in
                            Button(CriarPlanoPersonalizadoDia.longo[d].capitalized) { onCopiar(d) }
                        }
                    }
                }
                Button("Excluir Sessão", systemImage: "trash", role: .destructive, action: onExcluir)
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.title3)
                    .foregroundStyle(RW.Palette.ink2)
                    .frame(width: RW.Size.tap, height: RW.Size.tap)
            }
            .accessibilityLabel("Mais ações para \(sessao.nome)")
        }
    }
}

/// Cartão de uma semana.
struct CriarPlanoPersonalizadoSemanaCard: View {
    let numero: Int
    let semana: CriarPlanoPersonalizadoSemana
    let diasLivres: [Int]
    let podeDuplicar: Bool
    let podeRemover: Bool
    let onAdicionar: (Int) -> Void
    let onEditar: (CriarPlanoPersonalizadoSessao) -> Void
    let onCopiar: (CriarPlanoPersonalizadoSessao, Int) -> Void
    let onExcluir: (UUID) -> Void
    let onDuplicar: () -> Void
    let onLimpar: () -> Void
    let onRemover: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            HStack {
                Text("Semana \(numero)").font(.headline).foregroundStyle(RW.Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Menu {
                    Button("Duplicar semana", systemImage: "plus.square.on.square", action: onDuplicar).disabled(!podeDuplicar)
                    Button("Limpar semana", systemImage: "eraser", action: onLimpar).disabled(semana.sessoes.isEmpty)
                    Button("Remover semana", systemImage: "trash", role: .destructive, action: onRemover).disabled(!podeRemover)
                } label: {
                    Image(systemName: "ellipsis.circle").font(.title3).foregroundStyle(RW.Palette.ink2)
                        .frame(width: RW.Size.tap, height: RW.Size.tap)
                }
                .accessibilityLabel("Ações da semana \(numero)")
            }

            if semana.sessoes.isEmpty {
                Text("Semana de descanso. Adicione uma Sessão em um dia.")
                    .font(.subheadline).foregroundStyle(RW.Palette.ink2)
            } else {
                ForEach(semana.sessoes) { s in
                    CriarPlanoPersonalizadoSessaoLinha(
                        sessao: s, diasLivres: diasLivres,
                        onEditar: { onEditar(s) },
                        onCopiar: { onCopiar(s, $0) },
                        onExcluir: { onExcluir(s.id) })
                    if s.id != semana.sessoes.last?.id { Divider().overlay(RW.Palette.separator) }
                }
            }

            Menu {
                ForEach(diasLivres, id: \.self) { d in
                    Button(CriarPlanoPersonalizadoDia.longo[d].capitalized) { onAdicionar(d) }
                }
            } label: {
                Label("Adicionar Sessão", systemImage: "plus")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: RW.Size.tap)
                    .foregroundStyle(RW.Palette.accent)
                    .background(RW.Palette.accentSoft, in: .capsule)
            }
            .disabled(diasLivres.isEmpty)
        }
        .rwCard()
    }
}
