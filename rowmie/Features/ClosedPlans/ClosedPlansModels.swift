import Foundation
import SwiftUI

enum ClosedPlansReason: String, Codable {
    case completed, closed
    var label: String { self == .completed ? String(localized: "Finished") : String(localized: "Ended") }
    var symbol: String { self == .completed ? "checkmark.circle" : "xmark.circle" }
    var fg: Color { self == .completed ? RW.Palette.positive : RW.Palette.ink2 }
    var bg: Color { self == .completed ? RW.Palette.positiveSoft : RW.Palette.surface2 }
}

enum ClosedPlansSessionStatus: String, Codable {
    case completed, partial, skipped
    var label: String {
        switch self { case .completed: String(localized: "Completed"); case .partial: String(localized: "Partial"); case .skipped: String(localized: "Skipped") }
    }
    var symbol: String {
        switch self { case .completed: "checkmark"; case .partial: "circle.lefthalf.filled"; case .skipped: "minus" }
    }
    var fg: Color {
        switch self { case .completed: RW.Palette.positive; case .partial: RW.Palette.caution; case .skipped: RW.Palette.ink3 }
    }
    var bg: Color {
        switch self { case .completed: RW.Palette.positiveSoft; case .partial: RW.Palette.cautionSoft; case .skipped: RW.Palette.surface2 }
    }
}

struct ClosedPlansSession: Identifiable, Codable {
    var id = UUID()
    let name: String
    let date: Date
    let status: ClosedPlansSessionStatus
}

struct ClosedPlansWeek: Identifiable, Codable {
    let id: Int
    let sessions: [ClosedPlansSession]
    var title: String { String(localized: "Week \(id)") }
}

struct ClosedPlansPlan: Identifiable, Codable {
    var id = UUID()
    let name: String
    let start: Date
    let end: Date
    /// 0...1 — Sessions completed, partial or skipped.
    let adherence: Double
    let reason: ClosedPlansReason
    let weeks: [ClosedPlansWeek]
    var percent: Int { Int((adherence * 100).rounded()) }
}

enum ClosedPlansState {
    case loading
    case ready([ClosedPlansPlan])
    case error
}

enum ClosedPlansFormat {
    static func day(_ d: Date) -> String { RWFormat.shortDate(d) }
    static func period(_ s: Date, _ e: Date) -> String { "\(day(s)) – \(RWFormat.shortDateYear(e))" }
}

enum ClosedPlansMock {
    private static func d(_ y: Int, _ m: Int, _ day: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: y, month: m, day: day))!
    }
    static let plans: [ClosedPlansPlan] = [
        ClosedPlansPlan(
            name: "5K base – 8 weeks", start: d(2026, 6, 1), end: d(2026, 7, 26), adherence: 0.92, reason: .completed,
            weeks: [
                ClosedPlansWeek(id: 1, sessions: [
                    .init(name: "2000 m test", date: d(2026, 6, 2), status: .completed),
                    .init(name: "Intervals 4×500 m", date: d(2026, 6, 4), status: .completed),
                    .init(name: "Steady pace 30 min", date: d(2026, 6, 7), status: .partial)]),
                ClosedPlansWeek(id: 2, sessions: [
                    .init(name: "Intervals 5×500 m", date: d(2026, 6, 9), status: .completed),
                    .init(name: "Steady pace 35 min", date: d(2026, 6, 12), status: .completed)])
            ]),
        ClosedPlansPlan(
            name: "10K endurance", start: d(2026, 3, 2), end: d(2026, 4, 12), adherence: 0.48, reason: .closed,
            weeks: [
                ClosedPlansWeek(id: 1, sessions: [
                    .init(name: "2000 m test", date: d(2026, 3, 3), status: .completed),
                    .init(name: "Long 45 min", date: d(2026, 3, 6), status: .skipped)]),
                ClosedPlansWeek(id: 2, sessions: [
                    .init(name: "Intervals 6×500 m", date: d(2026, 3, 10), status: .partial),
                    .init(name: "Long 50 min", date: d(2026, 3, 13), status: .skipped)])
            ])
    ]
}
