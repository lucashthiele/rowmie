import SwiftUI

/// Screen 14 — list of closed Plans. Assumes a `NavigationStack` in the parent.
struct ClosedPlansView: View {
    var state: ClosedPlansState = .ready(ClosedPlansMock.plans)
    var onRetry: () -> Void = {}

    var body: some View {
        Group {
            switch state {
            case .loading: ClosedPlansLoading()
            case .error:
                ClosedPlansMessage(icon: "exclamationmark.triangle", title: String(localized: "Could not load"),
                                        message: String(localized: "Try again in a moment."), retryTitle: String(localized: "Try again"), onRetry: onRetry)
            case .ready(let plans):
                if plans.isEmpty {
                    ClosedPlansMessage(icon: "archivebox", title: String(localized: "No ended Plans"),
                                            message: String(localized: "Finished or ended Plans will show up here."))
                } else {
                    List(plans) { plan in
                        NavigationLink { ClosedPlansDetailView(plan: plan) } label: { ClosedPlansRow(plan: plan) }
                            .listRowBackground(RW.Palette.surface)
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                }
            }
        }
        .background(RW.Palette.bg)
        .navigationTitle("Ended Plans")
        .navigationBarTitleDisplayMode(.large)
    }
}

struct ClosedPlansRow: View {
    let plan: ClosedPlansPlan

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            HStack(alignment: .firstTextBaseline) {
                Text(plan.name).font(.headline).foregroundStyle(RW.Palette.ink)
                Spacer(minLength: RW.Space.s2)
                ClosedPlansReasonBadge(reason: plan.reason)
            }
            Text(ClosedPlansFormat.period(plan.start, plan.end))
                .font(.footnote).foregroundStyle(RW.Palette.ink2)
            HStack(spacing: RW.Space.s2) {
                Text("Adherence").metricLabel()
                Text("\(plan.percent)%").metricMD().foregroundStyle(RW.Palette.ink)
            }
        }
        .padding(.vertical, RW.Space.s1)
        .frame(minHeight: RW.Size.tap, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(plan.name), \(ClosedPlansFormat.period(plan.start, plan.end)), \(plan.reason.label), Adherence \(plan.percent) percent")
        .accessibilityHint("Opens the Plan details")
    }
}

struct ClosedPlansReasonBadge: View {
    let reason: ClosedPlansReason
    var body: some View {
        Label(reason.label, systemImage: reason.symbol)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(reason.fg)
            .padding(.horizontal, 10).frame(minHeight: 24)
            .background(reason.bg, in: Capsule())
    }
}

/// Read-only detail: weeks, Sessions and status. No reactivate action in v1.
struct ClosedPlansDetailView: View {
    let plan: ClosedPlansPlan

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: RW.Space.s2) {
                    Text("Final Adherence").metricLabel()
                    Text("\(plan.percent)%").metricXL().foregroundStyle(RW.Palette.ink)
                    HStack {
                        ClosedPlansReasonBadge(reason: plan.reason)
                        Text(ClosedPlansFormat.period(plan.start, plan.end))
                            .font(.footnote).foregroundStyle(RW.Palette.ink2)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Final Adherence \(plan.percent) percent, \(plan.reason.label), \(ClosedPlansFormat.period(plan.start, plan.end))")
                .listRowBackground(RW.Palette.surface)
            }
            ForEach(plan.weeks) { week in
                Section(week.title) {
                    ForEach(week.sessions) { s in
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: RW.Space.s1) {
                                Text(s.name).font(.body).foregroundStyle(RW.Palette.ink)
                                Text(ClosedPlansFormat.day(s.date))
                                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
                            }
                            Spacer(minLength: RW.Space.s2)
                            Label(s.status.label, systemImage: s.status.symbol)
                                .font(.footnote.weight(.semibold))
                                .strikethrough(s.status == .skipped)
                                .foregroundStyle(s.status.fg)
                                .padding(.horizontal, 10).frame(minHeight: 24)
                                .background(s.status.bg, in: Capsule())
                        }
                        .frame(minHeight: RW.Size.tap)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(s.name), \(ClosedPlansFormat.day(s.date)), \(s.status.label)")
                        .listRowBackground(RW.Palette.surface)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(RW.Palette.bg)
        .navigationTitle(plan.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ClosedPlansLoading: View {
    var body: some View {
        VStack(spacing: RW.Space.s3) {
            ProgressView()
            Text("Loading Plans…").font(.callout).foregroundStyle(RW.Palette.ink2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

struct ClosedPlansMessage: View {
    let icon: String, title: String, message: String
    var retryTitle: String? = nil
    var onRetry: () -> Void = {}

    var body: some View {
        VStack(spacing: RW.Space.s3) {
            Image(systemName: icon).font(.largeTitle).foregroundStyle(RW.Palette.ink3).accessibilityHidden(true)
            Text(title).font(.headline).foregroundStyle(RW.Palette.ink).multilineTextAlignment(.center)
            Text(message).font(.callout).foregroundStyle(RW.Palette.ink2).multilineTextAlignment(.center)
            if let retryTitle {
                Button(retryTitle, action: onRetry)
                    .buttonStyle(.borderedProminent).controlSize(.large).buttonBorderShape(.capsule)
                    .tint(RW.Palette.accent)
            }
        }
        .padding(RW.Space.s6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview("Dark") {
    NavigationStack { ClosedPlansView() }.preferredColorScheme(.dark)
}
#Preview("Light") {
    NavigationStack { ClosedPlansView() }.preferredColorScheme(.light)
}
#Preview("Empty") {
    NavigationStack { ClosedPlansView(state: .ready([])) }.preferredColorScheme(.dark)
}
#Preview("Error") {
    NavigationStack { ClosedPlansView(state: .error) }.preferredColorScheme(.dark)
}
#Preview("Detail") {
    NavigationStack { ClosedPlansDetailView(plan: ClosedPlansMock.plans[1]) }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility2)
}
