import SwiftUI
import AVFoundation

struct VoiceCuesView: View {
    @State private var state: VoiceCuesState
    @State private var speaking = false
    var onChange: (VoiceCuesState) -> Void
    var onPlaySample: (() -> Void)?
    @State private var synthesizer = AVSpeechSynthesizer()

    init(state: VoiceCuesState = VoiceCuesMock.on,
         onChange: @escaping (VoiceCuesState) -> Void = { _ in },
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
        .navigationTitle("Voice Cues")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: state) { _, new in onChange(new) }
        .animation(.default, value: state.periodicSummary)
    }

    private var masterSection: some View {
        Section {
            Toggle(isOn: $state.enabled) {
                VStack(alignment: .leading, spacing: RW.Space.s1) {
                    Text("Voice Cues").font(.body)
                    Text("The app speaks during the Workout, so you do not need to look at the screen.")
                        .font(.footnote).foregroundStyle(RW.Palette.ink2)
                }
            }
            .frame(minHeight: RW.Size.tap)
            .listRowBackground(RW.Palette.surface)
        }
    }

    private var typesSection: some View {
        Section {
            typeToggle(String(localized: "Block change"), String(localized: "Announces the next Block and its Target."), $state.blockChange)
            typeToggle(String(localized: "Countdown"), String(localized: "Counts down the last seconds of the Block."), $state.countdown)
            typeToggle(String(localized: "Off Target"), String(localized: "Alerts you after 10 s outside the range."), $state.targetDeviation)
            typeToggle(String(localized: "Periodic summary"), String(localized: "Distance, time and average pace."), $state.periodicSummary)
            if state.periodicSummary {
                Picker("Summary interval", selection: $state.summaryInterval) {
                    ForEach(VoiceCuesSummaryInterval.allCases) { Text($0.label).tag($0) }
                }
                .frame(minHeight: RW.Size.tap)
                .listRowBackground(RW.Palette.surface)
            }
        } header: { Text("Cue types") } footer: {
            if !state.enabled {
                Label("Voice Cues are off. Turn them on above to choose the types.",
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
                    .accessibilityLabel("Voice volume relative to music")
                    .accessibilityValue("\(Int(state.volume * 100)) percent")
                Image(systemName: "waveform").foregroundStyle(RW.Palette.ink2).accessibilityHidden(true)
            }
            .frame(minHeight: RW.Size.tap)
            .listRowBackground(RW.Palette.surface)
        } header: { Text("Volume relative to music") } footer: {
            Text("Further right, the voice is louder than the music.")
                .font(.footnote).foregroundStyle(RW.Palette.ink2)
        }
        .disabled(!state.enabled)
    }

    private var sampleSection: some View {
        Section {
            Button(action: playSample) {
                Label(speaking ? String(localized: "Speaking…") : String(localized: "Play sample"),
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
        let sample = VoiceCuesSpeech.sample()
        let u = AVSpeechUtterance(string: sample.text)
        u.voice = AVSpeechSynthesisVoice(language: sample.voice)
        u.volume = Float(max(0.3, state.volume))
        speaking = true
        synthesizer.speak(u)
        Task { try? await Task.sleep(for: .seconds(4)); speaking = false }
    }
}

#Preview("Dark") {
    NavigationStack { VoiceCuesView(state: VoiceCuesMock.summary) }.preferredColorScheme(.dark)
}
#Preview("Light") {
    NavigationStack { VoiceCuesView() }.preferredColorScheme(.light)
}
#Preview("Off") {
    NavigationStack { VoiceCuesView(state: VoiceCuesMock.off) }.preferredColorScheme(.dark)
}
