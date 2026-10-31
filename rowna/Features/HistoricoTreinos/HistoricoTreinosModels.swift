import Foundation

enum HistoricoTreinosStatus: String {
    case realizada, parcial, pulada
}

enum HistoricoTreinosFilter: String, CaseIterable, Identifiable {
    case todos = "Todos", sessao = "Sessão", livre = "Treino livre"
    var id: String { rawValue }
}

struct HistoricoTreinosItem: Identifiable, Hashable {
    let id: UUID
    let date: Date
    /// nil = Treino livre
    let sessionName: String?
    let distanceMeters: Int
    let durationSeconds: Int
    /// segundos por 500 m
    let paceSeconds: Int
    let status: HistoricoTreinosStatus

    var isFree: Bool { sessionName == nil }
}

struct HistoricoTreinosMonth: Identifiable {
    let id: String
    let title: String
    let items: [HistoricoTreinosItem]
}

enum HistoricoTreinosState {
    case loading
    case ready([HistoricoTreinosItem])
}

enum HistoricoTreinosFormat {
    static func distance(_ m: Int) -> String {
        m >= 1000 ? String(format: "%.1f km", Double(m) / 1000).replacingOccurrences(of: ".", with: ",") : "\(m) m"
    }
    static func duration(_ s: Int) -> String {
        let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%d:%02d", m, sec)
    }
    static func pace(_ s: Int) -> String { String(format: "%d:%02d /500 m", s / 60, s % 60) }

    static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_BR")
        f.setLocalizedDateFormatFromTemplate("EEEdMMM")
        return f
    }()
    static let monthFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_BR")
        f.setLocalizedDateFormatFromTemplate("MMMMy")
        return f
    }()

    static func months(from items: [HistoricoTreinosItem]) -> [HistoricoTreinosMonth] {
        let cal = Calendar(identifier: .gregorian)
        let grouped = Dictionary(grouping: items.sorted { $0.date > $1.date }) {
            cal.dateComponents([.year, .month], from: $0.date)
        }
        return grouped.keys
            .sorted { ($0.year!, $0.month!) > ($1.year!, $1.month!) }
            .map { k in
                let list = grouped[k]!
                return HistoricoTreinosMonth(id: "\(k.year!)-\(k.month!)",
                                             title: monthFormatter.string(from: list[0].date).capitalized,
                                             items: list)
            }
    }
}

enum HistoricoTreinosMock {
    private static func d(_ y: Int, _ m: Int, _ day: Int) -> Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: y, month: m, day: day, hour: 7))!
    }
    static let items: [HistoricoTreinosItem] = [
        .init(id: UUID(), date: d(2026, 10, 29), sessionName: "Limiar 4×8 min", distanceMeters: 7200, durationSeconds: 1740, paceSeconds: 121, status: .realizada),
        .init(id: UUID(), date: d(2026, 10, 25), sessionName: nil, distanceMeters: 5000, durationSeconds: 1250, paceSeconds: 125, status: .realizada),
        .init(id: UUID(), date: d(2026, 10, 22), sessionName: "Intervalado 8×500 m", distanceMeters: 4200, durationSeconds: 1020, paceSeconds: 118, status: .parcial),
        .init(id: UUID(), date: d(2026, 9, 28), sessionName: "Sessão de teste 2000 m", distanceMeters: 2000, durationSeconds: 472, paceSeconds: 118, status: .realizada),
        .init(id: UUID(), date: d(2026, 9, 14), sessionName: "Base aeróbica 40 min", distanceMeters: 9800, durationSeconds: 2400, paceSeconds: 122, status: .realizada),
        .init(id: UUID(), date: d(2026, 9, 3), sessionName: nil, distanceMeters: 1800, durationSeconds: 450, paceSeconds: 125, status: .parcial),
    ]
}
