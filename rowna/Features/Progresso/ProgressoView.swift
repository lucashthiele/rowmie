import SwiftUI
import Charts

/// Tela 15 — Progresso.
struct ProgressoView: View {
    @State private var viewModel: ProgressoViewModel
    var onAbrirRecorde: (ProgressoDistanciaRecorde) -> Void = { _ in }
    var onVerTodosTreinos: () -> Void = {}

    init(viewModel: ProgressoViewModel = ProgressoViewModel(),
         onAbrirRecorde: @escaping (ProgressoDistanciaRecorde) -> Void = { _ in },
         onVerTodosTreinos: @escaping () -> Void = {}) {
        _viewModel = State(initialValue: viewModel)
        self.onAbrirRecorde = onAbrirRecorde
        self.onVerTodosTreinos = onVerTodosTreinos
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: RW.Space.s4) {
                    switch viewModel.estado {
                    case .vazio: ProgressoVazio()
                    case .carregado(let d):
                        ProgressoPaceCard(dados: d)
                        ProgressoVolumeCard(dados: d)
                        ProgressoAderenciaCard(dados: d)
                        ProgressoRecordesGrade(recordes: d.recordes, onAbrir: onAbrirRecorde)
                        Button(action: onVerTodosTreinos) {
                            HStack { Text("Ver todos os Treinos"); Spacer(); Image(systemName: "chevron.right").accessibilityHidden(true) }
                                .frame(minHeight: RW.Size.tap)
                        }
                        .rwCard()
                        .foregroundStyle(RW.Palette.accent)
                    }
                }
                .padding(.horizontal, RW.Space.s4)
                .padding(.vertical, RW.Space.s4)
            }
            .background(RW.Palette.bg)
            .navigationTitle("Progresso")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

struct ProgressoVazio: View {
    var body: some View {
        VStack(spacing: RW.Space.s3) {
            Image(systemName: "chart.line.uptrend.xyaxis").font(.largeTitle).foregroundStyle(RW.Palette.ink3).accessibilityHidden(true)
            Text("Ainda sem Treinos").font(.title3.weight(.semibold)).foregroundStyle(RW.Palette.ink)
            Text("Depois do primeiro Treino, aqui aparecem a evolução do Pace de referência, o volume semanal, a aderência ao Plano e seus Recordes pessoais.")
                .font(.subheadline).foregroundStyle(RW.Palette.ink2).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .rwCard(padding: RW.Space.s8)
        .accessibilityElement(children: .combine)
    }
}

struct ProgressoPaceCard: View {
    let dados: ProgressoDados
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            ViewThatFits(in: .horizontal) {
                HStack { rotulo; Spacer(); variacao }
                VStack(alignment: .leading, spacing: 2) { rotulo; variacao }
            }
            Chart(dados.pace) { p in
                LineMark(x: .value("Semanas atrás", -p.semana), y: .value("Pace", p.segundos))
                    .foregroundStyle(RW.Palette.lake).lineStyle(StrokeStyle(lineWidth: 2.5, lineJoin: .round))
                PointMark(x: .value("Semanas atrás", -p.semana), y: .value("Pace", p.segundos))
                    .foregroundStyle(RW.Palette.lake)
                    .annotation(position: .top) {
                        Text(ProgressoViewModel.formatarPace(p.segundos)).font(.caption2)
                            .foregroundStyle(p.semana == 0 ? RW.Palette.ink : RW.Palette.ink2)
                    }
            }
            .chartYScale(domain: .automatic(includesZero: false, reversed: true))
            .chartXAxis(.hidden).chartYAxis(.hidden)
            .frame(height: 120)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Evolução do Pace de referência")
        .accessibilityValue(resumo)
    }
    private var rotulo: some View { Text("Pace de referência").metricLabel().foregroundStyle(RW.Palette.lake) }
    private var variacao: some View {
        Text(textoVariacao).font(.footnote).foregroundStyle(RW.Palette.ink2)
    }
    private var textoVariacao: String {
        guard let v = dados.variacaoPace, let sem = dados.pace.first?.semana else { return "Sem variação" }
        let sinal = v < 0 ? "−" : "+"
        return "\(sinal)\(ProgressoViewModel.formatarKm(abs(v))) s em \(sem) semanas"
    }
    private var resumo: String {
        let p = dados.pace.map { ProgressoViewModel.formatarPace($0.segundos) }.joined(separator: ", ")
        return "\(p). \(textoVariacao)"
    }
}

