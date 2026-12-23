import SwiftUI

/// Screen 21 — Rower (connection).
struct RowerView: View {
    @State private var viewModel: RowerViewModel

    init(viewModel: RowerViewModel? = nil) {
        _viewModel = State(initialValue: viewModel ?? RowerViewModel())
    }

    var body: some View {
        Group {
            ScrollView {
                VStack(alignment: .leading, spacing: RW.Space.s6) {
                    RowerStatusCard(viewModel: viewModel)
                    if viewModel.phase == .connected || viewModel.phase == .disconnected { diagnostics }
                    RowerNotice(icon: "info.circle.fill", title: String(localized: "One connection"),
                                  text: String(localized: "The Rower accepts one device at a time. If another app or iPhone is connected, close it before searching."),
                                  tint: RW.Palette.info, background: RW.Palette.infoSoft)
                }
                .padding(.horizontal, RW.Space.s4)
                .padding(.vertical, RW.Space.s4)
            }
            .background(RW.Palette.bg)
            .navigationTitle("Rower")
            .navigationBarTitleDisplayMode(.large)
        }
        .animation(.smooth, value: viewModel.phase)
        .confirmationDialog("Forget the Rower?", isPresented: $viewModel.confirmingForget, titleVisibility: .visible) {
            Button("Forget", role: .destructive) { viewModel.forget() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You will need to search and connect again before the next Workout.")
        }
    }

    @ViewBuilder private var diagnostics: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Toggle(isOn: $viewModel.diagnosticsEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Diagnostics mode").font(.headline)
                    Text("Shows what the Rower sends (FTMS).").font(.subheadline).foregroundStyle(RW.Palette.ink2)
                }
            }
            .tint(RW.Palette.accent)
            .frame(minHeight: RW.Size.tap)
            .rwCard()

            if viewModel.diagnosticsEnabled {
                Text("Fields sent").metricLabel().accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    ForEach(Array(viewModel.fields.enumerated()), id: \.element.id) { i, c in
                        RowerFieldRow(field: c, stale: viewModel.phase == .disconnected)
                        if i < viewModel.fields.count - 1 { Divider().overlay(RW.Palette.separator) }
                    }
                }
                .rwCard(padding: RW.Space.s2)
                if viewModel.missingFieldCount > 0 {
                    Text("Missing fields marked “calculated by app” are derived from distance and time.")
                        .font(.footnote).foregroundStyle(RW.Palette.ink2)
                }
            }
        }
    }
}

private struct RowerStatusCard: View {
    @Bindable var viewModel: RowerViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s4) {
            HStack(spacing: RW.Space.s3) {
                Image(systemName: "figure.rower").font(.title2).foregroundStyle(RW.Palette.lake)
                    .frame(width: 44, height: 44).background(RW.Palette.lakeSoft, in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.hasDevice ? viewModel.aparelho : String(localized: "No Rower")).font(.headline)
                    RowerPill(phase: viewModel.phase)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)

            Text(descriptionText).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)

            actions
        }
        .rwCard(RW.Radius.md)
    }

    private var descriptionText: String {
        switch viewModel.phase {
        case .unpaired: String(localized: "Turn on the Rower and tap Search to pair.")
        case .searching: String(localized: "Searching for the Rower over Bluetooth…")
        case .connecting: String(localized: "Connecting to \(viewModel.aparelho)…")
        case .connected: String(localized: "Ready for the Workout. Data arrives with every stroke.")
        case .disconnected: String(localized: "The connection was lost. Outside a Workout, rowing again does not reconnect on its own.")
        case .bluetoothOff: String(localized: "Bluetooth is off. Turn it on in Settings to connect.")
        case .noPermission: String(localized: "Rowmie does not have Bluetooth permission. Allow it in iPhone Settings.")
        }
    }

    @ViewBuilder private var actions: some View {
        switch viewModel.phase {
        case .unpaired:
            button(String(localized: "Search for Rower"), "magnifyingglass", prominent: true) { viewModel.search() }
        case .searching, .connecting:
            HStack(spacing: RW.Space.s3) { ProgressView(); Text(viewModel.phase == .searching ? String(localized: "Searching…") : String(localized: "Connecting…")).font(.body) }
                .frame(minHeight: RW.Size.tap)
                .accessibilityElement(children: .combine)
        case .connected:
            button(String(localized: "Search for Rower"), "magnifyingglass", prominent: false) { viewModel.search() }
            forgetButton
        case .disconnected:
            button(String(localized: "Reconnect"), "arrow.clockwise", prominent: true) { viewModel.reconnect() }
            forgetButton
        case .bluetoothOff, .noPermission:
            Button { if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) } } label: {
                Label("Open Settings", systemImage: "gear").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.extraLarge).buttonBorderShape(.capsule)
        }
    }

    private var forgetButton: some View {
        Button(role: .destructive) { viewModel.confirmingForget = true } label: {
            Text("Forget").frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered).controlSize(.large).buttonBorderShape(.capsule)
    }

    @ViewBuilder private func button(_ t: String, _ s: String, prominent: Bool, _ a: @escaping () -> Void) -> some View {
        if prominent {
            Button(action: a) { Label(t, systemImage: s).frame(maxWidth: .infinity) }
                .buttonStyle(.borderedProminent).controlSize(.extraLarge).buttonBorderShape(.capsule)
        } else {
            Button(action: a) { Label(t, systemImage: s).frame(maxWidth: .infinity) }
                .buttonStyle(.bordered).controlSize(.large).buttonBorderShape(.capsule)
        }
    }
}

