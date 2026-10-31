import SwiftUI
import Charts

/// Screen 13 — Reference Pace (sheet, `lake` identity).
struct ReferencePaceView: View {
    @State private var viewModel: ReferencePaceViewModel
    @FocusState private var isFieldFocused: Bool

    init(viewModel: ReferencePaceViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: RW.Space.s6) {
                    content
                }
                .padding(.horizontal, RW.Space.s4)
                .padding(.vertical, RW.Space.s4)
            }
            .background(RW.Palette.bg)
            .navigationTitle("Pace de referência")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fechar") { viewModel.onClose() }
                }
            }
        }
        .animation(.smooth, value: viewModel.phase)
    }

    @ViewBuilder private var content: some View {
        switch viewModel.phase {
        case .loading:
            ProgressView("Carregando…").frame(maxWidth: .infinity).padding(.top, RW.Space.s10)
        case .empty:
            emptyState
        case .showing, .testScheduled:
            if let current = viewModel.current {
                ReferencePaceSummaryCard(current: current, change: viewModel.periodChange)
                if viewModel.history.count > 1 { ReferencePaceChart(points: viewModel.history) }
            }
            if viewModel.phase == .testScheduled { notice("Sessão de teste agendada", "Ela aparece no seu Plano. O Pace de referência só muda quando você confirmar o resultado no Resumo.", "checkmark.circle.fill", RW.Palette.positive, RW.Palette.positiveSoft) }
            actions
            rule
        case .entering:
            if let current = viewModel.current { ReferencePaceSummaryCard(current: current, change: nil) }
            manualField
        case .confirming, .saving, .error:
            confirmation
        }
    }

    // MARK: Empty state

    private var emptyState: some View {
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
            actions
            rule
        }
    }

    // MARK: Actions

    @ViewBuilder private var actions: some View {
        VStack(spacing: RW.Space.s3) {
            Button { viewModel.scheduleTest() } label: {
                Label("Fazer Sessão de teste", systemImage: "stopwatch").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).tint(RW.Palette.lake)
            .controlSize(.extraLarge).buttonBorderShape(.capsule)
            .disabled(viewModel.phase == .testScheduled)
            Button { viewModel.openManual() } label: {
                Label("Informar tempo de 2000 m", systemImage: "pencil").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered).tint(RW.Palette.lake)
            .controlSize(.extraLarge).buttonBorderShape(.capsule)
        }
    }

    private var rule: some View {
        Text("O Pace de referência nunca muda sozinho a partir de outros Treinos: só por Sessão de teste confirmada no Resumo ou por tempo informado aqui.")
            .font(.footnote).foregroundStyle(RW.Palette.ink3)
    }

    // MARK: Manual entry

    private var manualField: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Tempo dos 2000 m").metricLabel()
            TextField("m:ss, por exemplo 8:29", text: $viewModel.manualText)
                .keyboardType(.numbersAndPunctuation)
                .font(.title2.weight(.semibold).monospacedDigit())
                .focused($isFieldFocused)
                .padding(RW.Space.s3)
                .frame(minHeight: RW.Size.control)
                .background(RW.Palette.surface2, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
                .submitLabel(.done)
                .onSubmit { viewModel.validateManual() }
                .accessibilityLabel("Tempo dos 2000 metros")
                .accessibilityHint("Formato minutos, dois pontos, segundos")
            if let error = viewModel.fieldError {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote).foregroundStyle(RW.Palette.danger)
            }
            Button { viewModel.validateManual() } label: {
                Text("Continuar").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).tint(RW.Palette.lake)
            .controlSize(.extraLarge).buttonBorderShape(.capsule)
            .disabled(viewModel.manualText.trimmingCharacters(in: .whitespaces).isEmpty)
            Button("Cancelar") { viewModel.cancel() }
                .frame(maxWidth: .infinity).frame(minHeight: RW.Size.tap)
                .foregroundStyle(RW.Palette.ink2)
        }
        .onAppear { isFieldFocused = true }
    }

    // MARK: Confirmation

    private var confirmation: some View {
        VStack(alignment: .leading, spacing: RW.Space.s4) {
            notice("Todas as Sessões futuras serão recalibradas",
                   "Os Alvos de pace do Plano passam a partir do novo Pace de referência.",
                   "arrow.triangle.2.circlepath", RW.Palette.lake, RW.Palette.lakeSoft)
            if let current = viewModel.current, let newPace = viewModel.newPace {
                ReferencePaceBeforeAfter(sessionName: viewModel.example.name,
                                         before: viewModel.example.target(for: current.pace),
                                         after: viewModel.example.target(for: newPace),
                                         paceBefore: current.pace, paceAfter: newPace)
            }
            if viewModel.phase == .error {
                notice("Não foi possível salvar", "Seu Pace de referência continua o mesmo. Tente de novo.",
                       "exclamationmark.triangle.fill", RW.Palette.danger, RW.Palette.dangerSoft)
            }
            Button { Task { await viewModel.confirm() } } label: {
                Group {
                    if viewModel.phase == .saving { ProgressView().accessibilityLabel("Salvando") }
                    else { Text(viewModel.phase == .error ? "Tentar de novo" : "Confirmar").frame(maxWidth: .infinity) }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).tint(RW.Palette.lake)
            .controlSize(.extraLarge).buttonBorderShape(.capsule)
            .disabled(viewModel.phase == .saving)
            Button("Voltar") { viewModel.backFromNotice() }
                .frame(maxWidth: .infinity).frame(minHeight: RW.Size.tap)
                .foregroundStyle(RW.Palette.ink2)
                .disabled(viewModel.phase == .saving)
        }
    }

    private func notice(_ title: String, _ text: String, _ icon: String, _ fg: Color, _ bg: Color) -> some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: icon).font(.body.weight(.semibold)).foregroundStyle(fg)
                .frame(width: 36, height: 36).background(bg, in: Circle()).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: RW.Space.s1) {
                Text(title).font(.callout.weight(.semibold)).foregroundStyle(RW.Palette.ink)
                Text(text).font(.subheadline).foregroundStyle(RW.Palette.ink2)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Components

struct ReferencePaceSummaryCard: View {
    let current: ReferencePaceCurrent
    let change: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Pace de referência").metricLabel()
            HStack(alignment: .firstTextBaseline, spacing: RW.Space.s2) {
                Text(ReferencePaceFormat.pace(current.pace)).metricXL().foregroundStyle(RW.Palette.lake)
                Text("/500 m").font(.footnote).foregroundStyle(RW.Palette.ink2)
            }
            .lineLimit(1).minimumScaleFactor(0.6)
            Divider().overlay(RW.Palette.separator)
            row("2000 m", ReferencePaceFormat.time(current.time2000))
            row("Data", current.date.formatted(ReferencePaceFormat.shortDate))
            row("Origem", current.source.label)
            if let v = change {
                row("Evolução", "\(ReferencePaceFormat.change(v)) no período")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard(RW.Radius.lg, padding: RW.Space.s5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Pace de referência \(ReferencePaceFormat.pace(current.pace)) por 500 metros. 2000 metros em \(ReferencePaceFormat.time(current.time2000)). \(current.source.label), \(current.date.formatted(ReferencePaceFormat.shortDate)).")
    }

    private func row(_ label: String, _ value: String) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack { Text(label).foregroundStyle(RW.Palette.ink2); Spacer(); Text(value).foregroundStyle(RW.Palette.ink).monospacedDigit() }
            VStack(alignment: .leading) { Text(label).foregroundStyle(RW.Palette.ink2); Text(value).foregroundStyle(RW.Palette.ink) }
        }
        .font(.subheadline)
    }
}

