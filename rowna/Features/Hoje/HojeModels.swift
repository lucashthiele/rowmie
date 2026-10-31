import SwiftUI

// MARK: - Modelos locais da tela Hoje (prefixo Hoje para evitar colisão)

enum HojeBlockKind {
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

struct HojeBlock: Identifiable {
    let id = UUID()
    let kind: HojeBlockKind
    let weight: Double
}

struct HojeTarget: Identifiable {
    let id = UUID()
    let name: String
    let value: String
}

struct HojeSession {
    let title: String
    let eyebrow: String
    let duration: String
    let distance: String
    let blocks: [HojeBlock]
    let targets: [HojeTarget]
    let isTest: Bool
}

enum HojeDayMarker { case none, done, partial, pending, test, skipped }

struct HojeWeekDay: Identifiable {
    let id = UUID()
    let letter: String
    let number: Int
    let marker: HojeDayMarker
    let isToday: Bool
}

struct HojeSuggestion {
    enum Tone { case caution, lake }
    let tone: Tone
    let icon: String
    let title: String
    let body: String
    let primary: String
    let secondary: String
}

struct HojeNextSession {
    let title: String
    let when: String
}

struct HojePlanSummary {
    let name: String
    let weeks: Int
    let adherence: String
}

enum HojeState {
    case pending(HojeSession)
    case test(HojeSession)
    case rest(HojeNextSession)
    case done(HojeSession)
    case noPlan
    case planCompleted(HojePlanSummary)
}

struct HojeContent {
    var dateText: String
    var state: HojeState
    var suggestion: HojeSuggestion?
    var week: [HojeWeekDay]
    var adherence: String
    var showsWeek: Bool
}

// MARK: - Dados mock

enum HojeMock {
    static let intervals = HojeSession(
        title: "Intervalos 4 × 1000 m",
        eyebrow: "Semana 3 de 8 · Construção",
        duration: "≈ 44 min", distance: "7.600 m",
        blocks: [
            HojeBlock(kind: .warmup, weight: 10),
            HojeBlock(kind: .work, weight: 4.2), HojeBlock(kind: .rest, weight: 3),
            HojeBlock(kind: .work, weight: 4.2), HojeBlock(kind: .rest, weight: 3),
            HojeBlock(kind: .work, weight: 4.2), HojeBlock(kind: .rest, weight: 3),
            HojeBlock(kind: .work, weight: 4.2),
            HojeBlock(kind: .cooldown, weight: 8),
        ],
        targets: [HojeTarget(name: "Pace", value: "2:06–2:08"),
                  HojeTarget(name: "Stroke rate", value: "24–26 spm")],
        isTest: false)

    static let test2000 = HojeSession(
        title: "Teste de 2000 m",
        eyebrow: "Semana 1 de 8 · Base",
        duration: "≈ 25 min", distance: "4.000 m",
        blocks: [HojeBlock(kind: .warmup, weight: 8), HojeBlock(kind: .work, weight: 9),
                 HojeBlock(kind: .cooldown, weight: 5)],
        targets: [HojeTarget(name: "Esforço", value: "máximo")],
        isTest: true)

    static let week: [HojeWeekDay] = [
        HojeWeekDay(letter: "S", number: 26, marker: .none, isToday: false),
        HojeWeekDay(letter: "T", number: 27, marker: .done, isToday: false),
        HojeWeekDay(letter: "Q", number: 28, marker: .none, isToday: false),
        HojeWeekDay(letter: "Q", number: 29, marker: .pending, isToday: false),
        HojeWeekDay(letter: "S", number: 30, marker: .none, isToday: false),
        HojeWeekDay(letter: "S", number: 31, marker: .pending, isToday: true),
        HojeWeekDay(letter: "D", number: 1, marker: .none, isToday: false),
    ]

    static let missed = HojeSuggestion(
        tone: .caution, icon: "calendar.badge.exclamationmark",
        title: "Você perdeu a Rodagem de quinta",
        body: "Domingo está livre nesta semana.",
        primary: "Mover para domingo", secondary: "Pular")

    static let missedTest = HojeSuggestion(
        tone: .caution, icon: "calendar.badge.exclamationmark",
        title: "Você perdeu a Sessão de teste",
        body: "Remarque para um dia livre desta semana.",
        primary: "Remarcar", secondary: "Pular")

    static let interrupted = HojeSuggestion(
        tone: .caution, icon: "pause.circle",
        title: "Seu último Treino foi interrompido",
        body: "Faltam 2 Blocos de trabalho para concluir a Sessão.",
        primary: "Retomar", secondary: "Encerrar")

    static let paceUpdate = HojeSuggestion(
        tone: .lake, icon: "stopwatch",
        title: "Novo Pace de referência: 2:04",
        body: "Seu teste de 2000 m foi mais rápido que o anterior (2:08).",
        primary: "Atualizar Plano", secondary: "Manter")

    static let pending = HojeContent(
        dateText: "sábado, 31 de outubro", state: .pending(intervals),
        suggestion: missed, week: week, adherence: "1 de 3 realizadas", showsWeek: true)
    static let test = HojeContent(
        dateText: "sábado, 31 de outubro", state: .test(test2000),
        suggestion: nil, week: week, adherence: "0 de 1 realizadas", showsWeek: true)
    static let rest = HojeContent(
        dateText: "domingo, 1 de novembro",
        state: .rest(HojeNextSession(title: "Rodagem 30 min", when: "terça, 3 de novembro")),
        suggestion: nil, week: week, adherence: "2 de 3 realizadas", showsWeek: true)
    static let done = HojeContent(
        dateText: "sábado, 31 de outubro", state: .done(intervals),
        suggestion: nil, week: week, adherence: "2 de 3 realizadas", showsWeek: true)
    static let noPlan = HojeContent(
        dateText: "sábado, 31 de outubro", state: .noPlan,
        suggestion: nil, week: [], adherence: "", showsWeek: false)
    static let completed = HojeContent(
        dateText: "sábado, 31 de outubro",
        state: .planCompleted(HojePlanSummary(name: "Primeiros 2000 m", weeks: 8, adherence: "21 de 24 realizadas")),
        suggestion: nil, week: [], adherence: "", showsWeek: false)
}
