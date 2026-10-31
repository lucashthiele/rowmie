import SwiftUI

enum TreinoBlockKind {
    case warmup, work, rest, cooldown

    var title: String {
        switch self {
        case .warmup: "Aquecimento"
        case .work: "Trabalho"
        case .rest: "Descanso"
        case .cooldown: "Desaquecimento"
        }
    }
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

struct TreinoBlock: Identifiable {
    let id = UUID()
    let kind: TreinoBlockKind
    let seconds: Int
}

/// Faixa de Alvo (pace em segundos por 500 m).
struct TreinoPaceTarget {
    let fast: Double
    let slow: Double
}

enum TreinoPhase: Equatable {
    case running, manualPause, autoPause, rowerLost
}

enum TreinoWatch: Equatable { case connected, lost }

enum TreinoFormat {
    /// 127,3 → "2:07,3"; nil → "—".
    static func pace(_ s: Double?) -> String {
        guard let s, s > 0 else { return "—" }
        let tenths = Int((s * 10).rounded())
        return String(format: "%d:%02d,%d", tenths / 600, (tenths / 10) % 60, tenths % 10)
    }
    static func paceShort(_ s: Double) -> String {
        let t = Int(s.rounded())
        return String(format: "%d:%02d", t / 60, t % 60)
    }
    static func clock(_ s: Double?) -> String {
        guard let s, s >= 0 else { return "—" }
        let t = Int(s.rounded(.down))
        if t >= 3600 { return String(format: "%d:%02d:%02d", t / 3600, (t / 60) % 60, t % 60) }
        return String(format: "%d:%02d", t / 60, t % 60)
    }
}

@MainActor
@Observable
final class TreinoViewModel {
    // Sessão
    var sessionName: String? // nil = Treino livre
    var blocks: [TreinoBlock]
    var currentIndex: Int
    var repetition: (index: Int, total: Int)?

    // Leituras (nil = campo ausente → "—")
    var elapsed: Double
    var pace: Double?
    var target: TreinoPaceTarget?
    var strokeRate: Int?
    var strokeTarget: ClosedRange<Int>?
    var heartRate: Int?
    var zone: Int?
    var remainingMeters: Int?
    var blockSeconds: Double?     // tempo decorrido do Bloco
    var restCountdown: Double?    // regressiva do descanso
    var distance: Int?            // Treino livre

    var phase: TreinoPhase
    var watch: TreinoWatch
    var showEndConfirm = false

    init(sessionName: String? = "Intervalado 4×1000 m", blocks: [TreinoBlock] = TreinoViewModel.mockBlocks,
         currentIndex: Int = 3, repetition: (Int, Int)? = (2, 4), elapsed: Double = 1122,
         pace: Double? = 127.3, target: TreinoPaceTarget? = .init(fast: 126, slow: 128),
         strokeRate: Int? = 25, strokeTarget: ClosedRange<Int>? = 24...26, heartRate: Int? = 158, zone: Int? = 4,
         remainingMeters: Int? = 412, blockSeconds: Double? = 148, restCountdown: Double? = nil,
         distance: Int? = nil, phase: TreinoPhase = .running, watch: TreinoWatch = .connected) {
        self.sessionName = sessionName; self.blocks = blocks; self.currentIndex = currentIndex
        self.repetition = repetition.map { (index: $0.0, total: $0.1) }; self.elapsed = elapsed
        self.pace = pace; self.target = target; self.strokeRate = strokeRate; self.strokeTarget = strokeTarget
        self.heartRate = heartRate; self.zone = zone; self.remainingMeters = remainingMeters
        self.blockSeconds = blockSeconds; self.restCountdown = restCountdown; self.distance = distance
        self.phase = phase; self.watch = watch
    }

    nonisolated static let mockBlocks: [TreinoBlock] =
        [TreinoBlock(kind: .warmup, seconds: 600)]
        + (0..<4).flatMap { _ in [TreinoBlock(kind: .work, seconds: 255), TreinoBlock(kind: .rest, seconds: 180)] }.dropLast()
        + [TreinoBlock(kind: .cooldown, seconds: 480)]

    var isFree: Bool { sessionName == nil }
    var current: TreinoBlock? { blocks.indices.contains(currentIndex) ? blocks[currentIndex] : nil }
    var next: TreinoBlock? { blocks.indices.contains(currentIndex + 1) ? blocks[currentIndex + 1] : nil }
    var isPaused: Bool { phase != .running }
    var effectiveHeartRate: Int? { watch == .lost ? nil : heartRate }
    var effectiveZone: Int? { watch == .lost ? nil : zone }

    enum PaceState { case onTarget, slow, fast }
    var paceState: PaceState? {
        guard let pace, let target else { return nil }
        return pace < target.fast ? .fast : pace > target.slow ? .slow : .onTarget
    }

    func togglePause() { phase = phase == .manualPause ? .running : .manualPause }
    func reconnectRower() { phase = .autoPause; Task { try? await Task.sleep(for: .seconds(1.5)); if phase == .autoPause { phase = .running } } }
    func end() { phase = .manualPause }

    // MARK: Cenários (previews / mock)
    static var work: TreinoViewModel { .init() }
    static var rest: TreinoViewModel {
        .init(currentIndex: 4, repetition: (2, 4), pace: nil, target: nil, strokeRate: nil, strokeTarget: nil,
              heartRate: 141, zone: 3, remainingMeters: nil, blockSeconds: nil, restCountdown: 112)
    }
    static var warmup: TreinoViewModel {
        .init(currentIndex: 0, repetition: nil, elapsed: 312, pace: 141.0, target: nil, strokeRate: 20,
              strokeTarget: nil, heartRate: 128, zone: 2, remainingMeters: nil, blockSeconds: 312)
    }
    static var noPaceTarget: TreinoViewModel { .init(target: nil) }
    static var free: TreinoViewModel {
        .init(sessionName: nil, blocks: [], currentIndex: 0, repetition: nil, elapsed: 905, pace: 131.4,
              target: nil, strokeRate: 22, strokeTarget: nil, heartRate: 149, zone: 3, remainingMeters: nil,
              blockSeconds: nil, distance: 3180)
    }
    static var manualPause: TreinoViewModel { .init(phase: .manualPause) }
    static var autoPause: TreinoViewModel { .init(pace: nil, phase: .autoPause) }
    static var rowerLost: TreinoViewModel { .init(pace: nil, strokeRate: nil, phase: .rowerLost) }
    static var watchLost: TreinoViewModel { .init(heartRate: nil, zone: nil, watch: .lost) }
}
