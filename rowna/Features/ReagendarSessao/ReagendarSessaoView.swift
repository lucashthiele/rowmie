import SwiftUI

/// Tela 12 — sheet para mover uma Sessão para outro dia sem empurrar a semana.
/// Apresentar com `.sheet`; a view traz seu próprio `NavigationStack`.
struct ReagendarSessaoView: View {
    var sessao: ReagendarSessaoSessao = ReagendarSessaoMock.sessao
    var ocupados: Set<Date> = ReagendarSessaoMock.ocupados
    var status: ReagendarSessaoStatus = .pronto
    var onMover: (Date) -> Void = { _ in }
    var onPular: () -> Void = {}
    var onCancelar: () -> Void = {}

    @State private var semana: Date
    @State private var escolhido: Date?
    @State private var confirmaPular = false

    init(sessao: ReagendarSessaoSessao = ReagendarSessaoMock.sessao,
         ocupados: Set<Date> = ReagendarSessaoMock.ocupados,
         status: ReagendarSessaoStatus = .pronto,
         onMover: @escaping (Date) -> Void = { _ in },
         onPular: @escaping () -> Void = {},
         onCancelar: @escaping () -> Void = {}) {
        self.sessao = sessao; self.ocupados = ocupados; self.status = status
        self.onMover = onMover; self.onPular = onPular; self.onCancelar = onCancelar
        _semana = State(initialValue: ReagendarSessaoFormat.weekStart(of: sessao.origem))
    }

