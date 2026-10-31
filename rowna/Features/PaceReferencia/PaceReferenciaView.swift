import SwiftUI
import Charts

/// Tela 13 — Pace de referência (sheet, identidade `lake`).
struct PaceReferenciaView: View {
    @State private var viewModel: PaceReferenciaViewModel
    @FocusState private var campoFocado: Bool

    init(viewModel: PaceReferenciaViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: RW.Space.s6) {
                    conteudo
                }
                .padding(.horizontal, RW.Space.s4)
                .padding(.vertical, RW.Space.s4)
            }
            .background(RW.Palette.bg)
            .navigationTitle("Pace de referência")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fechar") { viewModel.onFechar() }
                }
            }
        }
        .animation(.smooth, value: viewModel.fase)
    }

    @ViewBuilder private var conteudo: some View {
        switch viewModel.fase {
        case .carregando:
            ProgressView("Carregando…").frame(maxWidth: .infinity).padding(.top, RW.Space.s10)
        case .vazio:
            vazio
        case .exibindo, .testeAgendado:
            if let atual = viewModel.atual {
                PaceReferenciaResumoCard(atual: atual, variacao: viewModel.variacaoPeriodo)
                if viewModel.historico.count > 1 { PaceReferenciaGrafico(pontos: viewModel.historico) }
            }
            if viewModel.fase == .testeAgendado { aviso("Sessão de teste agendada", "Ela aparece no seu Plano. O Pace de referência só muda quando você confirmar o resultado no Resumo.", "checkmark.circle.fill", RW.Palette.positive, RW.Palette.positiveSoft) }
            acoes
            regra
        case .informando:
            if let atual = viewModel.atual { PaceReferenciaResumoCard(atual: atual, variacao: nil) }
            campoManual
        case .confirmando, .salvando, .erro:
            confirmacao
        }
    }

    // MARK: Estado vazio

    private var vazio: some View {
        VStack(alignment: .leading, spacing: RW.Space.s4) {
            VStack(spacing: RW.Space.s3) {
                Image(systemName: "stopwatch").font(.largeTitle).foregroundStyle(RW.Palette.lake)
                    .accessibilityHidden(true)
                Text("Sem Pace de referência").font(.title3.weight(.semibold)).foregroundStyle(RW.Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Faça uma Sessão de teste de 2000 m ou informe um tempo que você já tem. Os Alvos do Plano partem dele.")
                    .font(.subheadline).foregroundStyle(RW.Palette.ink2).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity).rwCard(RW.Radius.md, padding: RW.Space.s6)
            acoes
            regra
        }
    }

    // MARK: Ações

    @ViewBuilder private var acoes: some View {
        VStack(spacing: RW.Space.s3) {
            Button { viewModel.agendarTeste() } label: {
                Label("Fazer Sessão de teste", systemImage: "stopwatch").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).tint(RW.Palette.lake)
            .controlSize(.extraLarge).buttonBorderShape(.capsule)
            .disabled(viewModel.fase == .testeAgendado)
            Button { viewModel.abrirManual() } label: {
                Label("Informar tempo de 2000 m", systemImage: "pencil").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered).tint(RW.Palette.lake)
            .controlSize(.extraLarge).buttonBorderShape(.capsule)
        }
    }

    private var regra: some View {
        Text("O Pace de referência nunca muda sozinho a partir de outros Treinos: só por Sessão de teste confirmada no Resumo ou por tempo informado aqui.")
            .font(.footnote).foregroundStyle(RW.Palette.ink3)
    }

    // MARK: Entrada manual

    private var campoManual: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Tempo dos 2000 m").metricLabel()
            TextField("m:ss, por exemplo 8:29", text: $viewModel.textoManual)
                .keyboardType(.numbersAndPunctuation)
                .font(.title2.weight(.semibold).monospacedDigit())
                .focused($campoFocado)
                .padding(RW.Space.s3)
                .frame(minHeight: RW.Size.control)
                .background(RW.Palette.surface2, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
                .submitLabel(.done)
                .onSubmit { viewModel.validarManual() }
                .accessibilityLabel("Tempo dos 2000 metros")
                .accessibilityHint("Formato minutos, dois pontos, segundos")
            if let erro = viewModel.erroCampo {
                Label(erro, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote).foregroundStyle(RW.Palette.danger)
            }
            Button { viewModel.validarManual() } label: {
                Text("Continuar").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).tint(RW.Palette.lake)
            .controlSize(.extraLarge).buttonBorderShape(.capsule)
            .disabled(viewModel.textoManual.trimmingCharacters(in: .whitespaces).isEmpty)
            Button("Cancelar") { viewModel.cancelar() }
                .frame(maxWidth: .infinity).frame(minHeight: RW.Size.tap)
                .foregroundStyle(RW.Palette.ink2)
        }
        .onAppear { campoFocado = true }
    }

    // MARK: Confirmação

    private var confirmacao: some View {
        VStack(alignment: .leading, spacing: RW.Space.s4) {
            aviso("Todas as Sessões futuras serão recalibradas",
                  "Os Alvos de pace do Plano passam a partir do novo Pace de referência.",
                  "arrow.triangle.2.circlepath", RW.Palette.lake, RW.Palette.lakeSoft)
            if let atual = viewModel.atual, let novo = viewModel.paceNovo {
                PaceReferenciaAntesDepois(nomeSessao: viewModel.exemplo.nome,
                                          antes: viewModel.exemplo.alvo(para: atual.pace),
                                          depois: viewModel.exemplo.alvo(para: novo),
                                          paceAntes: atual.pace, paceDepois: novo)
            }
            if viewModel.fase == .erro {
                aviso("Não foi possível salvar", "Seu Pace de referência continua o mesmo. Tente de novo.",
                      "exclamationmark.triangle.fill", RW.Palette.danger, RW.Palette.dangerSoft)
            }
            Button { Task { await viewModel.confirmar() } } label: {
                Group {
                    if viewModel.fase == .salvando { ProgressView().accessibilityLabel("Salvando") }
                    else { Text(viewModel.fase == .erro ? "Tentar de novo" : "Confirmar").frame(maxWidth: .infinity) }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).tint(RW.Palette.lake)
            .controlSize(.extraLarge).buttonBorderShape(.capsule)
            .disabled(viewModel.fase == .salvando)
            Button("Voltar") { viewModel.voltarDoAviso() }
                .frame(maxWidth: .infinity).frame(minHeight: RW.Size.tap)
                .foregroundStyle(RW.Palette.ink2)
                .disabled(viewModel.fase == .salvando)
        }
    }

    private func aviso(_ titulo: String, _ texto: String, _ icone: String, _ fg: Color, _ bg: Color) -> some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: icone).font(.body.weight(.semibold)).foregroundStyle(fg)
                .frame(width: 36, height: 36).background(bg, in: Circle()).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: RW.Space.s1) {
                Text(titulo).font(.callout.weight(.semibold)).foregroundStyle(RW.Palette.ink)
                Text(texto).font(.subheadline).foregroundStyle(RW.Palette.ink2)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Componentes

struct PaceReferenciaResumoCard: View {
    let atual: PaceReferenciaAtual
    let variacao: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Pace de referência").metricLabel()
            HStack(alignment: .firstTextBaseline, spacing: RW.Space.s2) {
                Text(PaceReferenciaFormato.pace(atual.pace)).metricXL().foregroundStyle(RW.Palette.lake)
                Text("/500 m").font(.footnote).foregroundStyle(RW.Palette.ink2)
            }
            .lineLimit(1).minimumScaleFactor(0.6)
            Divider().overlay(RW.Palette.separator)
            linha("2000 m", PaceReferenciaFormato.tempo(atual.tempo2000))
            linha("Data", atual.data.formatted(PaceReferenciaFormato.dataCurta))
            linha("Origem", atual.origem.rotulo)
            if let v = variacao {
                linha("Evolução", "\(PaceReferenciaFormato.variacao(v)) no período")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard(RW.Radius.lg, padding: RW.Space.s5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Pace de referência \(PaceReferenciaFormato.pace(atual.pace)) por 500 metros. 2000 metros em \(PaceReferenciaFormato.tempo(atual.tempo2000)). \(atual.origem.rotulo), \(atual.data.formatted(PaceReferenciaFormato.dataCurta)).")
    }

    private func linha(_ rotulo: String, _ valor: String) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack { Text(rotulo).foregroundStyle(RW.Palette.ink2); Spacer(); Text(valor).foregroundStyle(RW.Palette.ink).monospacedDigit() }
            VStack(alignment: .leading) { Text(rotulo).foregroundStyle(RW.Palette.ink2); Text(valor).foregroundStyle(RW.Palette.ink) }
        }
        .font(.subheadline)
    }
}

