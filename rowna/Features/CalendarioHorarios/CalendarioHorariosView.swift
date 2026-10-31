import SwiftUI

struct CalendarioHorariosView: View {
    @State private var state: CalendarioHorariosState
    var onChange: (CalendarioHorariosState) -> Void
    var onOpenSystemSettings: () -> Void

    init(state: CalendarioHorariosState = CalendarioHorariosMock.on,
         onChange: @escaping (CalendarioHorariosState) -> Void = { _ in },
         onOpenSystemSettings: @escaping () -> Void = {}) {
        _state = State(initialValue: state)
        self.onChange = onChange
        self.onOpenSystemSettings = onOpenSystemSettings
    }

    var body: some View {
        List {
            if state.access == .denied { deniedBanner }
            publishSection
            if state.publishEnabled && state.access == .granted {
                defaultSection
                exceptionsSection
            }
            notesSection
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(RW.Palette.bg)
        .navigationTitle("Calendário e horários")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: state) { _, new in onChange(new) }
        .animation(.default, value: state.publishEnabled)
    }

    private var deniedBanner: some View {
        Section {
            VStack(alignment: .leading, spacing: RW.Space.s3) {
                Label("Sem acesso ao Calendário", systemImage: "exclamationmark.triangle.fill")
                    .font(.headline).foregroundStyle(RW.Palette.caution)
                Text("Permita o acesso ao Calendário em Ajustes do iOS para publicar as Sessões no calendário “Rowna”.")
                    .font(.subheadline).foregroundStyle(RW.Palette.ink)
                Button("Abrir Ajustes do iOS", action: onOpenSystemSettings)
                    .buttonStyle(.bordered)
                    .frame(minHeight: RW.Size.tap)
            }
            .accessibilityElement(children: .contain)
            .listRowBackground(RW.Palette.cautionSoft)
        }
    }

    private var publishSection: some View {
        Section {
            Toggle(isOn: $state.publishEnabled) {
                VStack(alignment: .leading, spacing: RW.Space.s1) {
                    Text("Publicar no Calendário").font(.body)
                    Text("Cria as Sessões do Plano no calendário “Rowna”.")
                        .font(.footnote).foregroundStyle(RW.Palette.ink2)
                }
            }
            .frame(minHeight: RW.Size.tap)
            .listRowBackground(RW.Palette.surface)
        }
    }

    private var defaultSection: some View {
        Section {
            DatePicker("Horário padrão",
                       selection: timeBinding(\.defaultTime), displayedComponents: .hourAndMinute)
                .frame(minHeight: RW.Size.tap)
                .listRowBackground(RW.Palette.surface)
        } header: { Text("Horário padrão") } footer: {
            Label("Mudar o padrão afeta só as Sessões futuras que você não editou à mão.",
                  systemImage: "info.circle")
                .font(.footnote).foregroundStyle(RW.Palette.info)
        }
    }

    private var exceptionsSection: some View {
        Section {
            ForEach(CalendarioHorariosWeekday.allCases) { day in
                CalendarioHorariosExceptionRow(
                    day: day, defaultTime: state.defaultTime,
                    exception: state.exceptions[day],
                    onSet: { state.exceptions[day] = $0 },
                    onClear: { state.exceptions[day] = nil })
                .listRowBackground(RW.Palette.surface)
            }
        } header: { Text("Exceção por dia da semana") } footer: {
            Text("Opcional. Dias sem exceção usam o horário padrão.")
        }
    }

    private var notesSection: some View {
        Section {
            Label {
                Text("A sincronização é só de ida: mudanças feitas no app Calendário não reagendam a Sessão.")
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
            } icon: {
                Image(systemName: "arrow.right").foregroundStyle(RW.Palette.ink2)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(.init(top: 0, leading: RW.Space.s4, bottom: 0, trailing: RW.Space.s4))
        }
    }

    private func timeBinding(_ kp: WritableKeyPath<CalendarioHorariosState, CalendarioHorariosTime>) -> Binding<Date> {
        Binding(get: { state[keyPath: kp].date },
                set: { state[keyPath: kp] = CalendarioHorariosTime(date: $0) })
    }
}

private struct CalendarioHorariosExceptionRow: View {
    let day: CalendarioHorariosWeekday
    let defaultTime: CalendarioHorariosTime
    let exception: CalendarioHorariosTime?
    var onSet: (CalendarioHorariosTime) -> Void
    var onClear: () -> Void

    var body: some View {
        if let exception {
            HStack {
                Text(day.name)
                Spacer(minLength: RW.Space.s2)
                DatePicker(day.name,
                           selection: Binding(get: { exception.date }, set: { onSet(.init(date: $0)) }),
                           displayedComponents: .hourAndMinute)
                    .labelsHidden()
                Button(role: .destructive, action: onClear) {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(RW.Palette.ink3)
                        .frame(minWidth: RW.Size.tap, minHeight: RW.Size.tap)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remover exceção de \(day.name)")
            }
            .frame(minHeight: RW.Size.tap)
        } else {
            Button { onSet(defaultTime) } label: {
                HStack {
                    Text(day.name).foregroundStyle(RW.Palette.ink)
                    Spacer(minLength: RW.Space.s2)
                    Text("Padrão").foregroundStyle(RW.Palette.ink2)
                    Image(systemName: "plus.circle").foregroundStyle(RW.Palette.accent)
                }
                .frame(minHeight: RW.Size.tap)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(day.name), usa o horário padrão")
            .accessibilityHint("Adiciona uma exceção de horário")
        }
    }
}

#Preview("Desativado · escuro") {
    NavigationStack { CalendarioHorariosView(state: CalendarioHorariosMock.off) }.preferredColorScheme(.dark)
}
#Preview("Ativado · escuro") {
    NavigationStack { CalendarioHorariosView(state: CalendarioHorariosMock.withExceptions) }.preferredColorScheme(.dark)
}
#Preview("Ativado · claro") {
    NavigationStack { CalendarioHorariosView(state: CalendarioHorariosMock.withExceptions) }.preferredColorScheme(.light)
}
#Preview("Sem acesso · escuro · XXL") {
    NavigationStack { CalendarioHorariosView(state: CalendarioHorariosMock.denied) }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility2)
}
