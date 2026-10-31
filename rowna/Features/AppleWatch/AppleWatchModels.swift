import SwiftUI

/// Tela 25 — estados do app do Apple Watch (sensor de FC, ADR 0001).
enum AppleWatchState: Equatable {
    /// Aguardando o iPhone acionar a sessão de treino.
    case aguardando
    /// Sessão ativa, enviando FC ao iPhone. `bpm` nil = sensor ainda sem leitura.
    case enviando(bpm: Int?)
    /// Iphone/conexão perdida durante a sessão; FC guardada e reenviada ao reconectar.
    case semConexao(bpm: Int?)
    /// Sensor de FC sem permissão (HealthKit negado).
    case semPermissao
}

enum AppleWatchMock {
    static let estados: [AppleWatchState] = [
        .aguardando, .enviando(bpm: 148), .enviando(bpm: nil), .semConexao(bpm: 152), .semPermissao,
    ]
}

/// Tokens locais (sem UIKit) — espelham valores escuros de `RW.Palette`,
/// pois o target watchOS não compartilha `rowna/Shared/RWTheme.swift` (usa UIKit).
enum AppleWatchTheme {
    static let bg = Color(red: 0x0a / 255, green: 0x0d / 255, blue: 0x0f / 255)
    static let surface = Color(red: 0x15 / 255, green: 0x19 / 255, blue: 0x1c / 255)
    static let ink = Color(red: 0xf2 / 255, green: 0xf0 / 255, blue: 0xeb / 255)
    static let ink2 = Color(red: 0xa7 / 255, green: 0xb0 / 255, blue: 0xb6 / 255)
    static let accent = Color(red: 1, green: 0x7a / 255, blue: 0x3d / 255)
    static let positive = Color(red: 0x45 / 255, green: 0xd3 / 255, blue: 0x9c / 255)
    static let caution = Color(red: 0xf5 / 255, green: 0xa5 / 255, blue: 0x24 / 255)
    static let danger = Color(red: 1, green: 0x6b / 255, blue: 0x5e / 255)
    static let s1 = 4.0, s2 = 8.0, s3 = 12.0
    static let radius = 16.0
}
