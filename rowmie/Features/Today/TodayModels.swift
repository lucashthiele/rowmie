import SwiftUI

// MARK: - Local models for the Today screen (Today prefix to avoid collisions)

enum TodayBlockKind {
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

struct TodayBlock: Identifiable {
    let id = UUID()
    let kind: TodayBlockKind
    let weight: Double
}

struct TodayTarget: Identifiable {
    let id = UUID()
    let name: String
    let value: String
}

struct TodaySession {
    let title: String
    let eyebrow: String
    let duration: String
    let distance: String
    let blocks: [TodayBlock]
    let targets: [TodayTarget]
    let isTest: Bool
}

enum TodayDayMarker { case none, done, partial, pending, test, skipped }

struct TodayWeekDay: Identifiable {
    let id = UUID()
    let letter: String
    let number: Int
    let marker: TodayDayMarker
    let isToday: Bool
}

struct TodaySuggestion {
    enum Tone { case caution, lake }
    let tone: Tone
    let icon: String
    let title: String
    let body: String
    let primary: String
    let secondary: String
}

struct TodayNextSession {
    let title: String
    let when: String
}

struct TodayPlanSummary {
    let name: String
    let weeks: Int
    let adherence: String
}

enum TodayState {
    case pending(TodaySession)
    case test(TodaySession)
    case rest(TodayNextSession)
    case done(TodaySession)
    case noPlan
    case planCompleted(TodayPlanSummary)
}

struct TodayContent {
    var dateText: String
    var state: TodayState
    var suggestion: TodaySuggestion?
    /// Workout left open at the last launch; the oldest banner, so it takes precedence over `suggestion`.
    var interrupted: InterruptedWorkoutInfo?
    var week: [TodayWeekDay]
    var adherence: String
    var showsWeek: Bool
}

// MARK: - Mock data

enum TodayMock {
    static let intervals = TodaySession(
        title: "Intervalos 4 × 1000 m",
        eyebrow: "Semana 3 de 8 · Construção",
        duration: "≈ 44 min", distance: "7.600 m",
        blocks: [
            TodayBlock(kind: .warmup, weight: 10),
            TodayBlock(kind: .work, weight: 4.2), TodayBlock(kind: .rest, weight: 3),
            TodayBlock(kind: .work, weight: 4.2), TodayBlock(kind: .rest, weight: 3),
            TodayBlock(kind: .work, weight: 4.2), TodayBlock(kind: .rest, weight: 3),
            TodayBlock(kind: .work, weight: 4.2),
            TodayBlock(kind: .cooldown, weight: 8),
        ],
        targets: [TodayTarget(name: "Pace", value: "2:06–2:08"),
                  TodayTarget(name: "Stroke rate", value: "24–26 spm")],
        isTest: false)

    static let test2000 = TodaySession(
        title: "Teste de 2000 m",
        eyebrow: "Semana 1 de 8 · Base",
        duration: "≈ 25 min", distance: "4.000 m",
        blocks: [TodayBlock(kind: .warmup, weight: 8), TodayBlock(kind: .work, weight: 9),
                 TodayBlock(kind: .cooldown, weight: 5)],
        targets: [TodayTarget(name: "Esforço", value: "máximo")],
        isTest: true)

    static let week: [TodayWeekDay] = [
        TodayWeekDay(letter: "S", number: 26, marker: .none, isToday: false),
        TodayWeekDay(letter: "T", number: 27, marker: .done, isToday: false),
        TodayWeekDay(letter: "Q", number: 28, marker: .none, isToday: false),
        TodayWeekDay(letter: "Q", number: 29, marker: .pending, isToday: false),
        TodayWeekDay(letter: "S", number: 30, marker: .none, isToday: false),
        TodayWeekDay(letter: "S", number: 31, marker: .pending, isToday: true),
        TodayWeekDay(letter: "D", number: 1, marker: .none, isToday: false),
    ]

    static let missed = TodaySuggestion(
        tone: .caution, icon: "calendar.badge.exclamationmark",
        title: "Você perdeu a Rodagem de quinta",
        body: "Domingo está livre nesta semana.",
        primary: "Mover para domingo", secondary: "Pular")

    static let missedTest = TodaySuggestion(
        tone: .caution, icon: "calendar.badge.exclamationmark",
        title: "Você perdeu a Sessão de teste",
        body: "Remarque para um dia livre desta semana.",
        primary: "Remarcar", secondary: "Pular")

    static let interrupted = TodaySuggestion(
        tone: .caution, icon: "pause.circle",
        title: "Seu último Treino foi interrompido",
        body: "Faltam 2 Blocos de trabalho para concluir a Sessão.",
        primary: "Retomar", secondary: "Encerrar")

    static let paceUpdate = TodaySuggestion(
        tone: .lake, icon: "stopwatch",
        title: "Novo Pace de referência: 2:04",
        body: "Seu teste de 2000 m foi mais rápido que o anterior (2:08).",
        primary: "Atualizar Plano", secondary: "Manter")

    static let pending = TodayContent(
        dateText: "sábado, 31 de outubro", state: .pending(intervals),
        suggestion: missed, interrupted: .mock, week: week, adherence: "1 de 3 realizadas", showsWeek: true)
    static let test = TodayContent(
        dateText: "sábado, 31 de outubro", state: .test(test2000),
        suggestion: nil, interrupted: nil, week: week, adherence: "0 de 1 realizadas", showsWeek: true)
    static let rest = TodayContent(
        dateText: "domingo, 1 de novembro",
        state: .rest(TodayNextSession(title: "Rodagem 30 min", when: "terça, 3 de novembro")),
        suggestion: nil, interrupted: nil, week: week, adherence: "2 de 3 realizadas", showsWeek: true)
    static let done = TodayContent(
        dateText: "sábado, 31 de outubro", state: .done(intervals),
        suggestion: nil, interrupted: nil, week: week, adherence: "2 de 3 realizadas", showsWeek: true)
    static let noPlan = TodayContent(
        dateText: "sábado, 31 de outubro", state: .noPlan,
        suggestion: nil, interrupted: nil, week: [], adherence: "", showsWeek: false)
    static let completed = TodayContent(
        dateText: "sábado, 31 de outubro",
        state: .planCompleted(TodayPlanSummary(name: "Primeiros 2000 m", weeks: 8, adherence: "21 de 24 realizadas")),
        suggestion: nil, interrupted: nil, week: [], adherence: "", showsWeek: false)
}