struct PaceReferenciaGrafico: View {
    let pontos: [PaceReferenciaPonto]

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Evolução").metricLabel()
            Chart(pontos) { p in
                LineMark(x: .value("Data", p.data), y: .value("Pace", p.paceSegundos))
                    .foregroundStyle(RW.Palette.lake).interpolationMethod(.monotone)
                PointMark(x: .value("Data", p.data), y: .value("Pace", p.paceSegundos))
                    .foregroundStyle(RW.Palette.lake)
            }
            .chartYScale(domain: .automatic(includesZero: false, reversed: true))
            .chartYAxis {
                AxisMarks { v in
                    AxisGridLine().foregroundStyle(RW.Palette.separator)
                    AxisValueLabel { if let s = v.as(Double.self) { Text(PaceReferenciaFormato.pace(s).dropLast(2)) } }
                }
            }
            .frame(height: 140)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Evolução do Pace de referência")
        .accessibilityValue(pontos.map { "\($0.data.formatted(PaceReferenciaFormato.dataCurta)), \(PaceReferenciaFormato.pace($0.paceSegundos))" }.joined(separator: "; "))
    }
}

struct PaceReferenciaAntesDepois: View {
    let nomeSessao: String
    let antes: Double
    let depois: Double
    let paceAntes: Double
    let paceDepois: Double

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Exemplo · \(nomeSessao)").metricLabel()
            ViewThatFits(in: .horizontal) {
                HStack(spacing: RW.Space.s3) { colunas }
                VStack(spacing: RW.Space.s3) { colunas }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Exemplo, \(nomeSessao). Alvo antes \(PaceReferenciaFormato.pace(antes)), depois \(PaceReferenciaFormato.pace(depois)) por 500 metros.")
    }