/// Local ConnectionPill (the shared one does not exist in Shared yet).
private struct RowerPill: View {
    let phase: RowerPhase

    private var info: (text: String, icon: String, tint: Color, isError: Bool) {
        switch phase {
        case .connected: (String(localized: "Connected · FTMS"), "checkmark.circle.fill", RW.Palette.positive, false)
        case .connecting: (String(localized: "Connecting…"), "antenna.radiowaves.left.and.right", RW.Palette.caution, false)
        case .searching: (String(localized: "Searching…"), "magnifyingglass", RW.Palette.caution, false)
        case .unpaired: (String(localized: "Not paired yet"), "link.badge.plus", RW.Palette.ink2, false)
        case .disconnected: (String(localized: "Disconnected · tap to reconnect"), "exclamationmark.triangle.fill", RW.Palette.danger, true)
        case .bluetoothOff: (String(localized: "Bluetooth is off"), "exclamationmark.triangle.fill", RW.Palette.danger, true)
        case .noPermission: (String(localized: "No Bluetooth permission"), "exclamationmark.triangle.fill", RW.Palette.danger, true)
        }
    }

    var body: some View {
        let i = info
        Label(i.text, systemImage: i.icon)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(i.isError ? RW.Palette.danger : RW.Palette.ink)
            .symbolRenderingMode(.monochrome)
            .padding(.horizontal, RW.Space.s3).padding(.vertical, RW.Space.s1 + 2)
            .background(i.isError ? RW.Palette.dangerSoft : RW.Palette.surface2, in: .capsule)
            .overlay(alignment: .leading) { EmptyView() }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Rower status: \(i.text)")
    }
}

private struct RowerFieldRow: View {
    let field: RowerField
    let stale: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: RW.Space.s3) {
            Image(systemName: icon).foregroundStyle(tint).frame(width: 24).accessibilityHidden(true)
            Text(field.name).font(.body)
            Spacer(minLength: RW.Space.s2)
            Text(value).font(.body.monospacedDigit()).foregroundStyle(RW.Palette.ink2)
                .multilineTextAlignment(.trailing)
        }
        .padding(RW.Space.s3)
        .frame(minHeight: RW.Size.tap)
        .accessibilityElement(children: .combine)
    }

    private var icon: String {
        switch field.status {
        case .sent: "checkmark.circle.fill"
        case .missing: field.computedByApp ? "function" : "minus.circle"
        case .waiting: "hourglass"
        }
    }
    private var tint: Color {
        switch field.status {
        case .sent: stale ? RW.Palette.ink3 : RW.Palette.positive
        case .missing: field.computedByApp ? RW.Palette.info : RW.Palette.caution
        case .waiting: RW.Palette.ink3
        }
    }
    private var value: String {
        switch field.status {
        case .sent(let v): stale ? String(localized: "\(v) (last)") : v
        case .missing: field.computedByApp ? String(localized: "calculated by app") : String(localized: "not sent")
        case .waiting: String(localized: "waiting")
        }
    }
}

private struct RowerNotice: View {
    let icon: String, title: String, text: String, tint: Color, background: Color
    var body: some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: icon).foregroundStyle(tint).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(text).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(RW.Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(background, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview("Connected · dark") { RowerView().preferredColorScheme(.dark) }
#Preview("Connected · light") { RowerView().preferredColorScheme(.light) }
#Preview("Unpaired · dark") { RowerView(viewModel: .init(phase: .unpaired)).preferredColorScheme(.dark) }
#Preview("Disconnected · light") { RowerView(viewModel: .init(phase: .disconnected)).preferredColorScheme(.light) }
#Preview("Bluetooth off · dark") { RowerView(viewModel: .init(phase: .bluetoothOff)).preferredColorScheme(.dark) }
