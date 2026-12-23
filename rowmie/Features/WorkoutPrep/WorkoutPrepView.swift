import SwiftUI

/// Screen 3 — Workout Prep (sheet presented from Today/Session).
struct WorkoutPrepView: View {
    @State private var viewModel: WorkoutPrepViewModel
    private let onStart: () -> Void
    private let onCancel: () -> Void

    init(viewModel: WorkoutPrepViewModel,
         onStart: @escaping () -> Void = {}, onCancel: @escaping () -> Void = {}) {
        _viewModel = State(initialValue: viewModel)
        self.onStart = onStart
        self.onCancel = onCancel
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RW.Space.s6) {
                header
                connections
                notices
            }
            .padding(.horizontal, RW.Space.s4)
            .padding(.top, RW.Space.s6)
            .padding(.bottom, RW.Space.s4)
        }
        .background(RW.Palette.bg)
        .safeAreaInset(edge: .bottom) { footer }
        .animation(.default, value: viewModel.rower)
        .animation(.default, value: viewModel.watch)
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Workout Prep").metricLabel()
            Text(viewModel.session?.name ?? String(localized: "Free Workout"))
                .font(.title.bold())
                .foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            if let s = viewModel.session {
                Text(s.summary).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                WorkoutPrepProfile(blocks: s.blocks, label: s.accessibilityProfile)
                HStack(spacing: RW.Space.s2) {
                    Image(systemName: "dial.medium").accessibilityHidden(true)
                    Text(s.instruction)
                }
                .font(.callout.weight(.medium))
                .foregroundStyle(RW.Palette.ink)
                .accessibilityElement(children: .combine)
            } else {
                Text("No linked Session. Rowing and HR are recorded without a Target.")
                    .font(.subheadline).foregroundStyle(RW.Palette.ink2)
            }
        }
        .rwCard(RW.Radius.lg, padding: RW.Space.s5)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Connections

    private var connections: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Connections").metricLabel().accessibilityAddTraits(.isHeader)
            WorkoutPrepPill(device: String(localized: "Rower"), symbol: "figure.rower", kind: rowerKind,
                              detail: rowerDetail, action: viewModel.reconnectRower)
            WorkoutPrepPill(device: String(localized: "Apple Watch"), symbol: "applewatch", kind: watchKind,
                              detail: watchDetail, action: viewModel.reconnectWatch)
        }
    }

    private var rowerKind: WorkoutPrepPill.Kind {
        switch viewModel.rower {
        case .connected: .connected
        case .searching, .connecting: .connecting
        case .notFound, .inUse, .disconnected: .disconnected
        }
    }
    private var rowerDetail: String {
        switch viewModel.rower {
        case .connected: String(localized: "FTMS")
        case .searching: String(localized: "searching…")
        case .connecting: String(localized: "connecting…")
        case .notFound: String(localized: "not found · tap to reconnect")
        case .inUse: String(localized: "in use · tap to reconnect")
        case .disconnected: String(localized: "tap to reconnect")
        }
    }
    private var watchKind: WorkoutPrepPill.Kind {
        switch viewModel.watch {
        case .connected: .connected
        case .connecting: .connecting
        case .disconnected, .appNotOpen: .disconnected
        }
    }
    private var watchDetail: String {
        switch viewModel.watch {
        case .connected(let bpm): "\(bpm) bpm"
        case .connecting: String(localized: "connecting…")
        case .disconnected: String(localized: "tap to reconnect")
        case .appNotOpen: String(localized: "Rowmie closed · tap to reconnect")
        }
    }

    // MARK: Notices

    @ViewBuilder private var notices: some View {
        VStack(spacing: RW.Space.s3) {
            switch viewModel.rower {
            case .notFound:
                WorkoutPrepNotice(symbol: "magnifyingglass", tint: RW.Palette.caution, soft: RW.Palette.cautionSoft,
                                    title: String(localized: "Rower not found"),
                                    message: String(localized: "Turn on the machine and close other apps that use the Rower, such as Kinomap."))
            case .inUse:
                WorkoutPrepNotice(symbol: "exclamationmark.triangle", tint: RW.Palette.caution, soft: RW.Palette.cautionSoft,
                                    title: String(localized: "Rower in use by another app"),
                                    message: String(localized: "The Rower accepts one connection at a time. Close the other app, such as Kinomap, and tap to reconnect."))
            default: EmptyView()
            }
            if case .appNotOpen = viewModel.watch {
                WorkoutPrepNotice(symbol: "applewatch", tint: RW.Palette.info, soft: RW.Palette.infoSoft,
                                    title: String(localized: "Open Rowmie on the watch"),
                                    message: String(localized: "The Apple Watch only sends HR while the app is open."))
            }
            if let note = viewModel.watchIsOptionalNote {
                Label(note, systemImage: "info.circle")
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: Footer

    private var footer: some View {
        VStack(spacing: RW.Space.s2) {
            Button(action: onStart) {
                Text("Start workout").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.extraLarge)
            .buttonBorderShape(.capsule)
            .disabled(!viewModel.canStart)
            .accessibilityHint(viewModel.canStart ? "" : String(localized: "Connect the Rower to start"))

            Button(action: onCancel) {
                Text("Cancel").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(RW.Palette.ink)
            .controlSize(.extraLarge)
            .buttonBorderShape(.capsule)
        }
        .padding(.horizontal, RW.Space.s4)
        .padding(.vertical, RW.Space.s3)
        .background(.bar)
    }
}

#Preview("Dark · connected") {
    WorkoutPrepView(viewModel: .init(session: .mock, rower: .connected, watch: .connected(bpm: 72)))
        .preferredColorScheme(.dark)
}
#Preview("Light · searching") {
    WorkoutPrepView(viewModel: .init(session: .mock, rower: .searching, watch: .connecting))
        .preferredColorScheme(.light)
}
#Preview("Dark · Rower in use, Free Workout") {
    WorkoutPrepView(viewModel: .init(session: nil, rower: .inUse, watch: .appNotOpen))
        .preferredColorScheme(.dark)
}
#Preview("Light · not found, XXL") {
    WorkoutPrepView(viewModel: .init(session: .mock, rower: .notFound, watch: .disconnected))
        .preferredColorScheme(.light)
        .dynamicTypeSize(.accessibility3)
}
