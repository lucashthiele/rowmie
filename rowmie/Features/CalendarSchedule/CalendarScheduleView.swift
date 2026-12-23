import SwiftUI

struct CalendarScheduleView: View {
    @State private var state: CalendarScheduleState
    var onChange: (CalendarScheduleState) -> Void
    var onOpenSystemSettings: () -> Void

    init(state: CalendarScheduleState = CalendarScheduleMock.on,
         onChange: @escaping (CalendarScheduleState) -> Void = { _ in },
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
        .navigationTitle("Calendar and times")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: state) { _, new in onChange(new) }
        .animation(.default, value: state.publishEnabled)
    }

    private var deniedBanner: some View {
        Section {
            VStack(alignment: .leading, spacing: RW.Space.s3) {
                Label("No access to Calendar", systemImage: "exclamationmark.triangle.fill")
                    .font(.headline).foregroundStyle(RW.Palette.caution)
                Text("Allow access to Calendar in iOS Settings to publish your Sessions to the “Rowmie” calendar.")
                    .font(.subheadline).foregroundStyle(RW.Palette.ink)
                Button("Open iOS Settings", action: onOpenSystemSettings)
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
                    Text("Publish to Calendar").font(.body)
                    Text("Adds the Plan’s Sessions to the “Rowmie” calendar.")
                        .font(.footnote).foregroundStyle(RW.Palette.ink2)
                }
            }
            .frame(minHeight: RW.Size.tap)
            .listRowBackground(RW.Palette.surface)
        }
    }

    private var defaultSection: some View {
        Section {
            DatePicker("Default time",
                       selection: timeBinding(\.defaultTime), displayedComponents: .hourAndMinute)
                .frame(minHeight: RW.Size.tap)
                .listRowBackground(RW.Palette.surface)
        } header: { Text("Default time") } footer: {
            Label("Changing the default only affects future Sessions you have not edited yourself.",
                  systemImage: "info.circle")
                .font(.footnote).foregroundStyle(RW.Palette.info)
        }
    }

    private var exceptionsSection: some View {
        Section {
            ForEach(CalendarScheduleWeekday.ordered) { day in
                CalendarScheduleExceptionRow(
                    day: day, defaultTime: state.defaultTime,
                    exception: state.exceptions[day],
                    onSet: { state.exceptions[day] = $0 },
                    onClear: { state.exceptions[day] = nil })
                .listRowBackground(RW.Palette.surface)
            }
        } header: { Text("Exceptions by weekday") } footer: {
            Text("Optional. Days without an exception use the default time.")
        }
    }

    private var notesSection: some View {
        Section {
            Label {
                Text("Sync is one-way: changes made in the Calendar app do not reschedule the Session.")
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
            } icon: {
                Image(systemName: "arrow.right").foregroundStyle(RW.Palette.ink2)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(.init(top: 0, leading: RW.Space.s4, bottom: 0, trailing: RW.Space.s4))
        }
    }

    private func timeBinding(_ kp: WritableKeyPath<CalendarScheduleState, CalendarScheduleTime>) -> Binding<Date> {
        Binding(get: { state[keyPath: kp].date },
                set: { state[keyPath: kp] = CalendarScheduleTime(date: $0) })
    }
}

private struct CalendarScheduleExceptionRow: View {
    let day: CalendarScheduleWeekday
    let defaultTime: CalendarScheduleTime
    let exception: CalendarScheduleTime?
    var onSet: (CalendarScheduleTime) -> Void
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
                .accessibilityLabel("Remove the exception for \(day.name)")
            }
            .frame(minHeight: RW.Size.tap)
        } else {
            Button { onSet(defaultTime) } label: {
                HStack {
                    Text(day.name).foregroundStyle(RW.Palette.ink)
                    Spacer(minLength: RW.Space.s2)
                    Text("Default").foregroundStyle(RW.Palette.ink2)
                    Image(systemName: "plus.circle").foregroundStyle(RW.Palette.accent)
                }
                .frame(minHeight: RW.Size.tap)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(day.name), uses the default time")
            .accessibilityHint("Adds a time exception")
        }
    }
}

#Preview("Off · dark") {
    NavigationStack { CalendarScheduleView(state: CalendarScheduleMock.off) }.preferredColorScheme(.dark)
}
#Preview("On · dark") {
    NavigationStack { CalendarScheduleView(state: CalendarScheduleMock.withExceptions) }.preferredColorScheme(.dark)
}
#Preview("On · light") {
    NavigationStack { CalendarScheduleView(state: CalendarScheduleMock.withExceptions) }.preferredColorScheme(.light)
}
#Preview("No access · dark · XXL") {
    NavigationStack { CalendarScheduleView(state: CalendarScheduleMock.denied) }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility2)
}
