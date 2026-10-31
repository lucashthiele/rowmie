import SwiftUI

// MARK: Modelos locais

struct DetalheRecordeMarca: Identifiable, Hashable {
    let id = UUID()
    let valor: String        // "1:48,2" ou "7.912 m"
    let data: Date
    let treinoOrigem: String
}

enum DetalheRecordeEstado {
    case comHistorico(atual: DetalheRecordeMarca, anteriores: [DetalheRecordeMarca])
    case semAnteriores(atual: DetalheRecordeMarca)
    case naoRegistrado
}

// MARK: View

struct DetalheRecordeView: View {
    let titulo: String       // "2000 m"
    var estado: DetalheRecordeEstado
    var onAbrirTreino: (DetalheRecordeMarca) -> Void = { _ in }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RW.Space.s6) {
                switch estado {
                case .comHistorico(let atual, let anteriores):
                    hero(atual)
                    linhaDoTempo(atual: atual, anteriores: anteriores)
                case .semAnteriores(let atual):
                    hero(atual)
                    DetalheRecordeAviso(icon: "clock.arrow.circlepath",
                                        texto: "Ainda não há marcas anteriores. Quando você bater este Recorde pessoal, a marca atual entra na linha do tempo.")
                case .naoRegistrado:
                    vazio
                }
            }
            .padding(.horizontal, RW.Space.s4)
            .padding(.vertical, RW.Space.s4)
        }
        .background(RW.Palette.bg)
        .navigationTitle(titulo)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func hero(_ m: DetalheRecordeMarca) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Melhor marca").metricLabel()
            Text(m.valor)
                .metricXL()
                .foregroundStyle(RW.Palette.ink)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(m.data.formatted(.dateTime.day().month(.wide).year()))
                .font(.subheadline)
                .foregroundStyle(RW.Palette.ink2)
            Button { onAbrirTreino(m) } label: {
                HStack {
                    VStack(alignment: .leading, spacing: RW.Space.s1) {
                        Text("Treino de origem").font(.footnote).foregroundStyle(RW.Palette.ink2)
                        Text(m.treinoOrigem).font(.headline).foregroundStyle(RW.Palette.ink)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(RW.Palette.ink3)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: RW.Size.tap)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Abre o Treino em que o Recorde pessoal foi batido")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .contain)
    }

    private func linhaDoTempo(atual: DetalheRecordeMarca, anteriores: [DetalheRecordeMarca]) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Linha do tempo").font(.title3.weight(.semibold)).foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                let todas = [atual] + anteriores
                ForEach(Array(todas.enumerated()), id: \.element.id) { i, m in
                    DetalheRecordeLinha(marca: m, atual: i == 0, ultima: i == todas.count - 1) {
                        onAbrirTreino(m)
                    }
                }
            }
            .rwCard()
        }
    }

    private var vazio: some View {
        VStack(spacing: RW.Space.s3) {
            Text("—").metricXL().foregroundStyle(RW.Palette.ink3)
                .accessibilityLabel("Sem marca registrada")
            Image(systemName: "medal").font(.largeTitle).foregroundStyle(RW.Palette.ink3)
                .accessibilityHidden(true)
            Text("Recorde ainda não registrado")
                .font(.headline).foregroundStyle(RW.Palette.ink)
            Text("Complete um Treino de \(titulo) e sua melhor marca aparece aqui.")
                .font(.subheadline).foregroundStyle(RW.Palette.ink2)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, RW.Space.s8)
        .accessibilityElement(children: .combine)
    }
}

// MARK: Sub-views

private struct DetalheRecordeLinha: View {
    let marca: DetalheRecordeMarca
    let atual: Bool
    let ultima: Bool
    let acao: () -> Void

    var body: some View {
        Button(action: acao) {
            HStack(alignment: .top, spacing: RW.Space.s3) {
                VStack(spacing: 0) {
                    Circle()
                        .fill(atual ? RW.Palette.accent : RW.Palette.ink3)
                        .frame(width: 12, height: 12)
                        .padding(.top, RW.Space.s1)
                    if !ultima {
                        Rectangle().fill(RW.Palette.separator).frame(width: 2).frame(maxHeight: .infinity)
                    }
                }
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: RW.Space.s1) {
                    HStack {
                        Text(marca.valor).metricMD()
                            .foregroundStyle(atual ? RW.Palette.accent : RW.Palette.ink)
                        if atual {
                            Text("Atual").font(.caption.weight(.semibold))
                                .foregroundStyle(RW.Palette.onAccent)
                                .padding(.horizontal, RW.Space.s2).padding(.vertical, 2)
                                .background(RW.Palette.accent, in: .capsule)
                        }
                    }
                    Text(marca.data.formatted(.dateTime.day().month(.abbreviated).year()))
                        .font(.footnote).foregroundStyle(RW.Palette.ink2)
                    Text(marca.treinoOrigem).font(.footnote).foregroundStyle(RW.Palette.ink2)
                }
                Spacer(minLength: 0)
            }
            .padding(.bottom, ultima ? 0 : RW.Space.s4)
            .frame(minHeight: RW.Size.tap)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(atual ? "Marca atual" : "Marca anterior"): \(marca.valor), \(marca.data.formatted(date: .long, time: .omitted)), \(marca.treinoOrigem)")
        .accessibilityHint("Abre o Treino de origem")
    }
}

private struct DetalheRecordeAviso: View {
    let icon: String
    let texto: String
    var body: some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: icon).foregroundStyle(RW.Palette.info).accessibilityHidden(true)
            Text(texto).font(.subheadline).foregroundStyle(RW.Palette.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(RW.Space.s4)
        .background(RW.Palette.infoSoft, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: Mock e prévias

enum DetalheRecordeMock {
    private static func d(_ dias: Int) -> Date { Calendar.current.date(byAdding: .day, value: -dias, to: .now)! }
    static let atual = DetalheRecordeMarca(valor: "7:12,4", data: d(9), treinoOrigem: "Intervalado 8×500 m")
    static let anteriores = [
        DetalheRecordeMarca(valor: "7:21,0", data: d(75), treinoOrigem: "Teste de 2000 m"),
        DetalheRecordeMarca(valor: "7:34,8", data: d(160), treinoOrigem: "Limiar 3×10 min"),
        DetalheRecordeMarca(valor: "7:49,1", data: d(300), treinoOrigem: "Treino livre"),
    ]
}

#Preview("Escuro") {
    NavigationStack {
        DetalheRecordeView(titulo: "2000 m",
                           estado: .comHistorico(atual: DetalheRecordeMock.atual, anteriores: DetalheRecordeMock.anteriores))
    }.preferredColorScheme(.dark)
}

#Preview("Claro") {
    NavigationStack {
        DetalheRecordeView(titulo: "2000 m",
                           estado: .comHistorico(atual: DetalheRecordeMock.atual, anteriores: DetalheRecordeMock.anteriores))
    }.preferredColorScheme(.light)
}

#Preview("Sem anteriores") {
    NavigationStack { DetalheRecordeView(titulo: "500 m", estado: .semAnteriores(atual: DetalheRecordeMock.atual)) }
        .preferredColorScheme(.dark)
}

#Preview("Não registrado, acessibilidade") {
    NavigationStack { DetalheRecordeView(titulo: "5000 m", estado: .naoRegistrado) }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
