import SwiftUI

/// Tela 4. Treino — sempre escuro; o chamador aplica `.preferredColorScheme(.dark)` no fullScreenCover.
struct TreinoView: View {
    @State var model: TreinoViewModel
    @State private var endProgress = false

    init(model: TreinoViewModel) { _model = State(initialValue: model) }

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
        .confirmationDialog("Encerrar o Treino?", isPresented: $model.showEndConfirm, titleVisibility: .visible) {
            Button("Encerrar Treino", role: .destructive) { model.end() }
            Button("Continuar", role: .cancel) {}
        } message: {
            Text("O que foi feito fica salvo. Os Blocos de trabalho concluídos definem se a Sessão foi Realizada ou Parcial.")
        }
    }

    // MARK: Topo
    private var topBar: some View {
        VStack(spacing: RW.Space.s2) {
            HStack {
                TreinoConnectionPill(name: "Remadora", symbol: "figure.rower", ok: model.phase != .rowerLost,
                                     detail: model.phase == .rowerLost ? "toque para reconectar" : nil,
                                     action: model.phase == .rowerLost ? { model.reconnectRower() } : nil)
                TreinoConnectionPill(name: "Watch", symbol: "applewatch", ok: model.watch == .connected)
                Spacer(minLength: 0)
                Text(TreinoFormat.clock(model.elapsed)).font(.headline).monospacedDigit()
                    .accessibilityLabel("Tempo total \(TreinoFormat.clock(model.elapsed))")
            }
            if model.phase == .autoPause {
                TreinoBanner(symbol: "pause.circle", text: "Pausa automática · retoma no próximo golpe",
                             tint: RW.Palette.caution, soft: RW.Palette.cautionSoft)
            }
            if model.phase == .rowerLost {
                TreinoBanner(symbol: "wifi.exclamationmark", text: "Remadora desconectada · Treino em pausa, distância preservada",
                             tint: RW.Palette.danger, soft: RW.Palette.dangerSoft)
            }
        }
    }

    // MARK: Treino com Blocos
    @ViewBuilder private var structuredContent: some View {
        if let block = model.current {
            VStack(spacing: RW.Space.s3) {
                HStack {
                    Text(blockTitle(block)).metricLabel().foregroundStyle(block.kind.color)
                    Spacer()
                    Text("Bloco \(model.currentIndex + 1) de \(model.blocks.count)").font(.footnote).foregroundStyle(RW.Palette.ink2)
                }
                TreinoProfile(blocks: model.blocks, currentIndex: model.currentIndex)
            }
            switch block.kind {
            case .rest: restHero
            case .work: paceHero(block)
            case .warmup, .cooldown: paceHero(block)
            }
            blockMetrics(block)
            if let next = model.next {
                HStack {
                    Text("A seguir").font(.subheadline).foregroundStyle(RW.Palette.ink2)
                    Spacer()
                    Text("**\(next.kind.title)** · \(TreinoFormat.clock(Double(next.seconds)))").font(.subheadline)
                }
                .padding(.horizontal, RW.Space.s1)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func blockTitle(_ b: TreinoBlock) -> String {
        guard let r = model.repetition, b.kind == .work || b.kind == .rest else { return b.kind.title }
        return "\(b.kind.title) · \(r.index) de \(r.total)"
    }

    private func paceHero(_ block: TreinoBlock) -> some View {
        VStack(spacing: RW.Space.s2) {
            Text("Pace /500 m").metricLabel()
            Text(TreinoFormat.pace(model.pace)).metricHero()
                .lineLimit(1).minimumScaleFactor(0.5)
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .accessibilityLabel("Pace \(TreinoFormat.pace(model.pace))")
            if let target = model.target {
                if let state = model.paceState { TreinoTargetState(state: state, target: target) }
                TreinoPaceIndicator(pace: model.pace, target: target)
            }
        }
        .padding(.top, RW.Space.s2)
    }

    private var restHero: some View {
        VStack(spacing: RW.Space.s2) {
            Text("Descanso").metricLabel()
            Text(TreinoFormat.clock(model.restCountdown)).metricHero()
                .lineLimit(1).minimumScaleFactor(0.5)
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .accessibilityLabel("Restam \(TreinoFormat.clock(model.restCountdown))")
            Label("Pausa automática desativada", systemImage: "pause.slash")
                .font(.footnote).foregroundStyle(RW.Palette.ink2)
        }
        .padding(.top, RW.Space.s2)
    }

    @ViewBuilder private func blockMetrics(_ block: TreinoBlock) -> some View {
        let hrEmphasis = block.kind == .warmup || block.kind == .cooldown
        VStack(spacing: RW.Space.s3) {
            if block.kind != .rest {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading) {
                        Text("Restante").metricLabel()
                        HStack(alignment: .firstTextBaseline, spacing: RW.Space.s1) {
                            Text(model.remainingMeters.map(String.init) ?? "—").metricXL()
                            if model.remainingMeters != nil { Text("m").foregroundStyle(RW.Palette.ink2) }
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("Bloco").metricLabel()
                        Text(TreinoFormat.clock(model.blockSeconds)).metricLG()
                    }
                }
                .rwCard()
                .accessibilityElement(children: .combine)
            }
            let hr = TreinoMetricTile(label: "FC", value: model.effectiveHeartRate.map(String.init), unit: "bpm",
                                      footnote: model.watch == .lost ? "Watch desconectado" : nil) {
                TreinoHRZoneBar(zone: model.effectiveZone, dimmed: model.watch == .lost, tall: hrEmphasis)
                    .padding(.top, RW.Space.s1)
            }
            if block.kind == .rest || hrEmphasis {
                hr
            } else {
                HStack(alignment: .top, spacing: RW.Space.s3) {
                    TreinoMetricTile(label: "Stroke rate", value: model.strokeRate.map(String.init), unit: "spm",
                                     footnote: model.strokeTarget.map { "alvo \($0.lowerBound)–\($0.upperBound)" })
                    hr
                }
            }
        }
    }

    // MARK: Treino livre
    private var freeContent: some View {
        VStack(spacing: RW.Space.s4) {
            VStack(spacing: RW.Space.s2) {
                Text("Pace /500 m").metricLabel()
                Text(TreinoFormat.pace(model.pace)).metricHero()
                    .lineLimit(1).minimumScaleFactor(0.5)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            }
            .padding(.top, RW.Space.s2)
            .accessibilityElement(children: .combine)
            HStack(alignment: .top, spacing: RW.Space.s3) {
                TreinoMetricTile(label: "Distância", value: model.distance.map(String.init), unit: "m")
                TreinoMetricTile(label: "Tempo", value: TreinoFormat.clock(model.elapsed))
            }
            HStack(alignment: .top, spacing: RW.Space.s3) {
                TreinoMetricTile(label: "Stroke rate", value: model.strokeRate.map(String.init), unit: "spm")
                TreinoMetricTile(label: "FC", value: model.effectiveHeartRate.map(String.init), unit: "bpm") {
                    TreinoHRZoneBar(zone: model.effectiveZone, dimmed: model.watch == .lost).padding(.top, RW.Space.s1)
                }
            }
        }
    }

    // MARK: Controles
    @ViewBuilder private var controls: some View {
        if model.phase != .manualPause {
            HStack(spacing: RW.Space.s3) {
                if model.isFree {
                    EndHoldButton(progress: $endProgress) { model.showEndConfirm = true }
                    pauseButton
                } else {
                    Button { } label: { Image(systemName: "speaker.wave.2.fill").frame(minHeight: RW.Size.control) }
                        .buttonStyle(.bordered).buttonBorderShape(.capsule).controlSize(.extraLarge)
                        .accessibilityLabel("Avisos de voz")
                    pauseButton
                }
            }
            .padding(.horizontal, RW.Space.s4).padding(.bottom, RW.Space.s2)
        }
    }

    private var pauseButton: some View {
        Button { model.togglePause() } label: {
            Label("Pausar", systemImage: "pause.fill").frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent).buttonBorderShape(.capsule).controlSize(.extraLarge)
        .shadow(color: .black.opacity(0.45), radius: 16, y: 6)
    }

    private var pausedOverlay: some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()
            VStack(spacing: RW.Space.s4) {
                Image(systemName: "pause.circle.fill").font(.largeTitle).foregroundStyle(RW.Palette.ink2).accessibilityHidden(true)
                Text("Pausado").font(.title.bold())
                Button { model.togglePause() } label: { Label("Retomar", systemImage: "play.fill").frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedProminent).buttonBorderShape(.capsule).controlSize(.extraLarge)
                EndHoldButton(progress: $endProgress) { model.showEndConfirm = true }
            }
            .padding(RW.Space.s6)
            .frame(maxWidth: 420)
        }
        .accessibilityAddTraits(.isModal)
    }
}