struct ProgressoVolumeCard: View {
    let dados: ProgressoDados
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            ViewThatFits(in: .horizontal) {
                HStack { titulo; Spacer(); total }
                VStack(alignment: .leading, spacing: 2) { titulo; total }
            }
            Chart(dados.volume) { s in
                BarMark(x: .value("Semana", s.rotulo), y: .value("km", s.km))
                    .foregroundStyle(RW.Palette.accent.opacity(s.emAndamento ? 0.45 : 1))
                    .cornerRadius(4)
            }
            .chartYAxis(.hidden)
            .chartXAxis { AxisMarks { _ in AxisValueLabel().font(.caption2) } }
            .frame(height: 110)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Volume semanal")
        .accessibilityValue(dados.volume.map { "\($0.rotulo) \(ProgressoViewModel.formatarKm($0.km)) quilômetros" }.joined(separator: ", "))
    }
    private var titulo: some View { Text("Volume semanal").font(.headline) }
    private var total: some View {
        Text("\(ProgressoViewModel.formatarKm(dados.totalSemanaPassadaKm)) km na semana passada")
            .font(.footnote).foregroundStyle(RW.Palette.ink2)
    }
}

struct ProgressoAderenciaCard: View {
    let dados: ProgressoDados
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Aderência ao Plano").font(.headline)
            ForEach(dados.aderencia) { s in
                HStack(spacing: RW.Space.s3) {
                    Text(s.rotulo).font(.footnote).foregroundStyle(RW.Palette.ink2).frame(width: 32, alignment: .leading)
                    ProgressView(value: s.fracao).tint(s.fracao >= 1 ? RW.Palette.positive : RW.Palette.accent)
                    Text("\(s.concluidas)/\(s.planejadas)").font(.footnote.monospacedDigit()).foregroundStyle(RW.Palette.ink)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Semana \(s.rotulo)")
                .accessibilityValue("\(s.concluidas) de \(s.planejadas) Sessões concluídas")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
    }
}

struct ProgressoRecordesGrade: View {
    let recordes: [ProgressoRecorde]
    let onAbrir: (ProgressoDistanciaRecorde) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            HStack {
                Text("Recordes pessoais").font(.title3.weight(.semibold))
                Spacer()
                Image(systemName: "trophy").foregroundStyle(RW.Palette.ink2).accessibilityHidden(true)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: RW.Space.s2)], spacing: RW.Space.s2) {
                ForEach(recordes) { r in
                    Button { onAbrir(r.tipo) } label: { ProgressoRecordeCelula(recorde: r) }
                        .buttonStyle(.plain)
                }
            }
        }
    }
}

struct ProgressoRecordeCelula: View {
    let recorde: ProgressoRecorde
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s1) {
            HStack {
                Text(recorde.tipo.rawValue).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                Spacer(minLength: 4)
                if recorde.novo {
                    Text("novo").font(.caption.weight(.semibold))
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .background(RW.Palette.positiveSoft, in: .capsule).foregroundStyle(RW.Palette.positive)
                }
            }
            Text(recorde.valor ?? "—").metricMD().foregroundStyle(recorde.valor == nil ? RW.Palette.ink3 : RW.Palette.ink)
                .minimumScaleFactor(0.7).lineLimit(1)
            Text(recorde.data ?? "Ainda não registrado").font(.footnote).foregroundStyle(RW.Palette.ink3)
        }
        .frame(maxWidth: .infinity, minHeight: RW.Size.tap, alignment: .leading)
        .rwCard()
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Recorde de \(recorde.tipo.rawValue)")
        .accessibilityValue(recorde.valor.map { "\($0), \(recorde.data ?? "")\(recorde.novo ? ", novo" : "")" } ?? "Ainda não registrado")
        .accessibilityHint("Abre o detalhe do recorde")
        .accessibilityAddTraits(.isButton)
    }
}

#Preview("Escuro") { ProgressoView().preferredColorScheme(.dark) }
#Preview("Claro") { ProgressoView().preferredColorScheme(.light) }
#Preview("Vazio") { ProgressoView(viewModel: .init(estado: .vazio)).preferredColorScheme(.dark) }
#Preview("Sem recordes · AX3") {
    ProgressoView(viewModel: .init(estado: .carregado(.semRecordes)))
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
