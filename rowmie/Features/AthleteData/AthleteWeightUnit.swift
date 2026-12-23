import Foundation

/// Unit the weight is shown and typed in. The profile always stores kg.
enum AthleteWeightUnit: String, Codable, CaseIterable, Identifiable {
    case kg, lb

    var id: String { rawValue }
    var symbol: String { rawValue }
    var title: String {
        switch self {
        case .kg: String(localized: "Kilograms (kg)")
        case .lb: String(localized: "Pounds (lb)")
        }
    }

    private var kgPerUnit: Double {
        switch self {
        case .kg: 1
        case .lb: 0.45359237
        }
    }

    /// Pounds where the region uses US units; kg elsewhere.
    static func suggested(for locale: Locale) -> Self { locale.measurementSystem == .us ? .lb : .kg }

    /// Value in this unit, without the symbol: "159.6"
    func value(kg: Double) -> String { RWFormat.decimal(kg / kgPerUnit) }
    /// "159.6 lb"
    func text(kg: Double) -> String { "\(value(kg: kg)) \(symbol)" }
    /// kg for a value typed in this unit; nil when it is not a number.
    func kg(typed text: String) -> Double? { RWFormat.parseDecimal(text).map { $0 * kgPerUnit } }
}
