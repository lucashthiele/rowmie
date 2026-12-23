import SwiftUI

private enum TargetKind: String, CaseIterable, Identifiable {
    case noTarget, pace, stroke, heartRateZone
    var id: String { rawValue }
    var title: String {
        switch self {
        case .noTarget: String(localized: "None")
        case .pace: String(localized: "Pace")
        case .stroke: String(localized: "Stroke rate")
        case .heartRateZone: String(localized: "HR Zone")
        }
    }
}

/// Block editor (sheet).
struct SessionEditorBlockSheet: View {
    @State var block: SessionEditorBlock
    let reference: Double
    let targetsFrozen: Bool
    let onConfirm: (SessionEditorBlock) -> Void
    let onCancel: () -> Void

    @State private var targetKind: TargetKind = .noTarget
    @State private var byTime = false
    @State private var minutes = 5
    @State private var meters = 1000
    @State private var paceFrom = 2.0
    @State private var paceTo = 4.0
    @State private var rateFrom = 24
    @State private var rateTo = 26
    @State private var heartRateZone = 2

    var body: some View {
        NavigationStack {
            Form {
                Section("Type") {
                    Picker("Block type", selection: $block.kind) {
                        ForEach(SessionEditorKind.allCases) { Text($0.name).tag($0) }
                    }.pickerStyle(.menu)
                }
                Section("Duration") {
                    Picker("Measure", selection: $byTime) {
                        Text("Distance").tag(false); Text("Time").tag(true)
                    }.pickerStyle(.segmented)
                    if byTime { Stepper("\(minutes) min", value: $minutes, in: 1...120) }
                    else { Stepper(SessionEditorDuration.distance(meters: meters).text, value: $meters, in: 100...10000, step: 100) }
                }
                .disabled(targetsFrozen)
                Section {
                    Picker("Target", selection: $targetKind) {
                        ForEach(TargetKind.allCases) { Text($0.title).tag($0) }
                    }
                    switch targetKind {
                    case .noTarget: EmptyView()
                    case .pace:
                        Stepper(value: $paceFrom, in: -20...30, step: 0.5) { Text("From \(SessionEditorFormat.offset(paceFrom)) s") }
                        Stepper(value: $paceTo, in: -20...30, step: 0.5) { Text("To \(SessionEditorFormat.offset(paceTo)) s") }
                        let a = SessionEditorTarget.pace(from: min(paceFrom, paceTo), to: max(paceFrom, paceTo))
                        LabeledContent(SessionEditorFormat.target(a, reference: reference), value: SessionEditorFormat.targetRelative(a) ?? "")
                            .font(.subheadline).monospacedDigit()
                    case .stroke:
                        Stepper("From \(rateFrom) spm", value: $rateFrom, in: 12...48)
                        Stepper("To \(rateTo) spm", value: $rateTo, in: 12...48)
                    case .heartRateZone:
                        Picker("Zone", selection: $heartRateZone) { ForEach(1...5, id: \.self) { Text("Zone \($0)").tag($0) } }
                    }
                } header: { Text("Target (optional)") } footer: {
                    if targetsFrozen { Text("Completed Session: the Targets are frozen.") }
                }
                .disabled(targetsFrozen)
                Section("Free text") {
                    TextField("E.g. resistance 5", text: $block.text, axis: .vertical).lineLimit(1...4)
                }
            }
            .scrollContentBackground(.hidden)
            .background(RW.Palette.bg)
            .navigationTitle("Block").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", action: onCancel) }
                ToolbarItem(placement: .confirmationAction) { Button("OK") { onConfirm(build()) } }
            }
            .onAppear(perform: load)
        }
        .presentationDetents([.large])
    }

    private func load() {
        switch block.duration {
        case .time(let s): byTime = true; minutes = max(1, s / 60)
        case .distance(let m): byTime = false; meters = m
        }
        switch block.target {
        case .pace(let d, let a)?: targetKind = .pace; paceFrom = d; paceTo = a
        case .strokeRate(let d, let a)?: targetKind = .stroke; rateFrom = d; rateTo = a
        case .heartRateZone(let z)?: targetKind = .heartRateZone; heartRateZone = z
        case nil: targetKind = .noTarget
        }
    }
    private func build() -> SessionEditorBlock {
        var b = block
        if !targetsFrozen {
            b.duration = byTime ? .time(seconds: minutes * 60) : .distance(meters: meters)
            b.target = switch targetKind {
            case .noTarget: nil
            case .pace: .pace(from: min(paceFrom, paceTo), to: max(paceFrom, paceTo))
            case .stroke: .strokeRate(from: min(rateFrom, rateTo), to: max(rateFrom, rateTo))
            case .heartRateZone: .heartRateZone(heartRateZone)
            }
        }
        return b
    }
}
