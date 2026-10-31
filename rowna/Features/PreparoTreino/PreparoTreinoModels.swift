import SwiftUI

enum PreparoTreinoBlockKind {
    case warmup, work, rest, cooldown

    var color: Color {
        switch self {
        case .warmup: RW.Palette.blockWarmup
        case .work: RW.Palette.blockWork
        case .rest: RW.Palette.blockRest
        case .cooldown: RW.Palette.blockCooldown
        }
    }
    var intensity: CGFloat {
        switch self {
        case .warmup: 0.45
        case .work: 1.0
        case .rest: 0.22
        case .cooldown: 0.35
        }
    }
}

struct PreparoTreinoBlock: Identifiable {
    let id = UUID()
    let kind: PreparoTreinoBlockKind
    let seconds: Int
}

struct PreparoTreinoSession {
    let name: String
    let summary: String
    let instruction: String
    let blocks: [PreparoTreinoBlock]
    let accessibilityProfile: String

    static let mock = PreparoTreinoSession(
        name: "Intervalado 4×1000 m",
        summary: "4 × 1000 m · 44 min",
        instruction: "Remadora na resistência 6",
        blocks: [PreparoTreinoBlock(kind: .warmup, seconds: 600)]
            + (0..<4).flatMap { _ in
                [PreparoTreinoBlock(kind: .work, seconds: 255), PreparoTreinoBlock(kind: .rest, seconds: 180)]
            }
            + [PreparoTreinoBlock(kind: .cooldown, seconds: 480)],
        accessibilityProfile: "Aquecimento 10 min, 4 vezes 1000 m trabalho e 3 min descanso, desaquecimento 8 min"
    )
}

enum PreparoTreinoRowerState: Equatable {
    case searching, connecting, connected, notFound, inUse, disconnected
}

enum PreparoTreinoWatchState: Equatable {
    case connecting, connected(bpm: Int), disconnected, appNotOpen
}

@MainActor
@Observable
final class PreparoTreinoViewModel {
    /// nil = Treino livre.
    var session: PreparoTreinoSession?
    var rower: PreparoTreinoRowerState
    var watch: PreparoTreinoWatchState

    init(session: PreparoTreinoSession? = .mock,
         rower: PreparoTreinoRowerState = .searching,
         watch: PreparoTreinoWatchState = .connecting) {
        self.session = session
        self.rower = rower
        self.watch = watch
    }

    /// "Começar" exige a Remadora; o Watch é opcional.
    var canStart: Bool { rower == .connected }

    var watchIsOptionalNote: String? {
        if case .connected = watch { return nil }
        return "Sem o Apple Watch o Treino roda sem FC e sem Alvo de zona."
    }

    func reconnectRower() {
        rower = .searching
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            if rower == .searching { rower = .connected }
        }
    }

    func reconnectWatch() {
        watch = .connecting
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            if watch == .connecting { watch = .connected(bpm: 72) }
        }
    }
}
