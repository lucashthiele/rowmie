import SwiftUI

/// Screen 12 — sheet to move a Session to another day without pushing the week.
/// Present with `.sheet`; the view brings its own `NavigationStack`.
struct RescheduleSessionView: View {
    var session: RescheduleSessionSession = RescheduleSessionMock.session
    var busy: Set<Date> = RescheduleSessionMock.busy
    var status: RescheduleSessionStatus = .ready
    var onMove: (Date) -> Void = { _ in }
    var onSkip: () -> Void = {}
    var onCancel: () -> Void = {}

    @State private var week: Date
    @State private var chosen: Date?
    @State private var confirmSkip = false

    init(session: RescheduleSessionSession = RescheduleSessionMock.session,
         busy: Set<Date> = RescheduleSessionMock.busy,
         status: RescheduleSessionStatus = .ready,
         onMove: @escaping (Date) -> Void = { _ in },
         onSkip: @escaping () -> Void = {},
         onCancel: @escaping () -> Void = {}) {
        self.session = session; self.busy = busy; self.status = status
        self.onMove = onMove; self.onSkip = onSkip; self.onCancel = onCancel
        _week = State(initialValue: RescheduleSessionFormat.weekStart(of: session.origin))
    }

    private var days: [RescheduleSessionDay] {
        (0..<7).map { i in
            let d = RescheduleSessionFormat.cal.date(byAdding: .day, value: i, to: week)!
            let busy = busy.contains(d) || RescheduleSessionFormat.cal.isDate(d, inSameDayAs: session.origin)
            return RescheduleSessionDay(date: d, busy: busy)
        }
    }
    private var noOffDay: Bool { !days.contains { !$0.busy } }
    private var saving: Bool { status == .saving }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: RW.Space.s6) {
                    header
                    if session.isTest { pickerWeek }
                    if status == .error { notice(icon: "exclamationmark.triangle", text: String(localized: "Could not move the Session. Try again."), fg: RW.Palette.danger, bg: RW.Palette.dangerSoft) }
                    if noOffDay {
                        notice(icon: "calendar.badge.exclamationmark",
                              text: session.isTest ? String(localized: "No free days this week. Choose another week.") : String(localized: "No free days this week. You can skip the Session."),
                              fg: RW.Palette.caution, bg: RW.Palette.cautionSoft)
                    }
                    grid
                    timeOfDay
                }
                .padding(RW.Space.s4)
            }
            .background(RW.Palette.bg)
            .safeAreaInset(edge: .bottom) { footer }
            .navigationTitle("Reschedule Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", action: onCancel).disabled(saving) }
            }
            .confirmationDialog("Skip this Session?", isPresented: $confirmSkip, titleVisibility: .visible) {
                Button("Skip Session", role: .destructive, action: onSkip)
                Button("Back", role: .cancel) {}
            } message: { Text("The Session is recorded as skipped and the week goes on without it.") }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: RW.Space.s1) {
            Text(session.name).font(.title3.weight(.semibold)).foregroundStyle(RW.Palette.ink)
            Text("Now on \(RWFormat.fullDate(session.origin))")
                .font(.subheadline).foregroundStyle(RW.Palette.ink2)
            Text(session.isTest ? String(localized: "Choose a new day, this week or another.") : String(localized: "Move it within this week, without pushing the next Sessions."))
                .font(.footnote).foregroundStyle(RW.Palette.ink3).padding(.top, RW.Space.s1)
        }
        .accessibilityElement(children: .combine)
    }

    private var pickerWeek: some View {
        HStack {
            Button { week = RescheduleSessionFormat.cal.date(byAdding: .day, value: -7, to: week)!; chosen = nil } label: {
                Image(systemName: "chevron.left").frame(minWidth: RW.Size.tap, minHeight: RW.Size.tap)
            }
            .accessibilityLabel("Previous week")
            Spacer()
            Text(RescheduleSessionFormat.weekRange(week)).font(.headline).foregroundStyle(RW.Palette.ink)
            Spacer()
            Button { week = RescheduleSessionFormat.cal.date(byAdding: .day, value: 7, to: week)!; chosen = nil } label: {
                Image(systemName: "chevron.right").frame(minWidth: RW.Size.tap, minHeight: RW.Size.tap)
            }
            .accessibilityLabel("Next week")
        }
        .disabled(saving)
        .rwCard(RW.Radius.md, padding: RW.Space.s1)
    }

    private var grid: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Text("Weekdays").metricLabel()
            VStack(spacing: RW.Space.s2) {
                ForEach(days) { day in
                    RescheduleSessionDayRow(day: day, selected: chosen == day.date, origin: session.origin) {
                        chosen = day.date
                    }
                    .disabled(day.busy || saving)
                }
            }
        }
    }

    private var timeOfDay: some View {
        HStack(spacing: RW.Space.s3) {
            Image(systemName: "clock").foregroundStyle(RW.Palette.ink2).accessibilityHidden(true)
            Text("Event time").font(.body).foregroundStyle(RW.Palette.ink)
            Spacer()
            Text(session.timeOfDay).metricMD().foregroundStyle(RW.Palette.ink)
        }
        .rwCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Event time, \(session.timeOfDay)")
    }

    private func notice(icon: String, text: String, fg: Color, bg: Color) -> some View {
        Label { Text(text).font(.subheadline) } icon: { Image(systemName: icon) }
            .foregroundStyle(fg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(RW.Space.s3)
            .background(bg, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
            .accessibilityElement(children: .combine)
    }

    private var footer: some View {
        VStack(spacing: RW.Space.s2) {
            Button {
                if let e = chosen { onMove(e) }
            } label: {
                Group {
                    if saving { ProgressView() } else { Text("Move") }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.extraLarge).buttonBorderShape(.capsule)
            .disabled(chosen == nil || saving)
            .accessibilityLabel(saving ? String(localized: "Moving Session") : String(localized: "Move"))
            if !session.isTest {
                Button("Skip Session", role: .destructive) { confirmSkip = true }
                    .font(.subheadline)
                    .frame(minHeight: RW.Size.tap)
                    .disabled(saving)
            }
        }
        .padding(.horizontal, RW.Space.s4).padding(.top, RW.Space.s3)
        .background(.bar)
    }
}

struct RescheduleSessionDayRow: View {
    let day: RescheduleSessionDay
    let selected: Bool
    let origin: Date
    let action: () -> Void

    private var isOrigin: Bool { RescheduleSessionFormat.cal.isDate(day.date, inSameDayAs: origin) }
    private var name: String { RWFormat.capitalizedFirst(PlanActionsCalendar.long(day.date)) }
    private var sub: String {
        isOrigin ? String(localized: "Current day") : day.busy ? String(localized: "Busy") : String(localized: "Free")
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: RW.Space.s3) {
                Text("\(RescheduleSessionFormat.cal.component(.day, from: day.date))")
                    .metricMD().frame(minWidth: 36)
                VStack(alignment: .leading, spacing: 0) {
                    Text(name).font(.body.weight(.medium))
                    Text(sub).font(.footnote).foregroundStyle(RW.Palette.ink2)
                }
                Spacer(minLength: RW.Space.s2)
                if selected {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(RW.Palette.accent)
                } else if day.busy {
                    Image(systemName: "lock").foregroundStyle(RW.Palette.ink3)
                }
            }
            .foregroundStyle(RW.Palette.ink)
            .padding(.horizontal, RW.Space.s4).padding(.vertical, RW.Space.s3)
            .frame(maxWidth: .infinity, minHeight: RW.Size.tap, alignment: .leading)
            .background(selected ? RW.Palette.accentSoft : RW.Palette.surface,
                        in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: RW.Radius.md, style: .continuous)
                .strokeBorder(selected ? RW.Palette.accent : .clear, lineWidth: 2))
            .opacity(day.busy ? 0.55 : 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(name), \(RWFormat.shortDate(day.date)), \(sub)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

#Preview("Dark") {
    Color.clear.sheet(isPresented: .constant(true)) { RescheduleSessionView() }
        .preferredColorScheme(.dark)
}
#Preview("Light") {
    Color.clear.sheet(isPresented: .constant(true)) { RescheduleSessionView() }
        .preferredColorScheme(.light)
}
#Preview("Test · dark") {
    Color.clear.sheet(isPresented: .constant(true)) { RescheduleSessionView(session: RescheduleSessionMock.test) }
        .preferredColorScheme(.dark)
}
#Preview("No days · light") {
    Color.clear.sheet(isPresented: .constant(true)) { RescheduleSessionView(busy: RescheduleSessionMock.booked) }
        .preferredColorScheme(.light)
}
#Preview("Error · AX3") {
    Color.clear.sheet(isPresented: .constant(true)) { RescheduleSessionView(status: .error) }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
#Preview("Saving") {
    Color.clear.sheet(isPresented: .constant(true)) { RescheduleSessionView(status: .saving) }
        .preferredColorScheme(.dark)
}
