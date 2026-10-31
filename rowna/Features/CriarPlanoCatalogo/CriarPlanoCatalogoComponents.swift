import SwiftUI

/// Perfil da Sessão: largura = duração, altura = intensidade, cor = tipo de Bloco.
struct CriarPlanoCatalogoPerfil: View {
    let blocos: [CriarPlanoCatalogoBloco]
    var altura: CGFloat = 28

    var body: some View {
        let total = blocos.reduce(0) { $0 + $1.minutos }
        GeometryReader { geo in
            let gaps = CGFloat(max(blocos.count - 1, 0)) * 2
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(Array(blocos.enumerated()), id: \.offset) { _, b in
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

struct CriarPlanoCatalogoPrimaryButton: View {
    let title: String
    var symbol: String? = nil
    var disabled = false
    var loading = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: RW.Space.s2) {
                if loading { ProgressView() } else if let symbol { Image(systemName: symbol) }
                Text(title).fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity, minHeight: RW.Size.control - 20)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.extraLarge)
        .buttonBorderShape(.capsule)
        .disabled(disabled || loading)
    }
}

struct CriarPlanoCatalogoSecondaryButton: View {
    let title: String
    var role: ButtonRole? = nil
    let action: () -> Void

    var body: some View {
        Button(role: role, action: action) {
            Text(title).fontWeight(.semibold).frame(maxWidth: .infinity, minHeight: RW.Size.tap)
        }
        .buttonStyle(.plain)
        .foregroundStyle(RW.Palette.ink2)
    }
}

struct CriarPlanoCatalogoAviso: View {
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

/// Cabeçalho padrão de cada passo.
struct CriarPlanoCatalogoCabecalho: View {
    let passo: CriarPlanoCatalogoPasso
    let titulo: String
    var subtitulo: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s1) {
            Text("Passo \((CriarPlanoCatalogoPasso.allCases.firstIndex(of: passo) ?? 0) + 1) de \(CriarPlanoCatalogoPasso.allCases.count)")
                .metricLabel()
            Text(titulo).font(.title2.bold()).foregroundStyle(RW.Palette.ink)
            if let subtitulo { Text(subtitulo).font(.body).foregroundStyle(RW.Palette.ink2) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Moldura de passo: conteúdo rolável + ação fixa embaixo.
struct CriarPlanoCatalogoPassoLayout<Content: View, Footer: View>: View {
    @ViewBuilder let content: Content
    @ViewBuilder let footer: Footer

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: RW.Space.s6) { content }
                    .padding(.horizontal, RW.Space.s4)
                    .padding(.vertical, RW.Space.s6)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            VStack(spacing: RW.Space.s2) { footer }
                .padding(.horizontal, RW.Space.s4)
                .padding(.vertical, RW.Space.s4)
        }
        .background(RW.Palette.bg.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }
}
