import SwiftUI
import AVFoundation

struct AvisosVozView: View {
    @State private var state: AvisosVozState
    @State private var speaking = false
    var onChange: (AvisosVozState) -> Void
    var onPlaySample: (() -> Void)?
    @State private var synthesizer = AVSpeechSynthesizer()

    init(state: AvisosVozState = AvisosVozMock.on,
         onChange: @escaping (AvisosVozState) -> Void = { _ in },
         onPlaySample: (() -> Void)? = nil) {
        _state = State(initialValue: state)
        self.onChange = onChange
        self.onPlaySample = onPlaySample
    }

    var body: some View {
        List {
            masterSection
            typesSection
            volumeSection
            sampleSection
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(RW.Palette.bg)
        .navigationTitle("Avisos de voz")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: state) { _, new in onChange(new) }
        .animation(.default, value: state.periodicSummary)
    }

    private var masterSection: some View {
        Section {
            Toggle(isOn: $state.enabled) {
                VStack(alignment: .leading, spacing: RW.Space.s1) {
                    Text("Avisos de voz").font(.body)
                    Text("O app fala durante o Treino, sem precisar olhar a tela.")
                        .font(.footnote).foregroundStyle(RW.Palette.ink2)
                }
            }
            .frame(minHeight: RW.Size.tap)
            .listRowBackground(RW.Palette.surface)
        }
    }

    private var typesSection: some View {
        Section {
            typeToggle("Troca de Bloco", "Anuncia o próximo Bloco e o Alvo.", $state.blockChange)
            typeToggle("Contagem regressiva", "Conta os últimos segundos do Bloco.", $state.countdown)
            typeToggle("Desvio do Alvo", "Avisa após 10 s fora da faixa.", $state.targetDeviation)
            typeToggle("Resumo periódico", "Distância, tempo e Pace médio.", $state.periodicSummary)
            if state.periodicSummary {
                Picker("Intervalo do resumo", selection: $state.summaryInterval) {
                    ForEach(AvisosVozSummaryInterval.allCases) { Text($0.label).tag($0) }
                }
                .frame(minHeight: RW.Size.tap)
                .listRowBackground(RW.Palette.surface)
            }
        } header: { Text("Tipos de aviso") } footer: {
            if !state.enabled {
                Label("Os avisos estão desligados. Ligue acima para escolher os tipos.",
                      systemImage: "speaker.slash")
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
            }
        }
        .disabled(!state.enabled)
    }

    private func typeToggle(_ title: String, _ detail: String, _ binding: Binding<Bool>) -> some View {
        Toggle(isOn: binding) {
            VStack(alignment: .leading, spacing: RW.Space.s1) {
                Text(title).font(.body)
                Text(detail).font(.footnote).foregroundStyle(RW.Palette.ink2)
            }
        }
        .frame(minHeight: RW.Size.tap)
        .listRowBackground(RW.Palette.surface)
    }

    private var volumeSection: some View {
        Section {
            HStack(spacing: RW.Space.s3) {
                Image(systemName: "music.note").foregroundStyle(RW.Palette.ink2).accessibilityHidden(true)
                Slider(value: $state.volume, in: 0...1)
                    .accessibilityLabel("Volume da voz em relação à música")
                    .accessibilityValue("\(Int(state.volume * 100)) por cento")
                Image(systemName: "waveform").foregroundStyle(RW.Palette.ink2).accessibilityHidden(true)
            }
            .frame(minHeight: RW.Size.tap)
            .listRowBackground(RW.Palette.surface)
        } header: { Text("Volume em relação à música") } footer: {
            Text("Mais à direita, a voz fica mais alta que a música.")
                .font(.footnote).foregroundStyle(RW.Palette.ink2)
        }
        .disabled(!state.enabled)
    }

    private var sampleSection: some View {
        Section {
            Button(action: playSample) {
                Label(speaking ? "Falando…" : "Ouvir exemplo",
                      systemImage: speaking ? "speaker.wave.3.fill" : "play.circle.fill")
                    .frame(maxWidth: .infinity, minHeight: RW.Size.tap)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .disabled(!state.enabled || speaking)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
        }
    }

    private func playSample() {
        if let onPlaySample { onPlaySample(); return }
        let u = AVSpeechUtterance(string: "Próximo Bloco: quatro minutos no Alvo de dois minutos e cinco por quinhentos.")
        u.voice = AVSpeechSynthesisVoice(language: "pt-BR")
        u.volume = Float(max(0.3, state.volume))
        speaking = true
        synthesizer.speak(u)
        Task { try? await Task.sleep(for: .seconds(4)); speaking = false }
    }
}

#Preview("Escuro") {
    NavigationStack { AvisosVozView(state: AvisosVozMock.summary) }.preferredColorScheme(.dark)
}
#Preview("Claro") {
    NavigationStack { AvisosVozView() }.preferredColorScheme(.light)
}
#Preview("Desligado") {
    NavigationStack { AvisosVozView(state: AvisosVozMock.off) }.preferredColorScheme(.dark)
}
