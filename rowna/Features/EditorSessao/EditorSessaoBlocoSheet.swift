import SwiftUI

private enum AlvoTipo: String, CaseIterable, Identifiable {
    case nenhum = "Nenhum", pace = "Pace", stroke = "Stroke rate", zona = "Zona de FC"
    var id: String { rawValue }
}

/// Editor de Bloco (sheet).
struct EditorSessaoBlocoSheet: View {
    @State var bloco: EditorSessaoBloco
    let referencia: Double
    let alvosCongelados: Bool
    let onConfirmar: (EditorSessaoBloco) -> Void
    let onCancelar: () -> Void

    @State private var alvoTipo: AlvoTipo = .nenhum
    @State private var porTempo = false
    @State private var minutos = 5
    @State private var metros = 1000
    @State private var paceDe = 2.0
    @State private var paceAte = 4.0
    @State private var srDe = 24
    @State private var srAte = 26
    @State private var zona = 2

    var body: some View {
        NavigationStack {
            Form {
                Section("Tipo") {
                    Picker("Tipo do Bloco", selection: $bloco.tipo) {
                        ForEach(EditorSessaoTipo.allCases) { Text($0.nome).tag($0) }
                    }.pickerStyle(.menu)
                }
                Section("Duração") {
                    Picker("Medida", selection: $porTempo) {
                        Text("Distância").tag(false); Text("Tempo").tag(true)
                    }.pickerStyle(.segmented)
                    if porTempo { Stepper("\(minutos) min", value: $minutos, in: 1...120) }
                    else { Stepper("\(metros) m", value: $metros, in: 100...10000, step: 100) }
                }
                .disabled(alvosCongelados)
                Section {
                    Picker("Alvo", selection: $alvoTipo) {
                        ForEach(AlvoTipo.allCases) { Text($0.rawValue).tag($0) }
                    }
                    switch alvoTipo {
                    case .nenhum: EmptyView()
                    case .pace:
                        Stepper(value: $paceDe, in: -20...30, step: 0.5) { Text("De \(EditorSessaoFormato.deslocamento(paceDe)) s") }
                        Stepper(value: $paceAte, in: -20...30, step: 0.5) { Text("Até \(EditorSessaoFormato.deslocamento(paceAte)) s") }
                        let a = EditorSessaoAlvo.pace(de: min(paceDe, paceAte), ate: max(paceDe, paceAte))
                        LabeledContent(EditorSessaoFormato.alvo(a, referencia: referencia), value: EditorSessaoFormato.alvoRelativo(a) ?? "")
                            .font(.subheadline).monospacedDigit()
                    case .stroke:
                        Stepper("De \(srDe) spm", value: $srDe, in: 12...48)
                        Stepper("Até \(srAte) spm", value: $srAte, in: 12...48)
                    case .zona:
                        Picker("Zona", selection: $zona) { ForEach(1...5, id: \.self) { Text("Zona \($0)").tag($0) } }
                    }
                } header: { Text("Alvo (opcional)") } footer: {
                    if alvosCongelados { Text("Sessão realizada: os Alvos ficam congelados.") }
                }
                .disabled(alvosCongelados)
                Section("Texto livre") {
                    TextField("Ex.: resistência 5", text: $bloco.texto, axis: .vertical).lineLimit(1...4)
                }
            }
            .scrollContentBackground(.hidden)
            .background(RW.Palette.bg)
            .navigationTitle("Bloco").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar", action: onCancelar) }
                ToolbarItem(placement: .confirmationAction) { Button("OK") { onConfirmar(montar()) } }
            }
            .onAppear(perform: carregar)
        }
        .presentationDetents([.large])
    }

    private func carregar() {
        switch bloco.duracao {
        case .tempo(let s): porTempo = true; minutos = max(1, s / 60)
        case .distancia(let m): porTempo = false; metros = m
        }
        switch bloco.alvo {
        case .pace(let d, let a)?: alvoTipo = .pace; paceDe = d; paceAte = a
        case .strokeRate(let d, let a)?: alvoTipo = .stroke; srDe = d; srAte = a
        case .zonaFC(let z)?: alvoTipo = .zona; zona = z
        case nil: alvoTipo = .nenhum
        }
    }
    private func montar() -> EditorSessaoBloco {
        var b = bloco
        if !alvosCongelados {
            b.duracao = porTempo ? .tempo(segundos: minutos * 60) : .distancia(metros: metros)
            b.alvo = switch alvoTipo {
            case .nenhum: nil
            case .pace: .pace(de: min(paceDe, paceAte), ate: max(paceDe, paceAte))
            case .stroke: .strokeRate(de: min(srDe, srAte), ate: max(srDe, srAte))
            case .zona: .zonaFC(zona)
            }
        }
        return b
    }
}
