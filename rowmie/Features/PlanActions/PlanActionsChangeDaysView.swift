import SwiftUI

/// Sheet for "Alterar dias da semana": picks the weekdays and re-spreads the future Sessions.
struct PlanActionsChangeDaysView: View {
    @Environment(PlanStore.self) private var store
    var onClose: () -> Void = {}

    @State private var selected: Set<Int> = []

    // Monday-first (Calendar weekday numbers).
    private let days: [(weekday: Int, short: String, full: String)] = [
        (2, "Seg", "segunda"), (3, "Ter", "terça"), (4, "Qua", "quarta"), (5, "Qui", "quinta"),
        (6, "Sex", "sexta"), (7, "Sáb", "sábado"), (1, "Dom", "domingo"),
    ]
    private var required: Int { store.plan?.daysPerWeek ?? 3 }
    private var canSave: Bool { selected.count == required }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: RW.Space.s5) {
                Text("Escolha \(required) dias por semana. As Sessões futuras serão reagendadas; as já realizadas ou puladas não mudam.")
                    .font(.subheadline).foregroundStyle(RW.Palette.ink2)
                HStack(spacing: RW.Space.s2) {
                    ForEach(days, id: \.weekday) { day in chip(day) }
                }
                Text("\(selected.count) de \(required) dias selecionados")
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
                Spacer()
            }
            .padding(RW.Space.s4)
            .background(RW.Palette.bg)
            .navigationTitle("Alterar dias da semana")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar", action: onClose) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") { store.changeWeekdays(selected); onClose() }.disabled(!canSave)
                }
            }
        }
        .presentationDetents([.medium])
        .onAppear { selected = store.plan?.weekdays ?? [] }
    }

    private func chip(_ day: (weekday: Int, short: String, full: String)) -> some View {
        let on = selected.contains(day.weekday)
        return Button {
            if on { selected.remove(day.weekday) } else { selected.insert(day.weekday) }
        } label: {
            Text(day.short).font(.footnote.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: RW.Size.tap)
                .foregroundStyle(on ? RW.Palette.accent : RW.Palette.ink)
                .background(on ? RW.Palette.accentSoft : RW.Palette.surface2,
                            in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.full)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}
