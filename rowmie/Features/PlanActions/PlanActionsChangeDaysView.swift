import SwiftUI

/// Sheet for "Change weekdays": picks the weekdays and re-spreads the future Sessions.
struct PlanActionsChangeDaysView: View {
    @Environment(PlanStore.self) private var store
    var onClose: () -> Void = {}

    @State private var selected: Set<Int> = []

    private var days: [(weekday: Int, short: String, full: String)] {
        RWFormat.weekdays.map { ($0, RWFormat.capitalizedFirst(RWFormat.weekdayShort($0)), RWFormat.weekdayLong($0)) }
    }
    private var required: Int { store.plan?.daysPerWeek ?? 3 }
    private var canSave: Bool { selected.count == required }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: RW.Space.s5) {
                Text("Choose \(required) days a week. Future Sessions will be rescheduled; completed or skipped ones do not change.")
                    .font(.subheadline).foregroundStyle(RW.Palette.ink2)
                HStack(spacing: RW.Space.s2) {
                    ForEach(days, id: \.weekday) { day in chip(day) }
                }
                Text("\(selected.count) of \(required) days selected")
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
                Spacer()
            }
            .padding(RW.Space.s4)
            .background(RW.Palette.bg)
            .navigationTitle("Change weekdays")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", action: onClose) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { store.changeWeekdays(selected); onClose() }.disabled(!canSave)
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
