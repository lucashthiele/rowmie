import SwiftUI
import Charts

struct DetalheTreinoView: View {
    var dados: DetalheTreinoDados = .mock(.padrao)
    var onTentarNovamente: () -> Void = {}

    private let colunas = [GridItem(.adaptive(minimum: 100), spacing: RW.Space.s3)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RW.Space.s5) {
                cabecalho
                if dados.health == .falha { faixaFalha }
                LazyVGrid(columns: colunas, spacing: RW.Space.s3) {
                    ForEach(dados.metricas) { DetalheTreinoMetricTile(metrica: $0) }
                }
                graficoPace
                graficoStroke
                graficoFC
                if !dados.blocos.isEmpty { listaBlocos }
                zonas
            }
            .padding(.horizontal, RW.Space.s4)
            .padding(.bottom, RW.Space.s8)
        }
        .background(RW.Palette.bg)
        .navigationTitle("Detalhe do Treino")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Cabeçalho

    private var cabecalho: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Text(dados.sessao).font(.title.bold()).foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: RW.Space.s2) { badge; Text(dados.data).font(.footnote).foregroundStyle(RW.Palette.ink2) }
                VStack(alignment: .leading, spacing: RW.Space.s2) { badge; Text(dados.data).font(.footnote).foregroundStyle(RW.Palette.ink2) }
            }
            if dados.health == .salvo {
                Label("Salvo no Apple Health", systemImage: "heart.text.square")
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
            }
        }
    }

    private var badge: some View {
        Label(dados.statusRotulo, systemImage: "checkmark")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(RW.Palette.positive)
            .padding(.horizontal, RW.Space.s2 + 2).padding(.vertical, RW.Space.s1)
            .background(RW.Palette.positiveSoft, in: .capsule)
    }

    private var faixaFalha: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Label("Não foi possível salvar no Apple Health", systemImage: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.semibold)).foregroundStyle(RW.Palette.caution)
            Text("O Treino já está salvo no aparelho.").font(.footnote).foregroundStyle(RW.Palette.ink2)
            Button("Tentar de novo", action: onTentarNovamente)
                .font(.subheadline.weight(.semibold)).tint(RW.Palette.accent)
                .frame(minHeight: RW.Size.tap)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(RW.Space.s4)
        .background(RW.Palette.cautionSoft, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    // MARK: Gráficos

    private var graficoPace: some View {
        DetalheTreinoGrafico(
            titulo: "Pace", resumo: dados.mostraAlvos ? dados.noAlvoResumo : nil,
            pontos: dados.pace, faixas: dados.faixas, cor: RW.Palette.ink, invertido: true,
            alvo: dados.mostraAlvos ? dados.alvoPaceInferior...dados.alvoPaceSuperior : nil,
            formato: { DetalheTreinoDados.formataPace($0) },
            descricaoA11y: "Pace de \(DetalheTreinoDados.formataPace(dados.pace.map(\.valor).min() ?? 0)) a \(DetalheTreinoDados.formataPace(dados.pace.map(\.valor).max() ?? 0)) por 500 metros"
                + (dados.mostraAlvos ? ". Alvo entre \(DetalheTreinoDados.formataPace(dados.alvoPaceInferior)) e \(DetalheTreinoDados.formataPace(dados.alvoPaceSuperior)). \(dados.noAlvoResumo)" : ""))
    }

    private var graficoStroke: some View {
        DetalheTreinoGrafico(
            titulo: "Stroke rate", resumo: nil,
            pontos: dados.strokeRate, faixas: dados.faixas, cor: RW.Palette.lake, invertido: false,
            alvo: nil, formato: { String(format: "%.0f", $0) },
            descricaoA11y: "Stroke rate de \(Int(dados.strokeRate.map(\.valor).min() ?? 0)) a \(Int(dados.strokeRate.map(\.valor).max() ?? 0)) golpes por minuto")
    }

    @ViewBuilder private var graficoFC: some View {
        if let fc = dados.fc {
            DetalheTreinoGrafico(
                titulo: "Frequência cardíaca", resumo: nil,
                pontos: fc, faixas: dados.faixas, cor: RW.Palette.zone4, invertido: false,
                alvo: nil, formato: { String(format: "%.0f", $0) },
                descricaoA11y: "FC de \(Int(fc.map(\.valor).min() ?? 0)) a \(Int(fc.map(\.valor).max() ?? 0)) batimentos por minuto")
        } else {
            VStack(alignment: .leading, spacing: RW.Space.s2) {
                Text("Frequência cardíaca").font(.headline)
                Text("Sem dados de FC neste Treino. O Apple Watch não estava conectado.")
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .rwCard()
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: Blocos

    private var listaBlocos: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Text("Blocos de trabalho").font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(dados.blocos.enumerated()), id: \.element.id) { i, b in
                    DetalheTreinoBlocoLinha(bloco: b)
                    if i < dados.blocos.count - 1 { Divider().overlay(RW.Palette.separator) }
                }
            }
            .padding(.horizontal, RW.Space.s4)
            .background(RW.Palette.surface, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        }
    }

    // MARK: Zonas

    @ViewBuilder private var zonas: some View {
        if !dados.zonas.isEmpty {
            VStack(alignment: .leading, spacing: RW.Space.s3) {
                Text("Tempo por Zona de FC").font(.headline).accessibilityAddTraits(.isHeader)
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
                    .accessibilityLabel("Zona \(z.id), \(z.faixa) batimentos")
                    .accessibilityValue(z.tempo)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .rwCard()
        }
    }
}

extension DetalheTreinoDados {
    static func formataPace(_ s: Double) -> String {
        String(format: "%d:%02d", Int(s) / 60, Int(s) % 60)
    }
}

// MARK: - Sub-views

struct DetalheTreinoGrafico: View {
    let titulo: String
    let resumo: String?
    let pontos: [DetalheTreinoPonto]
    let faixas: [DetalheTreinoFaixa]
    let cor: Color
    let invertido: Bool
    let alvo: ClosedRange<Double>?
    let formato: (Double) -> String
    let descricaoA11y: String

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            ViewThatFits(in: .horizontal) {
                HStack { Text(titulo).font(.headline); Spacer(); resumoTexto }
                VStack(alignment: .leading) { Text(titulo).font(.headline); resumoTexto }
            }
            Chart {
                ForEach(faixas) { f in
                    RectangleMark(xStart: .value("Início", f.inicio), xEnd: .value("Fim", f.fim))
                        .foregroundStyle(f.tipo.cor.opacity(0.14))
                }
                if let alvo {
                    RectangleMark(yStart: .value("Alvo mín.", alvo.lowerBound), yEnd: .value("Alvo máx.", alvo.upperBound))
                        .foregroundStyle(RW.Palette.positive.opacity(0.28))
                }
                ForEach(pontos) { p in
                    LineMark(x: .value("Tempo", p.segundo), y: .value(titulo, p.valor))
                        .foregroundStyle(cor)
                        .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                }
            }
            .chartYScale(domain: .automatic(includesZero: false, reversed: invertido))
            .chartXAxis {
                AxisMarks(values: .stride(by: 600)) { v in
                    AxisValueLabel {
                        if let s = v.as(Double.self) { Text("\(Int(s) / 60) min").font(.caption).foregroundStyle(RW.Palette.ink2) }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { v in
                    AxisGridLine().foregroundStyle(RW.Palette.separator)
                    AxisValueLabel {
                        if let s = v.as(Double.self) { Text(formato(s)).font(.caption).foregroundStyle(RW.Palette.ink2) }
                    }
                }
            }
            .frame(height: 150)
            .accessibilityElement()
            .accessibilityLabel(titulo)
            .accessibilityValue(descricaoA11y)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
    }

    @ViewBuilder private var resumoTexto: some View {
        if let resumo { Text(resumo).font(.footnote).foregroundStyle(RW.Palette.ink2) }
    }
}

struct DetalheTreinoMetricTile: View {
    let metrica: DetalheTreinoMetrica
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

struct DetalheTreinoBlocoLinha: View {
    let bloco: DetalheTreinoBloco
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack { texto; Spacer(minLength: RW.Space.s2); chips }
            VStack(alignment: .leading, spacing: RW.Space.s2) { texto; chips }
        }
        .padding(.vertical, RW.Space.s3)
        .frame(minHeight: RW.Size.tap)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(bloco.nome), \(bloco.tempo), alvo \(bloco.alvo)")
        .accessibilityValue(bloco.resultado.map { "\($0.rotulo), \(bloco.detalhe)" } ?? bloco.detalhe)
    }
    private var texto: some View {
        HStack(spacing: RW.Space.s1) {
            Text(bloco.nome).font(.body.weight(.bold)).foregroundStyle(RW.Palette.ink)
            Text("· \(bloco.tempo)").font(.body.monospacedDigit()).foregroundStyle(RW.Palette.ink2)
        }
    }
    private var chips: some View {
        HStack(spacing: RW.Space.s2) {
            HStack(spacing: RW.Space.s1) {
                Text("Alvo").font(.footnote).foregroundStyle(RW.Palette.ink2)
                Text(bloco.alvo).font(.footnote.weight(.semibold).monospacedDigit()).foregroundStyle(RW.Palette.ink)
            }
            .chipFundo()
            if let r = bloco.resultado {
                HStack(spacing: RW.Space.s1) {
                    Image(systemName: r.icone).font(.footnote.weight(.bold))
                    Text(r.rotulo).font(.footnote)
                    Text(bloco.detalhe).font(.footnote.weight(.semibold).monospacedDigit())
                }
                .foregroundStyle(r.cor)
                .chipFundo()
            }
        }
    }
}

private extension View {
    func chipFundo() -> some View {
        padding(.horizontal, RW.Space.s2).padding(.vertical, RW.Space.s1)
            .background(RW.Palette.surface2, in: .rect(cornerRadius: RW.Radius.xs, style: .continuous))
    }
}

#Preview("Escuro") { NavigationStack { DetalheTreinoView() }.preferredColorScheme(.dark) }
#Preview("Claro") { NavigationStack { DetalheTreinoView() }.preferredColorScheme(.light) }
#Preview("Livre") { NavigationStack { DetalheTreinoView(dados: .mock(.livre)) }.preferredColorScheme(.dark) }
#Preview("Sem FC") { NavigationStack { DetalheTreinoView(dados: .mock(.semFC)) }.preferredColorScheme(.dark) }
#Preview("Falha Health · A11y") {
    NavigationStack { DetalheTreinoView(dados: .mock(.falhaHealth)) }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
