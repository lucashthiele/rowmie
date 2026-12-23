import SwiftUI

/// Screen 4. Workout — always dark; the caller applies `.preferredColorScheme(.dark)` on the fullScreenCover.
struct WorkoutView: View {
    @State var model: WorkoutViewModel
    @State private var endProgress = false

    init(model: WorkoutViewModel) { _model = State(initialValue: model) }

    var body: some View {
        ZStack(alignment: .bottom) {
            RW.Palette.bg.ignoresSafeArea()
            ScrollView {
                VStack(spacing: RW.Space.s4) {
                    topBar
                    if model.isFree { freeContent } else { structuredContent }
                    Spacer(minLength: 96)
                }
                .padding(.horizontal, RW.Space.s4)
            }
            .scrollBounceBehavior(.basedOnSize)
            controls
            if model.phase == .manualPause { pausedOverlay }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(5))
                model.captureSample()
            }
        }
        .confirmationDialog("End the Workout?", isPresented: $model.showEndConfirm, titleVisibility: .visible) {
            Button("End Workout", role: .destructive) { model.end() }
            Button("Continue", role: .cancel) {}
        } message: {
            Text("What you did is saved. The work Blocks you finished decide whether the Session was Completed or Partial.")
        }
    }

    // MARK: Top bar
    private var topBar: some View {
        VStack(spacing: RW.Space.s2) {
            HStack {
                WorkoutConnectionPill(name: String(localized: "Rower"), symbol: "figure.rower", ok: model.phase != .rowerLost,
                                     detail: model.phase == .rowerLost ? String(localized: "tap to reconnect") : nil,
                                     action: model.phase == .rowerLost ? { model.reconnectRower() } : nil)
                WorkoutConnectionPill(name: String(localized: "Watch"), symbol: "applewatch", ok: model.watch == .connected)
                Spacer(minLength: 0)
                Text(WorkoutFormat.clock(model.elapsed)).font(.headline).monospacedDigit()
                    .accessibilityLabel("Total time \(WorkoutFormat.clock(model.elapsed))")
            }
            if model.phase == .autoPause {
                WorkoutBanner(symbol: "pause.circle", text: String(localized: "Auto-pause · resumes on the next stroke"),
                             tint: RW.Palette.caution, soft: RW.Palette.cautionSoft)
            }
            if model.phase == .rowerLost {
                WorkoutBanner(symbol: "wifi.exclamationmark", text: String(localized: "Rower disconnected · Workout paused, distance kept"),
                             tint: RW.Palette.danger, soft: RW.Palette.dangerSoft)
            }
        }
    }

    // MARK: Workout with Blocks
    @ViewBuilder private var structuredContent: some View {
        if let block = model.current {
            VStack(spacing: RW.Space.s3) {
                HStack {
                    Text(blockTitle(block)).metricLabel().foregroundStyle(block.kind.color)
                    Spacer()
                    Text("Block \(model.currentIndex + 1) of \(model.blocks.count)").font(.footnote).foregroundStyle(RW.Palette.ink2)
                }
                WorkoutProfile(blocks: model.blocks, currentIndex: model.currentIndex)
            }
            switch block.kind {
            case .rest: restHero
            case .work: paceHero(block)
            case .warmup, .cooldown: paceHero(block)
            }
            blockMetrics(block)
            if let next = model.next {
                HStack {
                    Text("Up next").font(.subheadline).foregroundStyle(RW.Palette.ink2)
                    Spacer()
                    Text("**\(next.kind.title)** · \(WorkoutFormat.clock(Double(next.seconds)))").font(.subheadline)
                }
                .padding(.horizontal, RW.Space.s1)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func blockTitle(_ b: WorkoutBlock) -> String {
        guard let r = model.repetition, b.kind == .work || b.kind == .rest else { return b.kind.title }
        return String(localized: "\(b.kind.title) · \(r.index) of \(r.total)")
    }

    private func paceHero(_ block: WorkoutBlock) -> some View {
        VStack(spacing: RW.Space.s2) {
            Text("Pace /500 m").metricLabel()
            Text(WorkoutFormat.pace(model.pace)).metricHero()
                .lineLimit(1).minimumScaleFactor(0.5)
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .accessibilityLabel("Pace \(WorkoutFormat.pace(model.pace))")
            if let target = model.target {
                if let state = model.paceState { WorkoutTargetState(state: state, target: target) }
                WorkoutPaceIndicator(pace: model.pace, target: target)
            }
        }
        .padding(.top, RW.Space.s2)
    }

    private var restHero: some View {
        VStack(spacing: RW.Space.s2) {
            Text("Rest").metricLabel()
            Text(WorkoutFormat.clock(model.restCountdown)).metricHero()
                .lineLimit(1).minimumScaleFactor(0.5)
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .accessibilityLabel("\(WorkoutFormat.clock(model.restCountdown)) left")
            Label("Auto-pause off", systemImage: "pause.slash")
                .font(.footnote).foregroundStyle(RW.Palette.ink2)
        }
        .padding(.top, RW.Space.s2)
    }

    @ViewBuilder private func blockMetrics(_ block: WorkoutBlock) -> some View {
        let hrEmphasis = block.kind == .warmup || block.kind == .cooldown
        VStack(spacing: RW.Space.s3) {
            if block.kind != .rest {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading) {
                        Text("Remaining").metricLabel()
                        HStack(alignment: .firstTextBaseline, spacing: RW.Space.s1) {
                            Text(model.remainingMeters.map(String.init) ?? "—").metricXL()
                            if model.remainingMeters != nil { Text("m").foregroundStyle(RW.Palette.ink2) }
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("Block").metricLabel()
                        Text(WorkoutFormat.clock(model.blockSeconds)).metricLG()
                    }
                }
                .rwCard()
                .accessibilityElement(children: .combine)
            }
            let hr = WorkoutMetricTile(label: String(localized: "HR"), value: model.effectiveHeartRate.map(String.init), unit: "bpm",
                                      footnote: model.watch == .lost ? String(localized: "Watch disconnected") : nil) {
                WorkoutHRZoneBar(zone: model.effectiveZone, dimmed: model.watch == .lost, tall: hrEmphasis)
                    .padding(.top, RW.Space.s1)
            }
            if block.kind == .rest || hrEmphasis {
                hr
            } else {
                HStack(alignment: .top, spacing: RW.Space.s3) {
                    WorkoutMetricTile(label: String(localized: "Stroke rate"), value: model.strokeRate.map(String.init), unit: "spm",
                                     footnote: model.strokeTarget.map { String(localized: "target \($0.lowerBound)–\($0.upperBound)") })
                    hr
                }
            }
        }
    }

    // MARK: Free Workout
    private var freeContent: some View {
        VStack(spacing: RW.Space.s4) {
            VStack(spacing: RW.Space.s2) {
                Text("Pace /500 m").metricLabel()
                Text(WorkoutFormat.pace(model.pace)).metricHero()
                    .lineLimit(1).minimumScaleFactor(0.5)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            }
            .padding(.top, RW.Space.s2)
            .accessibilityElement(children: .combine)
            HStack(alignment: .top, spacing: RW.Space.s3) {
                WorkoutMetricTile(label: String(localized: "Distance"), value: model.distance.map(String.init), unit: "m")
                WorkoutMetricTile(label: String(localized: "Time"), value: WorkoutFormat.clock(model.elapsed))
            }
            HStack(alignment: .top, spacing: RW.Space.s3) {
                WorkoutMetricTile(label: String(localized: "Stroke rate"), value: model.strokeRate.map(String.init), unit: "spm")
                WorkoutMetricTile(label: String(localized: "HR"), value: model.effectiveHeartRate.map(String.init), unit: "bpm") {
                    WorkoutHRZoneBar(zone: model.effectiveZone, dimmed: model.watch == .lost).padding(.top, RW.Space.s1)
                }
            }
        }
    }

    // MARK: Controls
    @ViewBuilder private var controls: some View {
        if model.phase != .manualPause {
            HStack(spacing: RW.Space.s3) {
                if model.isFree {
                    EndHoldButton(progress: $endProgress) { model.showEndConfirm = true }
                    pauseButton
                } else {
                    Button { } label: { Image(systemName: "speaker.wave.2.fill").frame(minHeight: RW.Size.control) }
                        .buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.extraLarge)
                        .accessibilityLabel("Voice Cues")
                    pauseButton
                }
            }
            .padding(.horizontal, RW.Space.s4).padding(.bottom, RW.Space.s2)
        }
    }

    private var pauseButton: some View {
        Button { model.togglePause() } label: {
            Label("Pause", systemImage: "pause.fill").frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent).buttonBorderShape(.capsule).controlSize(.extraLarge)
        .shadow(color: .black.opacity(0.45), radius: 16, y: 6)
    }

    private var pausedOverlay: some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()
            VStack(spacing: RW.Space.s4) {
                Image(systemName: "pause.circle.fill").font(.largeTitle).foregroundStyle(RW.Palette.ink2).accessibilityHidden(true)
                Text("Paused").font(.title.bold())
                Button { model.togglePause() } label: { Label("Resume", systemImage: "play.fill").frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedProminent).buttonBorderShape(.capsule).controlSize(.extraLarge)
                EndHoldButton(progress: $endProgress) { model.showEndConfirm = true }
            }
            .padding(RW.Space.s6)
            .frame(maxWidth: 420)
        }
        .accessibilityAddTraits(.isModal)
    }
}

