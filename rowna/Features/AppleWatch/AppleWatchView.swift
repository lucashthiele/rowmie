import SwiftUI

/// Screen 25 — Apple Watch app (sensor). Single screen: state, current heart rate and "Parar".
/// No Blocks, Targets or workout controls. Builds on iOS and watchOS (no UIKit).
struct AppleWatchView: View {
    var state: AppleWatchState = .sending(bpm: 148)
    var onStop: () -> Void = {}

    var body: some View {
        VStack(spacing: AppleWatchTheme.s2) {
            AppleWatchStatusLabel(state: state)
            AppleWatchHeartRate(state: state)
            Spacer(minLength: 0)
            if state.showsStop {
                Button(role: .destructive, action: onStop) {
                    Text("Parar").font(.headline).frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppleWatchTheme.danger)
                .accessibilityHint("Encerra o envio de FC ao iPhone")
            }
        }
        .padding(.horizontal, AppleWatchTheme.s2)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppleWatchTheme.bg)
    }
}

extension AppleWatchState {
    var title: String {
        switch self {
        case .waiting: "Aguardando o iPhone"
        case .sending: "Enviando FC"
        case .noConnection: "Sem conexão com o iPhone"
        case .noPermission: "Sem permissão de FC"
        }
    }
    var icon: String {
        switch self {
        case .waiting: "iphone.gen3.radiowaves.left.and.right"
        case .sending: "dot.radiowaves.up.forward"
        case .noConnection: "iphone.slash"
        case .noPermission: "heart.slash"
        }
    }
    var tint: Color {
        switch self {
        case .waiting: AppleWatchTheme.ink2
        case .sending: AppleWatchTheme.positive
        case .noConnection: AppleWatchTheme.caution
        case .noPermission: AppleWatchTheme.danger
        }
    }
    var bpm: Int? {
        switch self {
        case .sending(let b), .noConnection(let b): b
        default: nil
        }
    }
    /// Safety "Stop" only when a session is in progress.
    var showsStop: Bool {
        switch self {
        case .sending, .noConnection: true
        default: false
        }
    }
    var guidance: String? {
        switch self {
        case .waiting: "Inicie o treino no iPhone."
        case .noConnection: "A FC será reenviada ao reconectar."
        case .noPermission: "Permita a FC em Ajustes do iPhone."
        case .sending(let b): b == nil ? "Ajuste o relógio ao pulso." : nil
        }
    }
}

struct AppleWatchStatusLabel: View {
    let state: AppleWatchState
    var body: some View {
        Label(state.title, systemImage: state.icon)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(state.tint)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.8)
            .accessibilityLabel(state.title)
    }
}

struct AppleWatchHeartRate: View {
    let state: AppleWatchState
    @ScaledMetric(relativeTo: .largeTitle) private var size = 52.0

    var body: some View {
        VStack(spacing: AppleWatchTheme.s1) {
            HStack(alignment: .firstTextBaseline, spacing: AppleWatchTheme.s1) {
                Text(state.bpm.map(String.init) ?? "--")
                    .font(.system(size: size, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(state.bpm == nil ? AppleWatchTheme.ink2 : AppleWatchTheme.ink)
                    .minimumScaleFactor(0.6).lineLimit(1)
                Text("bpm").font(.footnote.weight(.semibold)).foregroundStyle(AppleWatchTheme.ink2)
            }
            if let text = state.guidance {
                Text(text).font(.caption2).foregroundStyle(AppleWatchTheme.ink2).multilineTextAlignment(.center)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state.bpm.map { "Frequência cardíaca, \($0) batimentos por minuto" } ?? "Frequência cardíaca indisponível")
    }
}

#Preview("Sending — dark") { AppleWatchView(state: .sending(bpm: 148)).preferredColorScheme(.dark) }
#Preview("Sending — light") { AppleWatchView(state: .sending(bpm: 148)).preferredColorScheme(.light) }
#Preview("Waiting — dark") { AppleWatchView(state: .waiting).preferredColorScheme(.dark) }
#Preview("No connection — light") { AppleWatchView(state: .noConnection(bpm: 152)).preferredColorScheme(.light) }
#Preview("No permission — dark") { AppleWatchView(state: .noPermission).preferredColorScheme(.dark) }