/// "Encerrar": pressão longa de 1 s (VoiceOver: ação direta).
private struct EndHoldButton: View {
    @Binding var progress: Bool
    let onConfirm: () -> Void
    @State private var pressing = false

    var body: some View {
        Label("Segure para encerrar", systemImage: "stop.fill")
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
            .accessibilityLabel("Encerrar Treino")
            .accessibilityHint("Pressione e segure por um segundo")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { onConfirm() }
    }
}

// MARK: Previews
#Preview("Trabalho · escuro") { TreinoView(model: .work).preferredColorScheme(.dark) }
#Preview("Trabalho · claro") { TreinoView(model: .work).preferredColorScheme(.light) }
#Preview("Descanso") { TreinoView(model: .rest).preferredColorScheme(.dark) }
#Preview("Aquecimento") { TreinoView(model: .warmup).preferredColorScheme(.dark) }
#Preview("Sem Alvo de pace") { TreinoView(model: .noPaceTarget).preferredColorScheme(.dark) }
#Preview("Treino livre") { TreinoView(model: .free).preferredColorScheme(.dark) }
#Preview("Pausa manual") { TreinoView(model: .manualPause).preferredColorScheme(.dark) }
#Preview("Pausa automática") { TreinoView(model: .autoPause).preferredColorScheme(.dark) }
#Preview("Remadora desconectada") { TreinoView(model: .rowerLost).preferredColorScheme(.dark) }
#Preview("Watch desconectado") { TreinoView(model: .watchLost).preferredColorScheme(.dark) }
#Preview("Dynamic Type XXXL") { TreinoView(model: .work).preferredColorScheme(.dark).dynamicTypeSize(.accessibility3) }
