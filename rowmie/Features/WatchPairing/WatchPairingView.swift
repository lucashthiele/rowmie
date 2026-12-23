import SwiftUI

/// Settings > Apple Watch: pairing status, instructions, heart rate permission and connection test.
struct WatchPairingView: View {
    @State private var viewModel: WatchPairingViewModel

    init(viewModel: WatchPairingViewModel? = nil) {
        _viewModel = State(initialValue: viewModel ?? WatchPairingViewModel())
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RW.Space.s6) {
                statusCard
                if viewModel.status.isPaired { instructions }
                permissionCard
                testSection
            }
            .padding(.horizontal, RW.Space.s4)
            .padding(.vertical, RW.Space.s4)
        }
        .background(RW.Palette.bg)
        .navigationTitle("Apple Watch")
        .navigationBarTitleDisplayMode(.large)
        .animation(.smooth, value: viewModel.status)
    }

    // MARK: Status

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: RW.Space.s4) {
            HStack(spacing: RW.Space.s3) {
                Image(systemName: "applewatch").font(.title2).foregroundStyle(RW.Palette.lake)
                    .frame(width: 44, height: 44).background(RW.Palette.lakeSoft, in: .circle)
                    .accessibilityHidden(true)
                Text(viewModel.headline).font(.headline)
                Spacer(minLength: 0)
            }
            VStack(spacing: 0) {
                WatchPairingStatusRow(title: String(localized: "Paired with iPhone"), ok: viewModel.status.isPaired)
                Divider().overlay(RW.Palette.separator)
                WatchPairingStatusRow(title: String(localized: "Rowmie app installed"), ok: viewModel.status.isAppInstalled)
                Divider().overlay(RW.Palette.separator)
                WatchPairingStatusRow(title: String(localized: "Watch in range"), ok: viewModel.status.isReachable)
            }
            if !viewModel.status.isPaired {
                WatchPairingNotice(icon: "exclamationmark.triangle.fill", title: String(localized: "No Apple Watch paired"),
                                   text: String(localized: "Pair the watch with the iPhone in the system Watch app and come back here."),
                                   tint: RW.Palette.caution, background: RW.Palette.cautionSoft)
            } else if !viewModel.status.isAppInstalled {
                WatchPairingNotice(icon: "arrow.down.app.fill", title: String(localized: "Install the app on the Watch"),
                                   text: String(localized: "In the Watch app on the iPhone, find Rowmie and tap Install."),
                                   tint: RW.Palette.info, background: RW.Palette.infoSoft)
            }
        }
        .rwCard()
    }

    private var instructions: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("How to open the app on the Watch").metricLabel().accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: RW.Space.s3) {
                WatchPairingStep(number: 1, text: String(localized: "Press the Digital Crown and open the Rowmie app."))
                WatchPairingStep(number: 2, text: String(localized: "Keep the app open: it shows “Waiting for iPhone”."))
                WatchPairingStep(number: 3, text: String(localized: "Start the Workout on the iPhone. The Watch sends HR on its own."))
            }
            .rwCard()
        }
    }

    // MARK: Permission

    private var permissionCard: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Heart rate").metricLabel().accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: RW.Space.s3) {
                HStack {
                    Text("HR permission").font(.body)
                    Spacer(minLength: 0)
                    Text(permissionText).font(.subheadline.weight(.semibold)).foregroundStyle(permissionTint)
                }
                .frame(minHeight: RW.Size.tap)
                .accessibilityElement(children: .combine)
                if viewModel.status.heartRatePermission == .denied {
                    Text("Without this permission the Watch cannot send HR during the Workout.")
                        .font(.footnote).foregroundStyle(RW.Palette.ink2)
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }
                    .buttonStyle(.bordered).tint(RW.Palette.accent)
                    .frame(minHeight: RW.Size.tap)
                }
            }
            .rwCard()
        }
    }

    private var permissionText: String {
        switch viewModel.status.heartRatePermission {
        case .granted: String(localized: "Granted")
        case .denied: String(localized: "Not granted")
        case .unknown: String(localized: "Not asked yet")
        }
    }
    private var permissionTint: Color {
        switch viewModel.status.heartRatePermission {
        case .granted: RW.Palette.positive
        case .denied: RW.Palette.danger
        case .unknown: RW.Palette.ink2
        }
    }

    // MARK: Test

    private var testSection: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Button {
                Task { await viewModel.testConnection() }
            } label: {
                HStack(spacing: RW.Space.s2) {
                    if viewModel.isTesting { ProgressView() }
                    Text(viewModel.isTesting ? String(localized: "Testing…") : String(localized: "Test connection")).font(.headline)
                }
                .frame(maxWidth: .infinity, minHeight: RW.Size.control)
            }
            .buttonStyle(.borderedProminent).tint(RW.Palette.accent)
            .foregroundStyle(RW.Palette.onAccent)
            .disabled(!viewModel.canTest)

            switch viewModel.status.testResult {
            case .success(let bpm):
                WatchPairingNotice(icon: "checkmark.circle.fill", title: String(localized: "Connection working"),
                                   text: String(localized: "HR received from the Watch: \(bpm) bpm."),
                                   tint: RW.Palette.positive, background: RW.Palette.positiveSoft)
            case .failure(let error):
                WatchPairingNotice(icon: "xmark.octagon.fill", title: error.title, text: error.message,
                                   tint: RW.Palette.danger, background: RW.Palette.dangerSoft)
            case nil:
                EmptyView()
            }
        }
    }
}

private struct WatchPairingStatusRow: View {
    let title: String
    let ok: Bool
    var body: some View {
        HStack {
            Text(title).font(.body)
            Spacer(minLength: 0)
            Image(systemName: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(ok ? RW.Palette.positive : RW.Palette.ink3)
                .accessibilityHidden(true)
        }
        .frame(minHeight: RW.Size.tap)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(ok ? String(localized: "yes") : String(localized: "no"))")
    }
}

private struct WatchPairingStep: View {
    let number: Int
    let text: String
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: RW.Space.s3) {
            Text("\(number)").font(.footnote.weight(.bold)).monospacedDigit()
                .foregroundStyle(RW.Palette.onAccent)
                .frame(width: 24, height: 24).background(RW.Palette.accent, in: .circle)
                .accessibilityHidden(true)
            Text(text).font(.body).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Step \(number): \(text)")
    }
}

private struct WatchPairingNotice: View {
    let icon: String
    let title: String
    let text: String
    let tint: Color
    let background: Color
    var body: some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: icon).foregroundStyle(tint).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(text).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(RW.Space.s3)
        .background(background, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview("Ready — dark") {
    NavigationStack { WatchPairingView(viewModel: .init(status: .mockReady)) }.preferredColorScheme(.dark)
}
#Preview("Ready — light") {
    NavigationStack { WatchPairingView(viewModel: .init(status: .mockReady)) }.preferredColorScheme(.light)
}
#Preview("Unreachable — dark") {
    NavigationStack { WatchPairingView(viewModel: .init(status: .mockUnreachable)) }.preferredColorScheme(.dark)
}
#Preview("No permission — light") {
    NavigationStack { WatchPairingView(viewModel: .init(status: .mockNoPermission)) }.preferredColorScheme(.light)
}
#Preview("Not paired — dark") {
    NavigationStack { WatchPairingView(viewModel: .init(status: .mockNotPaired)) }.preferredColorScheme(.dark)
}
#Preview("App not installed — light") {
    NavigationStack { WatchPairingView(viewModel: .init(status: .mockNoApp)) }.preferredColorScheme(.light)
}