struct ReferencePaceChart: View {
    let points: [ReferencePacePoint]

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Evolução").metricLabel()
            Chart(points) { p in
                LineMark(x: .value("Data", p.date), y: .value("Pace", p.paceSeconds))
                    .foregroundStyle(RW.Palette.lake).interpolationMethod(.monotone)
                PointMark(x: .value("Data", p.date), y: .value("Pace", p.paceSeconds))
                    .foregroundStyle(RW.Palette.lake)
            }
            .chartYScale(domain: .automatic(includesZero: false, reversed: true))
            .chartYAxis {
                AxisMarks { v in
                    AxisGridLine().foregroundStyle(RW.Palette.separator)
                    AxisValueLabel { if let s = v.as(Double.self) { Text(ReferencePaceFormat.pace(s).dropLast(2)) } }
                }
            }
            .frame(height: 140)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Evolução do Pace de referência")
        .accessibilityValue(points.map { "\($0.date.formatted(ReferencePaceFormat.shortDate)), \(ReferencePaceFormat.pace($0.paceSeconds))" }.joined(separator: "; "))
    }
}

struct ReferencePaceBeforeAfter: View {
    let sessionName: String
    let before: Double
    let after: Double
    let paceBefore: Double
    let paceAfter: Double

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Exemplo · \(sessionName)").metricLabel()
            ViewThatFits(in: .horizontal) {
                HStack(spacing: RW.Space.s3) { columns }
                VStack(spacing: RW.Space.s3) { columns }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Exemplo, \(sessionName). Alvo antes \(ReferencePaceFormat.pace(before)), depois \(ReferencePaceFormat.pace(after)) por 500 metros.")
    }

    @ViewBuilder private var columns: some View {
        column("Antes", before, RW.Palette.ink2)
        Image(systemName: "arrow.right").foregroundStyle(RW.Palette.ink3).accessibilityHidden(true)
        column("Depois", after, RW.Palette.lake)
    }

    private func column(_ label: String, _ value: Double, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s1) {
            Text(label).font(.footnote).foregroundStyle(RW.Palette.ink2)
            Text(ReferencePaceFormat.pace(value)).metricLG().foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.6)
            Text("/500 m").font(.footnote).foregroundStyle(RW.Palette.ink3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(RW.Space.s3)
        .background(RW.Palette.surface2, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
    }
}

// MARK: - Previews

#Preview("Dark") {
    ReferencePaceView(viewModel: .init(current: .mock, history: .mock)).preferredColorScheme(.dark)
}
#Preview("Light") {
    ReferencePaceView(viewModel: .init(current: .mock, history: .mock)).preferredColorScheme(.light)
}
#Preview("Empty") {
    ReferencePaceView(viewModel: .init(current: nil, history: [])).preferredColorScheme(.dark)
}
#Preview("Manual") {
    ReferencePaceView(viewModel: .init(current: .mock, history: .mock, phase: .entering)).preferredColorScheme(.dark)
}
#Preview("Confirm") {
    ReferencePaceView(viewModel: .init(current: .mock, history: .mock, phase: .confirming)).preferredColorScheme(.dark)
}
#Preview("Error") {
    ReferencePaceView(viewModel: .init(current: .mock, history: .mock, phase: .error)).preferredColorScheme(.light)
}
#Preview("XXXL") {
    ReferencePaceView(viewModel: .init(current: .mock, history: .mock)).preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility3)
}
