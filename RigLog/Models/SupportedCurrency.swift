import Foundation

enum SupportedCurrency: String, CaseIterable, Codable, Identifiable, Sendable {
    case usd = "USD"
    case cad = "CAD"
    case aud = "AUD"
    case gbp = "GBP"
    case eur = "EUR"
    case nzd = "NZD"
    case mxn = "MXN"
    case cny = "CNY"

    static let defaultCode = SupportedCurrency.usd.rawValue
    static let storageKey = "defaultCurrencyCode"

    var id: String { rawValue }

    var isoCode: String { rawValue }

    var symbol: String {
        switch self {
        case .usd: return "$"
        case .cad: return "CA$"
        case .aud: return "A$"
        case .gbp: return "£"
        case .eur: return "€"
        case .nzd: return "NZ$"
        case .mxn: return "MX$"
        case .cny: return "¥"
        }
    }

    var displayName: String {
        switch self {
        case .usd: return "US Dollar"
        case .cad: return "Canadian Dollar"
        case .aud: return "Australian Dollar"
        case .gbp: return "British Pound"
        case .eur: return "Euro"
        case .nzd: return "New Zealand Dollar"
        case .mxn: return "Mexican Peso"
        case .cny: return "Chinese Yuan"
        }
    }

    var displayLabel: String {
        "\(isoCode) (\(symbol))"
    }

    static func parse(_ raw: String?) -> SupportedCurrency? {
        guard let raw else { return nil }
        let code = raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return SupportedCurrency(rawValue: code)
    }

    static func normalizedCode(_ raw: String?) -> String {
        let trimmed = (raw ?? "").trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if trimmed.isEmpty {
            return defaultCode
        }
        return parse(trimmed)?.rawValue ?? trimmed
    }

    static func resolvedDefault(storedCode: String? = UserDefaults.standard.string(forKey: storageKey)) -> String {
        let normalized = normalizedCode(storedCode)
        return parse(normalized)?.rawValue ?? defaultCode
    }

    static func displayLabel(for raw: String) -> String {
        if let currency = parse(raw) {
            return currency.displayLabel
        }
        let code = normalizedCode(raw)
        return code
    }

    static func pickerCodes(including raw: String) -> [String] {
        var codes = allCases.map(\.rawValue)
        let extra = normalizedCode(raw)
        if parse(extra) == nil, !codes.contains(extra) {
            codes.append(extra)
        }
        return codes
    }
}
