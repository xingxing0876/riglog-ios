import Foundation

enum RigLogFormatters {
    static let displayLocale = Locale(identifier: "en_US")

    static let mediumDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = displayLocale
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    static let longDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = displayLocale
        formatter.dateStyle = .long
        formatter.timeStyle = .none
        return formatter
    }()

    static let shortDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = displayLocale
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static func currency(_ amount: Double, code: String) -> String {
        let formatter = NumberFormatter()
        formatter.locale = displayLocale
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        return formatter.string(from: NSNumber(value: amount)) ?? String(format: "%.2f %@", amount, code)
    }

    static func odometer(_ value: Double, unit: DistanceUnit) -> String {
        let formatter = NumberFormatter()
        formatter.locale = displayLocale
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        let number = formatter.string(from: NSNumber(value: value)) ?? String(Int(value.rounded()))
        return "\(number) \(unit.abbreviation)"
    }

    static func hours(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = displayLocale
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 1
        let number = formatter.string(from: NSNumber(value: value)) ?? String(format: "%.1f", value)
        return "\(number) h"
    }

    static func dueDescription(
        dueDate: Date?,
        dueOdometer: Double?,
        currentOdometer: Double,
        unit: DistanceUnit
    ) -> String {
        var parts: [String] = []
        if let dueDate {
            parts.append(mediumDate.string(from: dueDate))
        }
        if let dueOdometer {
            let remaining = dueOdometer - currentOdometer
            if remaining <= 0 {
                parts.append("Due at \(odometer(dueOdometer, unit: unit))")
            } else {
                parts.append("in \(odometer(remaining, unit: unit))")
            }
        }
        return parts.isEmpty ? "No due date or mileage set" : parts.joined(separator: " · ")
    }
}