    private var dias: [ReagendarSessaoDia] {
        (0..<7).map { i in
            let d = ReagendarSessaoFormat.cal.date(byAdding: .day, value: i, to: semana)!
            let ocup = ocupados.contains(d) || ReagendarSessaoFormat.cal.isDate(d, inSameDayAs: sessao.origem)
            return ReagendarSessaoDia(date: d, ocupado: ocup)
        }
    }
    private var semFolga: Bool { !dias.contains { !$0.ocupado } }
    private var salvando: Bool { status == .salvando }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: RW.Space.s6) {
                    cabecalho
                    if sessao.isTeste { seletorSemana }
                    if status == .erro { aviso(icon: "exclamationmark.triangle", texto: "Não foi possível mover a Sessão. Tente novamente.", fg: RW.Palette.danger, bg: RW.Palette.dangerSoft) }
                    if semFolga {
                        aviso(icon: "calendar.badge.exclamationmark",
                              texto: sessao.isTeste ? "Sem dias livres nesta semana. Escolha outra semana." : "Sem dias livres nesta semana. Você pode pular a Sessão.",
                              fg: RW.Palette.caution, bg: RW.Palette.cautionSoft)
                    }
                    grade
                    horario
                }
                .padding(RW.Space.s4)
            }
            .background(RW.Palette.bg)
            .safeAreaInset(edge: .bottom) { rodape }
            .navigationTitle("Reagendar Sessão")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar", action: onCancelar).disabled(salvando) }
            }
            .confirmationDialog("Pular esta Sessão?", isPresented: $confirmaPular, titleVisibility: .visible) {
                Button("Pular Sessão", role: .destructive, action: onPular)
                Button("Voltar", role: .cancel) {}
            } message: { Text("A Sessão fica registrada como pulada e a semana segue sem ela.") }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var cabecalho: some View {
        VStack(alignment: .leading, spacing: RW.Space.s1) {
            Text(sessao.nome).font(.title3.weight(.semibold)).foregroundStyle(RW.Palette.ink)
            Text("Hoje em \(ReagendarSessaoFormat.full.string(from: sessao.origem))")
                .font(.subheadline).foregroundStyle(RW.Palette.ink2)
            Text(sessao.isTeste ? "Escolha um novo dia, nesta ou em outra semana." : "Mova dentro desta semana, sem empurrar as próximas Sessões.")
                .font(.footnote).foregroundStyle(RW.Palette.ink3).padding(.top, RW.Space.s1)
        }
        .accessibilityElement(children: .combine)
    }

    private var seletorSemana: some View {
        HStack {
            Button { semana = ReagendarSessaoFormat.cal.date(byAdding: .day, value: -7, to: semana)!; escolhido = nil } label: {
                Image(systemName: "chevron.left").frame(minWidth: RW.Size.tap, minHeight: RW.Size.tap)
            }
            .accessibilityLabel("Semana anterior")
            Spacer()
            Text(ReagendarSessaoFormat.weekRange(semana)).font(.headline).foregroundStyle(RW.Palette.ink)
            Spacer()
            Button { semana = ReagendarSessaoFormat.cal.date(byAdding: .day, value: 7, to: semana)!; escolhido = nil } label: {
                Image(systemName: "chevron.right").frame(minWidth: RW.Size.tap, minHeight: RW.Size.tap)
            }
            .accessibilityLabel("Próxima semana")
        }
        .disabled(salvando)
        .rwCard(RW.Radius.md, padding: RW.Space.s1)
    }

    private var grade: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Text("Dias da semana").metricLabel()
            VStack(spacing: RW.Space.s2) {
                ForEach(dias) { dia in
                    ReagendarSessaoDiaRow(dia: dia, selecionado: escolhido == dia.date, origem: sessao.origem) {
                        escolhido = dia.date
                    }
                    .disabled(dia.ocupado || salvando)
                }
            }
        }
    }

    private var horario: some View {
        HStack(spacing: RW.Space.s3) {
            Image(systemName: "clock").foregroundStyle(RW.Palette.ink2).accessibilityHidden(true)
            Text("Horário do evento").font(.body).foregroundStyle(RW.Palette.ink)
            Spacer()
            Text(sessao.horario).metricMD().foregroundStyle(RW.Palette.ink)
        }
        .rwCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Horário do evento, \(sessao.horario)")
    }

    private func aviso(icon: String, texto: String, fg: Color, bg: Color) -> some View {
        Label { Text(texto).font(.subheadline) } icon: { Image(systemName: icon) }
            .foregroundStyle(fg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(RW.Space.s3)
            .background(bg, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
            .accessibilityElement(children: .combine)
    }

    private var rodape: some View {
        VStack(spacing: RW.Space.s2) {
            Button {
                if let e = escolhido { onMover(e) }
            } label: {
                Group {
                    if salvando { ProgressView() } else { Text("Mover") }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.extraLarge).buttonBorderShape(.capsule)
            .disabled(escolhido == nil || salvando)
            .accessibilityLabel(salvando ? "Movendo Sessão" : "Mover")
            if !sessao.isTeste {
                Button("Pular Sessão", role: .destructive) { confirmaPular = true }
                    .font(.subheadline)
                    .frame(minHeight: RW.Size.tap)
                    .disabled(salvando)
            }
        }
        .padding(.horizontal, RW.Space.s4).padding(.top, RW.Space.s3)
        .background(.bar)
    }
}

struct ReagendarSessaoDiaRow: View {
    let dia: ReagendarSessaoDia
    let selecionado: Bool
    let origem: Date
    let action: () -> Void

    private var isOrigem: Bool { ReagendarSessaoFormat.cal.isDate(dia.date, inSameDayAs: origem) }
    private var nome: String { ReagendarSessaoFormat.weekdayLong.string(from: dia.date).capitalized }
    private var sub: String {
        isOrigem ? "Dia atual" : dia.ocupado ? "Ocupado" : "Livre"
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: RW.Space.s3) {
                Text(ReagendarSessaoFormat.dayNum.string(from: dia.date))
                    .metricMD().frame(minWidth: 36)
                VStack(alignment: .leading, spacing: 0) {
                    Text(nome).font(.body.weight(.medium))
                    Text(sub).font(.footnote).foregroundStyle(RW.Palette.ink2)
                }
                Spacer(minLength: RW.Space.s2)
                if selecionado {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(RW.Palette.accent)
                } else if dia.ocupado {
                    Image(systemName: "lock").foregroundStyle(RW.Palette.ink3)
                }
            }
            .foregroundStyle(RW.Palette.ink)
            .padding(.horizontal, RW.Space.s4).padding(.vertical, RW.Space.s3)
            .frame(maxWidth: .infinity, minHeight: RW.Size.tap, alignment: .leading)
            .background(selecionado ? RW.Palette.accentSoft : RW.Palette.surface,
                        in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: RW.Radius.md, style: .continuous)
                .strokeBorder(selecionado ? RW.Palette.accent : .clear, lineWidth: 2))
            .opacity(dia.ocupado ? 0.55 : 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(nome), \(ReagendarSessaoFormat.dayMonth.string(from: dia.date)), \(sub)")
        .accessibilityAddTraits(selecionado ? .isSelected : [])
    }
}

#Preview("Escuro") {
    Color.clear.sheet(isPresented: .constant(true)) { ReagendarSessaoView() }
        .preferredColorScheme(.dark)
}
#Preview("Claro") {
    Color.clear.sheet(isPresented: .constant(true)) { ReagendarSessaoView() }
        .preferredColorScheme(.light)
}
#Preview("Teste · escuro") {
    Color.clear.sheet(isPresented: .constant(true)) { ReagendarSessaoView(sessao: ReagendarSessaoMock.teste) }
        .preferredColorScheme(.dark)
}
#Preview("Sem dias · claro") {
    Color.clear.sheet(isPresented: .constant(true)) { ReagendarSessaoView(ocupados: ReagendarSessaoMock.lotados) }
        .preferredColorScheme(.light)
}
#Preview("Erro · AX3") {
    Color.clear.sheet(isPresented: .constant(true)) { ReagendarSessaoView(status: .erro) }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
#Preview("Salvando") {
    Color.clear.sheet(isPresented: .constant(true)) { ReagendarSessaoView(status: .salvando) }
        .preferredColorScheme(.dark)
}
