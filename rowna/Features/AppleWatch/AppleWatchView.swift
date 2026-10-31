import SwiftUI

/// Tela 25 — App do Apple Watch (sensor). Uma tela: estado, FC atual e "Parar".
/// Sem Blocos, Alvos nem controles de treino. Compila no iOS e no watchOS (sem UIKit).
struct AppleWatchView: View {
    var state: AppleWatchState = .enviando(bpm: 148)
    var onParar: () -> Void = {}

    var body: some View {
        VStack(spacing: AppleWatchTheme.s2) {
            AppleWatchStatusLabel(state: state)
            AppleWatchHeartRate(state: state)
            Spacer(minLength: 0)
            if state.mostraParar {
                Button(role: .destructive, action: onParar) {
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
    var titulo: String {
        switch self {
        case .aguardando: "Aguardando o iPhone"
        case .enviando: "Enviando FC"
        case .semConexao: "Sem conexão com o iPhone"
        case .semPermissao: "Sem permissão de FC"
        }
    }
    var icone: String {
        switch self {
        case .aguardando: "iphone.gen3.radiowaves.left.and.right"
        case .enviando: "dot.radiowaves.up.forward"
        case .semConexao: "iphone.slash"
        case .semPermissao: "heart.slash"
        }
    }
    var cor: Color {
        switch self {
        case .aguardando: AppleWatchTheme.ink2
        case .enviando: AppleWatchTheme.positive
        case .semConexao: AppleWatchTheme.caution
        case .semPermissao: AppleWatchTheme.danger
        }
    }
    var bpm: Int? {
        switch self {
        case .enviando(let b), .semConexao(let b): b
        default: nil
        }
    }
    /// "Parar" de segurança só quando há sessão em andamento.
    var mostraParar: Bool {
        switch self {
        case .enviando, .semConexao: true
        default: false
        }
    }
    var orientacao: String? {
        switch self {
        case .aguardando: "Inicie o treino no iPhone."
        case .semConexao: "A FC será reenviada ao reconectar."
        case .semPermissao: "Permita a FC em Ajustes do iPhone."
        case .enviando(let b): b == nil ? "Ajuste o relógio ao pulso." : nil
        }
    }
}

struct AppleWatchStatusLabel: View {
    let state: AppleWatchState
    var body: some View {
        Label(state.titulo, systemImage: state.icone)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(state.cor)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.8)
            .accessibilityLabel(state.titulo)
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
            if let texto = state.orientacao {
                Text(texto).font(.caption2).foregroundStyle(AppleWatchTheme.ink2).multilineTextAlignment(.center)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state.bpm.map { "Frequência cardíaca, \($0) batimentos por minuto" } ?? "Frequência cardíaca indisponível")
    }
}

#Preview("Enviando — escuro") { AppleWatchView(state: .enviando(bpm: 148)).preferredColorScheme(.dark) }
#Preview("Enviando — claro") { AppleWatchView(state: .enviando(bpm: 148)).preferredColorScheme(.light) }
#Preview("Aguardando — escuro") { AppleWatchView(state: .aguardando).preferredColorScheme(.dark) }
#Preview("Sem conexão — claro") { AppleWatchView(state: .semConexao(bpm: 152)).preferredColorScheme(.light) }
#Preview("Sem permissão — escuro") { AppleWatchView(state: .semPermissao).preferredColorScheme(.dark) }
