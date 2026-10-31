import SwiftUI
import Charts

struct ResumoTreinoView: View {
    var dados: ResumoTreinoDados = .mock(.padrao)
    var onConcluir: () -> Void = {}
    var onAtualizarPace: () -> Void = {}
    var onTentarNovamente: () -> Void = {}

    @State private var falhaHealth: Bool

    init(dados: ResumoTreinoDados = .mock(.padrao), onConcluir: @escaping () -> Void = {},
         onAtualizarPace: @escaping () -> Void = {}, onTentarNovamente: @escaping () -> Void = {}) {
        self.dados = dados
        self.onConcluir = onConcluir
        self.onAtualizarPace = onAtualizarPace
        self.onTentarNovamente = onTentarNovamente
        _falhaHealth = State(initialValue: dados.falhaHealth)
    }

    private let colunas = [GridItem(.adaptive(minimum: 100), spacing: RW.Space.s3)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: RW.Space.s5) {
                    cabecalho
                    if falhaHealth { faixaFalha }
                    if let info = dados.parcialInfo { faixaParcial(info) }
                    LazyVGrid(columns: colunas, spacing: RW.Space.s3) {
                        ForEach(dados.metricas) { ResumoTreinoMetricTile(metrica: $0) }
                    }
                    if let tempo = dados.testeTempo { cartaoTeste(tempo) }
                    if dados.mostraAlvos { grafico }
                    if !dados.blocos.isEmpty { listaBlocos }
                    zonas
                    if let r = dados.recorde { recorde(r) }
                }
                .padding(.horizontal, RW.Space.s4)
                .padding(.bottom, RW.Space.s8)
            }
            .background(RW.Palette.bg)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Concluir", action: onConcluir).fontWeight(.semibold)
                }
            }
        }
    }

    private var cabecalho: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Text(dados.titulo).font(.title.bold()).foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: RW.Space.s2) { badge; sessao }
                VStack(alignment: .leading, spacing: RW.Space.s2) { badge; sessao }
            }
            if !falhaHealth {
                Label("Salvo no Apple Health", systemImage: "heart.text.square")
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
            }
        }
    }

    private var badge: some View {
        Label(dados.statusRotulo, systemImage: dados.parcialInfo == nil ? "checkmark" : "circle.lefthalf.filled")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(RW.Palette.positive)
            .padding(.horizontal, RW.Space.s2 + 2).padding(.vertical, RW.Space.s1)
            .background(RW.Palette.positiveSoft, in: .capsule)
    }
    private var sessao: some View {
        Text(dados.sessao).font(.footnote).foregroundStyle(RW.Palette.ink2)
    }

    private var faixaFalha: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Label("Não foi possível salvar no Apple Health", systemImage: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.semibold)).foregroundStyle(RW.Palette.caution)
            Text("O Treino já está salvo no aparelho.").font(.footnote).foregroundStyle(RW.Palette.ink2)
            Button("Tentar de novo") { onTentarNovamente() }
                .font(.subheadline.weight(.semibold)).tint(RW.Palette.accent)
                .frame(minHeight: RW.Size.tap)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .background(RW.Palette.cautionSoft, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    private func faixaParcial(_ texto: String) -> some View {
        Label(texto, systemImage: "info.circle")
            .font(.subheadline).foregroundStyle(RW.Palette.info)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(RW.Space.s3)
            .background(RW.Palette.infoSoft, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
    }

    private func cartaoTeste(_ tempo: String) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Sessão de teste").metricLabel()
            Text(tempo).metricLG().foregroundStyle(RW.Palette.lake)
            Text("Atualizar Pace de referência para 2:04,0?")
                .font(.callout).foregroundStyle(RW.Palette.ink)
            Text("O Pace de referência só muda se você confirmar.")
                .font(.footnote).foregroundStyle(RW.Palette.ink2)
            Button("Atualizar Pace de referência", action: onAtualizarPace)
                .buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
                .tint(RW.Palette.lake)
                .frame(minHeight: RW.Size.tap)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(RW.Space.s4)
        .background(RW.Palette.lakeSoft, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
    }

    private var grafico: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            ViewThatFits(in: .horizontal) {
                HStack { Text("Pace × Alvo").font(.headline); Spacer(); Text(dados.noAlvoResumo).font(.footnote).foregroundStyle(RW.Palette.ink2) }
                VStack(alignment: .leading) { Text("Pace × Alvo").font(.headline); Text(dados.noAlvoResumo).font(.footnote).foregroundStyle(RW.Palette.ink2) }
            }
            Chart {
                RectangleMark(yStart: .value("Alvo mín.", dados.alvoInferior), yEnd: .value("Alvo máx.", dados.alvoSuperior))
                    .foregroundStyle(RW.Palette.positiveSoft)
                ForEach(dados.serie) { p in
                    LineMark(x: .value("Tempo", p.segundo), y: .value("Pace", p.pace))
                        .foregroundStyle(RW.Palette.ink)
                        .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                }
            }
            .chartYScale(domain: .automatic(includesZero: false, reversed: true))
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks(values: [dados.alvoInferior, dados.alvoSuperior]) { v in
                    AxisValueLabel {
                        if let s = v.as(Double.self) { Text(Self.pace(s)).font(.caption).foregroundStyle(RW.Palette.ink2) }
                    }
                }
            }
            .frame(height: 140)
            .accessibilityElement()
            .accessibilityLabel("Pace por tiro")
            .accessibilityValue("\(dados.noAlvoResumo). Alvo entre \(Self.pace(dados.alvoInferior)) e \(Self.pace(dados.alvoSuperior))")
        }
        .rwCard()
    }

    private static func pace(_ s: Double) -> String {
        String(format: "%d:%02d", Int(s) / 60, Int(s) % 60)
    }

    private var listaBlocos: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Text("Blocos de trabalho").font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(dados.blocos.enumerated()), id: \.element.id) { i, b in
                    ResumoTreinoBlocoLinha(bloco: b)
                    if i < dados.blocos.count - 1 { Divider().overlay(RW.Palette.separator) }
                }
            }
            .padding(.horizontal, RW.Space.s4)
            .background(RW.Palette.surface, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        }
    }

    private var zonas: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Tempo por Zona de FC").font(.headline)
            ForEach(dados.zonas) { z in
                HStack(spacing: RW.Space.s3) {
                    Text("Z\(z.id)").font(.footnote.weight(.semibold)).foregroundStyle(RW.Palette.ink2)
                        .frame(width: 28, alignment: .leading)
                    GeometryReader { g in
                        Capsule().fill(RW.Palette.surface2)
                            .overlay(alignment: .leading) {
                                Capsule().fill(z.cor).frame(width: max(8, g.size.width * z.fracao))
                            }
                    }
                    .frame(height: 10)
                    Text(z.tempo).font(.footnote.monospacedDigit()).foregroundStyle(RW.Palette.ink)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Zona \(z.id)")
                .accessibilityValue(z.tempo)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
    }

    private func recorde(_ texto: String) -> some View {
        HStack(spacing: RW.Space.s3) {
            Image(systemName: "trophy.fill").font(.title2).foregroundStyle(RW.Palette.accent)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Novo recorde pessoal").font(.headline).foregroundStyle(RW.Palette.ink)
                Text(texto).font(.subheadline).foregroundStyle(RW.Palette.ink2)
            }
            Spacer(minLength: 0)
        }
        .padding(RW.Space.s4)
        .background(RW.Palette.accentSoft, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct ResumoTreinoMetricTile: View {
    let metrica: ResumoTreinoMetrica
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s1) {
            Text(metrica.rotulo).metricLabel().lineLimit(2).minimumScaleFactor(0.8)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(metrica.valor).metricMD().foregroundStyle(RW.Palette.ink)
                    .lineLimit(1).minimumScaleFactor(0.6)
                if let u = metrica.unidade {
                    Text(u).font(.footnote).foregroundStyle(RW.Palette.ink2)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard(RW.Radius.sm, padding: RW.Space.s3)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(metrica.rotulo)
        .accessibilityValue("\(metrica.valor) \(metrica.unidade ?? "")")
    }
}

struct ResumoTreinoBlocoLinha: View {
    let bloco: ResumoTreinoBloco
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack { texto; Spacer(minLength: RW.Space.s2); chip }
            VStack(alignment: .leading, spacing: RW.Space.s2) { texto; chip }
        }
        .padding(.vertical, RW.Space.s3)
        .frame(minHeight: RW.Size.tap)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(bloco.nome), \(bloco.tempo)")
        .accessibilityValue("\(bloco.resultado.rotulo), \(bloco.detalhe)")
    }
    private var texto: some View {
        HStack(spacing: RW.Space.s1) {
            Text(bloco.nome).font(.body.weight(.bold)).foregroundStyle(RW.Palette.ink)
            Text("· \(bloco.tempo)").font(.body.monospacedDigit()).foregroundStyle(RW.Palette.ink2)
        }
    }
    private var chip: some View {
        HStack(spacing: RW.Space.s1) {
            Image(systemName: bloco.resultado.icone).font(.footnote.weight(.bold))
            Text(bloco.resultado.rotulo).font(.footnote)
            Text(bloco.detalhe).font(.footnote.weight(.semibold).monospacedDigit())
        }
        .foregroundStyle(bloco.resultado.cor)
        .padding(.horizontal, RW.Space.s2).padding(.vertical, RW.Space.s1)
        .background(RW.Palette.surface2, in: .rect(cornerRadius: RW.Radius.xs, style: .continuous))
    }
}

#Preview("Escuro") { ResumoTreinoView().preferredColorScheme(.dark) }
#Preview("Claro") { ResumoTreinoView().preferredColorScheme(.light) }
#Preview("Teste") { ResumoTreinoView(dados: .mock(.teste)).preferredColorScheme(.dark) }
#Preview("Livre") { ResumoTreinoView(dados: .mock(.livre)).preferredColorScheme(.dark) }
#Preview("Parcial") { ResumoTreinoView(dados: .mock(.parcial)).preferredColorScheme(.dark) }
#Preview("Falha Health · A11y") {
    ResumoTreinoView(dados: .mock(.falhaHealth)).preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility3)
}
