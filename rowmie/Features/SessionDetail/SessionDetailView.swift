import SwiftUI

/// Screen 7 — Session Detail (pushed onto the NavigationStack).
struct SessionDetailView: View {
    var date: SessionDetailDate = .intervals
    var onStart: () -> Void = {}
    var onViewWorkout: () -> Void = {}
    var onReschedule: () -> Void = {}
    var onEdit: () -> Void = {}
    var onSkip: () -> Void = {}
    var onRemove: () -> Void = {}

    @State private var confirmRemoval = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RW.Space.s6) {
                header
                SessionDetailProfile(blocks: date.blocksExpanded, description: date.descriptionProfile)
                metrics
                noticeStatus
                blocks
                if let text = date.instructions {
                    Text(text)
                        .font(.callout).foregroundStyle(RW.Palette.ink2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .rwCard()
                }
            }
            .padding(.horizontal, RW.Space.s4)
            .padding(.top, RW.Space.s2)
            .padding(.bottom, RW.Space.s6)
        }
        .background(RW.Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { menuActions } }
        .safeAreaInset(edge: .bottom, spacing: 0) { footer }
        .confirmationDialog("Remove the Test Session?", isPresented: $confirmRemoval, titleVisibility: .visible) {
            Button("Remove", role: .destructive, action: onRemove)
            Button("Cancel", role: .cancel) {}
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Text("\(date.date) · \(date.week)")
                .font(.subheadline).foregroundStyle(RW.Palette.ink2)
            Text(date.title)
                .font(.title.bold()).foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: RW.Space.s2) {
                if date.status != .pending { badge(date.status.name, date.status.symbol, date.status.color, date.status.colorBackground, struck: date.status == .skipped) }
                if date.isTest { badge(String(localized: "Test Session"), "stopwatch", RW.Palette.lake, RW.Palette.lakeSoft) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func badge(_ text: String, _ symbol: String, _ color: Color, _ background: Color, struck: Bool = false) -> some View {
        Label(text, systemImage: symbol)
            .font(.footnote.weight(.semibold))
            .strikethrough(struck)
            .foregroundStyle(color)
            .padding(.horizontal, RW.Space.s3).padding(.vertical, RW.Space.s1)
            .background(background, in: Capsule())
    }

    // MARK: Metrics

    private var metrics: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: RW.Space.s2) { tiles }
                VStack(spacing: RW.Space.s2) { tiles }
            }
        }
    }

    @ViewBuilder private var tiles: some View {
        tile(String(localized: "Duration"), date.duration)
        tile(String(localized: "Distance"), date.distance)
        tile(String(localized: "Work"), date.distanceWork)
    }

    private func tile(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s1) {
            Text(label).metricLabel()
            Text(value).metricMD().foregroundStyle(RW.Palette.ink)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard(RW.Radius.md, padding: RW.Space.s3)
        .accessibilityElement(children: .combine)
    }

    // MARK: Notices by status

    @ViewBuilder private var noticeStatus: some View {
        if date.isTest {
            notice("stopwatch", RW.Palette.lake, RW.Palette.lakeSoft,
                  date.paceReference.map { String(localized: "The result of this Test Session resets the Reference Pace (now \($0)).") }
                    ?? String(localized: "The result of this Test Session sets the Reference Pace. The Plan does not have one yet."))
        }
        if date.hasWorkout {
            VStack(alignment: .leading, spacing: RW.Space.s2) {
                Text("Targets frozen on the day. They do not change if the Reference Pace changes later.")
                    .font(.callout).foregroundStyle(RW.Palette.ink2)
                Button(action: onViewWorkout) {
                    Label("View Workout details", systemImage: "chevron.right")
                        .labelStyle(.titleAndIcon).font(.body.weight(.semibold))
                }
                .frame(minHeight: RW.Size.tap, alignment: .leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .rwCard()
        }
        if date.status == .skipped {
            notice("minus", RW.Palette.ink2, RW.Palette.surface2,
                  String(localized: "You skipped this Session. You can reschedule it within the week."))
        }
    }

    private func notice(_ symbol: String, _ color: Color, _ background: Color, _ text: String) -> some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: symbol).foregroundStyle(color).accessibilityHidden(true)
            Text(text).font(.callout).foregroundStyle(RW.Palette.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(RW.Space.s4)
        .background(background, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // MARK: Blocks

    private var blocks: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                Text("Blocks").font(.title3.weight(.semibold)).foregroundStyle(RW.Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if let ref = date.paceReference {
                    Text("Reference Pace \(ref)")
                        .font(.footnote).foregroundStyle(date.isTest ? RW.Palette.lake : RW.Palette.ink2)
                        .multilineTextAlignment(.trailing)
                }
            }
            SessionDetailBlocksList(items: date.items)
        }
    }

    // MARK: Actions

    private var menuActions: some View {
        Menu {
            if date.status == .pending || date.status == .skipped {
                Button("Reschedule", systemImage: "calendar.badge.clock", action: onReschedule)
            }
            if date.status == .pending {
                Button("Edit", systemImage: "pencil", action: onEdit)
                Button("Skip", systemImage: "forward", action: onSkip)
            }
            if date.canRemove {
                Button("Remove", systemImage: "trash", role: .destructive) { confirmRemoval = true }
            }
        } label: {
            Image(systemName: "ellipsis").frame(minWidth: RW.Size.tap, minHeight: RW.Size.tap)
        }
        .accessibilityLabel("Session actions")
        .disabled(date.hasWorkout && !date.canRemove)
    }

    @ViewBuilder private var footer: some View {
        if date.canStart || date.status == .skipped {
            VStack(spacing: 0) {
                Button(action: date.canStart ? onStart : onReschedule) {
                    Label(date.canStart ? String(localized: "Start workout") : String(localized: "Reschedule"),
                          systemImage: date.canStart ? "play.fill" : "calendar.badge.clock")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.extraLarge)
                .buttonBorderShape(.capsule)
                .padding(RW.Space.s4)
            }
            .frame(maxWidth: .infinity)
            .background(RW.Palette.bg)
            .overlay(alignment: .top) { Rectangle().fill(RW.Palette.separator).frame(height: 0.5) }
        }
    }
}

// MARK: - Previews

#Preview("Pending · dark") {
    NavigationStack { SessionDetailView() }.preferredColorScheme(.dark)
}
#Preview("Pending · light") {
    NavigationStack { SessionDetailView() }.preferredColorScheme(.light)
}
#Preview("Done · dark") {
    NavigationStack { SessionDetailView(date: .done) }.preferredColorScheme(.dark)
}
#Preview("Partial · light") {
    NavigationStack { SessionDetailView(date: .partial) }.preferredColorScheme(.light)
}
#Preview("Skipped · dark") {
    NavigationStack { SessionDetailView(date: .skipped) }.preferredColorScheme(.dark)
}
#Preview("Test · dark") {
    NavigationStack { SessionDetailView(date: .test) }.preferredColorScheme(.dark)
}
#Preview("Test without reference · light") {
    NavigationStack { SessionDetailView(date: .testNoReference) }.preferredColorScheme(.light)
}
#Preview("Dynamic Type XXXL · dark") {
    NavigationStack { SessionDetailView() }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
