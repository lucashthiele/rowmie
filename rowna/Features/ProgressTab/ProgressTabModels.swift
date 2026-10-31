import Foundation
import Observation

struct ProgressTabPacePoint: Identifiable {
    let id = UUID()
    let weeksAgo: Int        // weeks ago (0 = current)
    let seconds: Double      // pace /500 m
}

struct ProgressTabWeekVolume: Identifiable {
    let id = UUID()
    let label: String
    let km: Double
    let isInProgress: Bool
}

struct ProgressTabWeekAdherence: Identifiable {
    let id = UUID()
    let label: String
    let completed: Int
    let planned: Int
    var fraction: Double { planned == 0 ? 0 : Double(completed) / Double(planned) }
}

enum ProgressTabPersonalBestDistance: String, CaseIterable, Identifiable {
    case m500 = "500 m", m2000 = "2000 m", m5000 = "5000 m", min30 = "30 min"
    var id: String { rawValue }
}

struct ProgressTabPersonalBest: Identifiable {
    let kind: ProgressTabPersonalBestDistance
    let value: String?       // nil = not recorded yet
    let date: String?
    let isNew: Bool
    var id: String { kind.id }
}

struct ProgressTabData {
    var pace: [ProgressTabPacePoint]
    var volume: [ProgressTabWeekVolume]
    var adherence: [ProgressTabWeekAdherence]
    var personalBests: [ProgressTabPersonalBest]
    var lastWeekTotalKm: Double

    var paceChange: Double? {
        guard let a = pace.first, let b = pace.last, pace.count > 1 else { return nil }
        return b.seconds - a.seconds
    }
}

enum ProgressTabState {
    case loaded(ProgressTabData)
    case empty
}

extension ProgressTabData {
    static let mock = ProgressTabData(
        pace: [.init(weeksAgo: 6, seconds: 129.5), .init(weeksAgo: 3, seconds: 126.2), .init(weeksAgo: 0, seconds: 124.0)],
        volume: zip(["S1", "S2", "S3", "S4", "S5", "S6", "S7", "S8"], [17.7, 21.1, 23.3, 18.9, 25.4, 28.2, 31.0, 12.1])
            .enumerated().map { ProgressTabWeekVolume(label: $1.0, km: $1.1, isInProgress: $0 == 7) },
        adherence: [(4, 4), (3, 4), (4, 4), (2, 4), (4, 4), (3, 3)].enumerated().map {
            ProgressTabWeekAdherence(label: "S\($0.offset + 3)", completed: $0.element.0, planned: $0.element.1)
        },
        personalBests: [
            .init(kind: .m500, value: "1:52,8", date: "3 out", isNew: false),
            .init(kind: .m2000, value: "8:16,0", date: "12 out", isNew: true),
            .init(kind: .m5000, value: "21:48,3", date: "20 set", isNew: false),
            .init(kind: .min30, value: "7.112 m", date: "27 set", isNew: false),
        ],
        lastWeekTotalKm: 31.0
    )

    static let noPersonalBests = ProgressTabData(
        pace: mock.pace, volume: mock.volume, adherence: mock.adherence,
        personalBests: ProgressTabPersonalBestDistance.allCases.map { .init(kind: $0, value: nil, date: nil, isNew: false) },
        lastWeekTotalKm: 31.0)
}

@Observable final class ProgressTabViewModel {
    var state: ProgressTabState
    init(state: ProgressTabState = .loaded(.mock)) { self.state = state }

    static func formatPace(_ s: Double) -> String {
        let t = (s * 10).rounded() / 10
        let m = Int(t) / 60
        let r = t - Double(m * 60)
        return String(format: "%d:%04.1f", m, r).replacingOccurrences(of: ".", with: ",")
    }
    static func formatKm(_ km: Double) -> String { String(format: "%.1f", km).replacingOccurrences(of: ".", with: ",") }
}
