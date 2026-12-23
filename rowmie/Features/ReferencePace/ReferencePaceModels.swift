import SwiftUI

/// Source of the current Reference Pace.
enum ReferencePaceSource: String, Codable, Equatable {
    case testSession
    case manual

    var label: String {
        switch self {
        case .testSession: "Sessão de teste"
        case .manual: "Informado manualmente"
        }
    }
}

/// Point in the Reference Pace history (seconds per 500 m).
struct ReferencePacePoint: Identifiable, Equatable {
    let id = UUID()
    let date: Date
    let paceSeconds: Double
}

struct ReferencePaceCurrent: Equatable {
    /// 2000 m time, in seconds.
    let time2000: Double
    let date: Date
    let source: ReferencePaceSource
    var pace: Double { time2000 / 4 }
}

/// Session used as the before/after example of the recalibration.
struct ReferencePaceExampleSession: Equatable {
    let name: String
    /// Target relative to the Reference Pace (seconds to add to the reference pace).
    let offset: Double
    func target(for pace: Double) -> Double { pace + offset }
}

enum ReferencePaceFormat {
    /// "2:07,3 /500 m" without the unit: m:ss,d
    static func pace(_ s: Double) -> String {
        let tenths = Int((s * 10).rounded())
        return String(format: "%d:%02d,%d", tenths / 600, (tenths / 10) % 60, tenths % 10)
    }
    /// "8:29,2" — 2000 m time.
    static func time(_ s: Double) -> String { pace(s) }
    static func change(_ s: Double) -> String {
        let sign = s < 0 ? "−" : "+"
        return "\(sign)\(String(format: "%.1f", abs(s)).replacingOccurrences(of: ".", with: ",")) s"
    }
    /// Accepts "8:29", "8:29,2" or "8:29.2". Returns seconds.
    static func parse(_ text: String) -> Double? {
        let t = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        let parts = t.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2, let m = Int(parts[0]), let s = Double(parts[1]),
              s >= 0, s < 60, parts[1].count >= 2 else { return nil }
        return Double(m) * 60 + s
    }
    static let shortDate: Date.FormatStyle = .dateTime.day().month(.abbreviated).locale(Locale(identifier: "pt_BR"))
}

enum ReferencePacePhase: Equatable {
    case loading
    case empty                 // no Reference Pace yet
    case showing
    case entering              // manual field open
    case confirming            // recalibration notice with before/after
    case saving
    case testScheduled         // Test Session scheduled
    case error
}

@MainActor @Observable
final class ReferencePaceViewModel {
    private(set) var phase: ReferencePacePhase
    private(set) var current: ReferencePaceCurrent?
    private(set) var history: [ReferencePacePoint]
    let example: ReferencePaceExampleSession
    var manualText = ""
    private(set) var newTime: Double?
    private(set) var fieldError: String?
    private let save: (Double) async -> Bool

    var onClose: () -> Void = {}
    var onScheduleTest: () -> Void = {}

    init(current: ReferencePaceCurrent?, history: [ReferencePacePoint],
         example: ReferencePaceExampleSession = .mock, phase: ReferencePacePhase? = nil,
         save: @escaping (Double) async -> Bool = { _ in try? await Task.sleep(for: .milliseconds(600)); return true }) {
        self.current = current
        self.history = history
        self.example = example
        self.save = save
        self.phase = phase ?? (current == nil ? .empty : .showing)
        if let p = phase, p == .confirming || p == .saving || p == .error { newTime = 8 * 60 + 24 }
    }

    var periodChange: Double? {
        guard let a = history.first, let b = history.last, history.count > 1 else { return nil }
        return b.paceSeconds - a.paceSeconds
    }

    var newPace: Double? { newTime.map { $0 / 4 } }

    func scheduleTest() { phase = .testScheduled; onScheduleTest() }
    func openManual() { manualText = ""; fieldError = nil; phase = .entering }
    func cancel() { fieldError = nil; phase = current == nil ? .empty : .showing }

    func validateManual() {
        guard let t = ReferencePaceFormat.parse(manualText), t >= 360, t <= 900 else {
            fieldError = "Informe um tempo entre 6:00 e 15:00, como 8:29."
            return
        }
        fieldError = nil
        newTime = t
        phase = .confirming
    }

    func confirm() async {
        guard let t = newTime else { return }
        phase = .saving
        if await save(t) {
            let now = Date.now
            current = ReferencePaceCurrent(time2000: t, date: now, source: .manual)
            history.append(ReferencePacePoint(date: now, paceSeconds: t / 4))
            phase = .showing
        } else {
            phase = .error
        }
    }

    func backFromNotice() { phase = .entering }
}

extension ReferencePaceCurrent {
    static let mock = ReferencePaceCurrent(time2000: 8 * 60 + 29.2, date: Date(timeIntervalSinceNow: -12 * 86400), source: .testSession)
}

extension ReferencePaceExampleSession {
    static let mock = ReferencePaceExampleSession(name: "Intervalado 4×500 m", offset: -2.5)
}

extension Array where Element == ReferencePacePoint {
    static var mock: [ReferencePacePoint] {
        let points: [(Int, Double)] = [(-42, 2 * 60 + 12.8), (-28, 2 * 60 + 10.4), (-12, 2 * 60 + 7.3)]
        return points.map { ReferencePacePoint(date: Date(timeIntervalSinceNow: Double($0.0) * 86400), paceSeconds: $0.1) }
    }
}