/// "End": 1 s long press (VoiceOver: direct action).
private struct EndHoldButton: View {
    @Binding var progress: Bool
    let onConfirm: () -> Void
    @State private var pressing = false

    var body: some View {
        Label("Hold to end", systemImage: "stop.fill")
            .font(.headline).foregroundStyle(RW.Palette.danger)
            .frame(maxWidth: .infinity, minHeight: RW.Size.control)
            .background(RW.Palette.dangerSoft, in: .capsule)
            .overlay(alignment: .leading) {
                GeometryReader { geo in
                    Capsule().fill(RW.Palette.danger.opacity(0.35))
                        .frame(width: pressing ? geo.size.width : 0)
                        .animation(pressing ? .linear(duration: 1) : .easeOut(duration: 0.2), value: pressing)
                }
            }
            .clipShape(.capsule)
            .contentShape(.capsule)
            .onLongPressGesture(minimumDuration: 1, perform: {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                onConfirm()
            }, onPressingChanged: { pressing = $0 })
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("End Workout")
            .accessibilityHint("Press and hold for one second")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { onConfirm() }
    }
}

// MARK: Previews
#Preview("Work · dark") { WorkoutView(model: .work).preferredColorScheme(.dark) }
#Preview("Work · light") { WorkoutView(model: .work).preferredColorScheme(.light) }
#Preview("Rest") { WorkoutView(model: .rest).preferredColorScheme(.dark) }
#Preview("Warmup") { WorkoutView(model: .warmup).preferredColorScheme(.dark) }
#Preview("No pace Target") { WorkoutView(model: .noPaceTarget).preferredColorScheme(.dark) }
#Preview("Free Workout") { WorkoutView(model: .free).preferredColorScheme(.dark) }
#Preview("Manual pause") { WorkoutView(model: .manualPause).preferredColorScheme(.dark) }
#Preview("Auto-pause") { WorkoutView(model: .autoPause).preferredColorScheme(.dark) }
#Preview("Rower disconnected") { WorkoutView(model: .rowerLost).preferredColorScheme(.dark) }
#Preview("Watch disconnected") { WorkoutView(model: .watchLost).preferredColorScheme(.dark) }
#Preview("Dynamic Type XXXL") { WorkoutView(model: .work).preferredColorScheme(.dark).dynamicTypeSize(.accessibility3) }
