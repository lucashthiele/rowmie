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
            .navigationTitle("Reference Pace")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Close") { viewModel.onClose() }
                }
            }
        }
        .animation(.smooth, value: viewModel.phase)
    }

    @ViewBuilder private var content: some View {
        switch viewModel.phase {
        case .loading:
            ProgressView("Loading…").frame(maxWidth: .infinity).padding(.top, RW.Space.s10)
        case .empty:
            emptyState
        case .showing, .testScheduled:
            if let current = viewModel.current {
                ReferencePaceSummaryCard(current: current, change: viewModel.periodChange)
                if viewModel.history.count > 1 { ReferencePaceChart(points: viewModel.history) }
            }
            if viewModel.phase == .testScheduled { notice(String(localized: "Test Session scheduled"), String(localized: "It shows up in your Plan. The Reference Pace only changes when you confirm the result in the Summary."), "checkmark.circle.fill", RW.Palette.positive, RW.Palette.positiveSoft) }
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
                Text("No Reference Pace").font(.title3.weight(.semibold)).foregroundStyle(RW.Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Do a 2000 m Test Session or enter a time you already have. The Plan’s Targets are based on it.")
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
                Label("Do a Test Session", systemImage: "stopwatch").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).tint(RW.Palette.lake)
            .controlSize(.extraLarge).buttonBorderShape(.capsule)
            .disabled(viewModel.phase == .testScheduled)
            Button { viewModel.openManual() } label: {
                Label("Enter a 2000 m time", systemImage: "pencil").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered).tint(RW.Palette.lake)
            .controlSize(.extraLarge).buttonBorderShape(.capsule)
        }
    }

    private var rule: some View {
        Text("The Reference Pace never changes on its own from other Workouts: only from a Test Session confirmed in the Summary or a time entered here.")
            .font(.footnote).foregroundStyle(RW.Palette.ink3)
    }

    // MARK: Manual entry

    private var manualField: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Your 2000 m time").metricLabel()
            TextField("m:ss, for example 8:29", text: $viewModel.manualText)
                .keyboardType(.numbersAndPunctuation)
                .font(.title2.weight(.semibold).monospacedDigit())
                .focused($isFieldFocused)
                .padding(RW.Space.s3)
                .frame(minHeight: RW.Size.control)
                .background(RW.Palette.surface2, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
                .submitLabel(.done)
                .onSubmit { viewModel.validateManual() }
                .accessibilityLabel("2000 meter time")
                .accessibilityHint("Format: minutes, colon, seconds")
            if let error = viewModel.fieldError {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote).foregroundStyle(RW.Palette.danger)
            }
            Button { viewModel.validateManual() } label: {
                Text("Continue").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).tint(RW.Palette.lake)
            .controlSize(.extraLarge).buttonBorderShape(.capsule)
            .disabled(viewModel.manualText.trimmingCharacters(in: .whitespaces).isEmpty)
            Button("Cancel") { viewModel.cancel() }
                .frame(maxWidth: .infinity).frame(minHeight: RW.Size.tap)
                .foregroundStyle(RW.Palette.ink2)
        }
        .onAppear { isFieldFocused = true }
    }

    // MARK: Confirmation

    private var confirmation: some View {
        VStack(alignment: .leading, spacing: RW.Space.s4) {
            notice(String(localized: "All future Sessions will be recalibrated"),
                   String(localized: "The Plan’s pace Targets will be based on the new Reference Pace."),
                   "arrow.triangle.2.circlepath", RW.Palette.lake, RW.Palette.lakeSoft)
            if let current = viewModel.current, let newPace = viewModel.newPace {
                ReferencePaceBeforeAfter(sessionName: viewModel.example.name,
                                         before: viewModel.example.target(for: current.pace),
                                         after: viewModel.example.target(for: newPace),
                                         paceBefore: current.pace, paceAfter: newPace)
            }
            if viewModel.phase == .error {
                notice(String(localized: "Could not save"), String(localized: "Your Reference Pace has not changed. Try again."),
                       "exclamationmark.triangle.fill", RW.Palette.danger, RW.Palette.dangerSoft)
            }
            Button { Task { await viewModel.confirm() } } label: {
                Group {
                    if viewModel.phase == .saving { ProgressView().accessibilityLabel("Saving") }
                    else { Text(viewModel.phase == .error ? String(localized: "Try again") : String(localized: "Confirm")).frame(maxWidth: .infinity) }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).tint(RW.Palette.lake)
            .controlSize(.extraLarge).buttonBorderShape(.capsule)
            .disabled(viewModel.phase == .saving)
            Button("Back") { viewModel.backFromNotice() }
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
            Text("Reference Pace").metricLabel()
            HStack(alignment: .firstTextBaseline, spacing: RW.Space.s2) {
                Text(ReferencePaceFormat.pace(current.pace)).metricXL().foregroundStyle(RW.Palette.lake)
                Text("/500 m").font(.footnote).foregroundStyle(RW.Palette.ink2)
            }
            .lineLimit(1).minimumScaleFactor(0.6)
            Divider().overlay(RW.Palette.separator)
            row("2000 m", ReferencePaceFormat.time(current.time2000))
            row(String(localized: "Date"), ReferencePaceFormat.shortDate(current.date))
            row(String(localized: "Source"), current.source.label)
            if let v = change {
                row(String(localized: "Trend"), String(localized: "\(ReferencePaceFormat.change(v)) over the period"))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard(RW.Radius.lg, padding: RW.Space.s5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Reference Pace \(ReferencePaceFormat.pace(current.pace)) per 500 meters. 2000 meters in \(ReferencePaceFormat.time(current.time2000)). \(current.source.label), \(ReferencePaceFormat.shortDate(current.date)).")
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
            Text("Trend").metricLabel()
            Chart(points) { p in
                LineMark(x: .value("Date", p.date), y: .value("Pace", p.paceSeconds))
                    .foregroundStyle(RW.Palette.lake).interpolationMethod(.monotone)
                PointMark(x: .value("Date", p.date), y: .value("Pace", p.paceSeconds))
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
        .accessibilityLabel("Reference Pace trend")
        .accessibilityValue(points.map { "\(ReferencePaceFormat.shortDate($0.date)), \(ReferencePaceFormat.pace($0.paceSeconds))" }.joined(separator: "; "))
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
            Text("Example · \(sessionName)").metricLabel()
            ViewThatFits(in: .horizontal) {
                HStack(spacing: RW.Space.s3) { columns }
                VStack(spacing: RW.Space.s3) { columns }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Example, \(sessionName). Target before \(ReferencePaceFormat.pace(before)), after \(ReferencePaceFormat.pace(after)) per 500 meters.")
    }

    @ViewBuilder private var columns: some View {
        column(String(localized: "Before"), before, RW.Palette.ink2)
        Image(systemName: "arrow.right").foregroundStyle(RW.Palette.ink3).accessibilityHidden(true)
        column(String(localized: "After"), after, RW.Palette.lake)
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
