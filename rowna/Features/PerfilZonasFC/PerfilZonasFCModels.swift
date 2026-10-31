import SwiftUI

/// Origem de um valor do perfil.
enum PerfilZonasFCSource: Equatable {
    case health, manual, missing
}

/// Estado da permissão do Apple Health.
enum PerfilZonasFCHealthStatus: Equatable {
    case authorized, denied, loading
}

/// Como a FC máxima é obtida.
enum PerfilZonasFCMaxMode: String, CaseIterable, Identifiable {
    case heartRate, age
    var id: String { rawValue }
    var title: String { self == .heartRate ? "FC máxima" : "Idade" }
}

struct PerfilZonasFCZone: Identifiable, Equatable {
    let n: Int
    let low: Int
    let high: Int
    var id: Int { n }

    var color: Color {
        switch n {
        case 1: RW.Palette.zone1
        case 2: RW.Palette.zone2
        case 3: RW.Palette.zone3
        case 4: RW.Palette.zone4
        default: RW.Palette.zone5
        }
    }
    var label: String {
        switch n {
        case 1: "Recuperação"
        case 2: "Aeróbica"
        case 3: "Ritmo"
        case 4: "Limiar"
        default: "Máximo"
        }
    }
    var range: String { "\(low)–\(high) bpm" }
}

/// Dados editáveis do perfil. Valores nil = não informado.
struct PerfilZonasFCProfile: Equatable {
    var restingHR: Int?
    var restingSource: PerfilZonasFCSource
    var maxHR: Int?
    var maxSource: PerfilZonasFCSource
    var age: Int?
    var weightKg: Double?
    var weightSource: PerfilZonasFCSource
    var maxMode: PerfilZonasFCMaxMode = .heartRate

    /// FC máxima efetiva: informada, ou estimada pela idade (220 − idade).
    var effectiveMaxHR: Int? {
        switch maxMode {
        case .heartRate: maxHR
        case .age: age.map { 220 - $0 }
        }
    }

    /// Erro de validação, se os valores não permitem calcular as Zonas de FC.
    var validationMessage: String? {
        guard let rest = restingHR, let max = effectiveMaxHR else {
            return "Informe a FC de repouso e a FC máxima (ou a idade) para calcular as Zonas de FC."
        }
        if !(30...120).contains(rest) { return "A FC de repouso deve ficar entre 30 e 120 bpm." }
        if !(120...230).contains(max) { return "A FC máxima deve ficar entre 120 e 230 bpm." }
        if max <= rest + 20 { return "A FC máxima precisa ser maior que a FC de repouso." }
        return nil
    }

    /// Zonas pela reserva de FC (Karvonen): 50–60 %, 60–70 %, 70–80 %, 80–90 %, 90–100 %.
    var zones: [PerfilZonasFCZone] {
        guard validationMessage == nil, let rest = restingHR, let max = effectiveMaxHR else { return [] }
        let reserve = Double(max - rest)
        func bpm(_ p: Double) -> Int { rest + Int((reserve * p).rounded()) }
        return (1...5).map { n in
            let lo = 0.4 + 0.1 * Double(n)
            return PerfilZonasFCZone(n: n, low: bpm(lo) + (n == 1 ? 0 : 1), high: bpm(lo + 0.1))
        }
    }
}

enum PerfilZonasFCState: Equatable {
    case ready(health: PerfilZonasFCHealthStatus, profile: PerfilZonasFCProfile)
}

enum PerfilZonasFCMock {
    static let health = PerfilZonasFCState.ready(health: .authorized, profile: PerfilZonasFCProfile(
        restingHR: 54, restingSource: .health, maxHR: 188, maxSource: .health,
        age: 34, weightKg: 72.4, weightSource: .health))
    static let manual = PerfilZonasFCState.ready(health: .authorized, profile: PerfilZonasFCProfile(
        restingHR: 52, restingSource: .manual, maxHR: 190, maxSource: .manual,
        age: 34, weightKg: 72.4, weightSource: .health))
    static let denied = PerfilZonasFCState.ready(health: .denied, profile: PerfilZonasFCProfile(
        restingHR: nil, restingSource: .missing, maxHR: nil, maxSource: .missing,
        age: nil, weightKg: nil, weightSource: .missing))
    static let loading = PerfilZonasFCState.ready(health: .loading, profile: PerfilZonasFCProfile(
        restingHR: nil, restingSource: .missing, maxHR: nil, maxSource: .missing,
        age: nil, weightKg: nil, weightSource: .missing))
}