    @ViewBuilder private var colunas: some View {
        coluna("Antes", antes, RW.Palette.ink2)
        Image(systemName: "arrow.right").foregroundStyle(RW.Palette.ink3).accessibilityHidden(true)
        coluna("Depois", depois, RW.Palette.lake)
    }

    private func coluna(_ rotulo: String, _ valor: Double, _ cor: Color) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s1) {
            Text(rotulo).font(.footnote).foregroundStyle(RW.Palette.ink2)
            Text(PaceReferenciaFormato.pace(valor)).metricLG().foregroundStyle(cor).lineLimit(1).minimumScaleFactor(0.6)
            Text("/500 m").font(.footnote).foregroundStyle(RW.Palette.ink3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(RW.Space.s3)
        .background(RW.Palette.surface2, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
    }
}

// MARK: - Previews

#Preview("Escuro") {
    PaceReferenciaView(viewModel: .init(atual: .mock, historico: .mock)).preferredColorScheme(.dark)
}
#Preview("Claro") {
    PaceReferenciaView(viewModel: .init(atual: .mock, historico: .mock)).preferredColorScheme(.light)
}
#Preview("Vazio") {
    PaceReferenciaView(viewModel: .init(atual: nil, historico: [])).preferredColorScheme(.dark)
}
#Preview("Manual") {
    PaceReferenciaView(viewModel: .init(atual: .mock, historico: .mock, fase: .informando)).preferredColorScheme(.dark)
}
#Preview("Confirmar") {
    PaceReferenciaView(viewModel: .init(atual: .mock, historico: .mock, fase: .confirmando)).preferredColorScheme(.dark)
}
#Preview("Erro") {
    PaceReferenciaView(viewModel: .init(atual: .mock, historico: .mock, fase: .erro)).preferredColorScheme(.light)
}
#Preview("XXXL") {
    PaceReferenciaView(viewModel: .init(atual: .mock, historico: .mock)).preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility3)
}
