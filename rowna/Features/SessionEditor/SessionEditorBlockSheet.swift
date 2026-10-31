import SwiftUI

private enum TargetKind: String, CaseIterable, Identifiable {
    case noTarget = "Nenhum", pace = "Pace", stroke = "Stroke rate", heartRateZone = "Zona de FC"
    var id: String { rawValue }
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
                Section("Tipo") {
                    Picker("Tipo do Bloco", selection: $block.kind) {
                        ForEach(SessionEditorKind.allCases) { Text($0.name).tag($0) }
                    }.pickerStyle(.menu)
                }
                Section("Duração") {
                    Picker("Medida", selection: $byTime) {
                        Text("Distância").tag(false); Text("Tempo").tag(true)
                    }.pickerStyle(.segmented)
                    if byTime { Stepper("\(minutes) min", value: $minutes, in: 1...120) }
                    else { Stepper("\(meters) m", value: $meters, in: 100...10000, step: 100) }
                }
                .disabled(targetsFrozen)
                Section {
                    Picker("Alvo", selection: $targetKind) {
                        ForEach(TargetKind.allCases) { Text($0.rawValue).tag($0) }
                    }
                    switch targetKind {
                    case .noTarget: EmptyView()
                    case .pace:
                        Stepper(value: $paceFrom, in: -20...30, step: 0.5) { Text("De \(SessionEditorFormat.offset(paceFrom)) s") }
                        Stepper(value: $paceTo, in: -20...30, step: 0.5) { Text("Até \(SessionEditorFormat.offset(paceTo)) s") }
                        let a = SessionEditorTarget.pace(from: min(paceFrom, paceTo), to: max(paceFrom, paceTo))
                        LabeledContent(SessionEditorFormat.target(a, reference: reference), value: SessionEditorFormat.targetRelative(a) ?? "")
                            .font(.subheadline).monospacedDigit()
                    case .stroke:
                        Stepper("De \(rateFrom) spm", value: $rateFrom, in: 12...48)
                        Stepper("Até \(rateTo) spm", value: $rateTo, in: 12...48)
                    case .heartRateZone:
                        Picker("Zona", selection: $heartRateZone) { ForEach(1...5, id: \.self) { Text("Zona \($0)").tag($0) } }
                    }
                } header: { Text("Alvo (opcional)") } footer: {
                    if targetsFrozen { Text("Sessão realizada: os Alvos ficam congelados.") }
                }
                .disabled(targetsFrozen)
                Section("Texto livre") {
                    TextField("Ex.: resistência 5", text: $block.text, axis: .vertical).lineLimit(1...4)
                }
            }
            .scrollContentBackground(.hidden)
            .background(RW.Palette.bg)
            .navigationTitle("Bloco").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar", action: onCancel) }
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
