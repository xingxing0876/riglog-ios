import Foundation

enum InputValidator {
    static let maxOdometer = 2_000_000
    static let maxGeneratorHours = 50_000.0
    static let maxCost = 1_000_000.0
    static let maxPDFBytes = 20 * 1024 * 1024
    static let minYear = 1950
    static let maxNameLength = 60
    static let maxMakeModelLength = 80
    static let maxVINLength = 17
    static let maxLicensePlateLength = 15
    static let maxNotesLength = 2_000
    static let maxServiceTitleLength = 100
    static let maxServiceProviderLength = 80
    static let maxDocumentTitleLength = 80
    static let maxReferenceNumberLength = 60
    static let maxChecklistTitleLength = 60
    static let maxChecklistItemTitleLength = 120
    static let minRepeatMonths = 1
    static let maxRepeatMonths = 120
    static let minRepeatMileage = 100.0
    static let maxRepeatMileage = 500_000.0
    static let vinSoftHint = "Standard VINs are 17 characters — older RVs may be shorter"
    static let pdfTooLargeMessage = "This PDF is larger than 20 MB. Choose a smaller file."

    struct Outcome: Equatable, Sendable {
        var isValid: Bool
        var message: String?

        static let valid = Outcome(isValid: true, message: nil)

        static func invalid(_ message: String) -> Outcome {
            Outcome(isValid: false, message: message)
        }
    }

    static func currentYear(calendar: Calendar = .current, now: Date = Date()) -> Int {
        calendar.component(.year, from: now)
    }

    static func maxYear(calendar: Calendar = .current, now: Date = Date()) -> Int {
        currentYear(calendar: calendar, now: now) + 2
    }

    static func trimmed(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func sanitizeOdometerInput(_ raw: String) -> String {
        String(raw.filter(\.isNumber))
    }

    static func sanitizeDecimalInput(_ raw: String, maxFractionDigits: Int) -> String {
        var result = ""
        var sawDecimal = false
        var fractionCount = 0
        for character in raw {
            if character.isNumber {
                if sawDecimal {
                    guard fractionCount < maxFractionDigits else { continue }
                    fractionCount += 1
                }
                result.append(character)
            } else if character == ".", !sawDecimal, maxFractionDigits > 0 {
                sawDecimal = true
                result.append(character)
            }
        }
        return result
    }

    static func parseOdometer(_ raw: String) -> Int? {
        let stripped = raw.replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: " ", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !stripped.isEmpty, stripped.allSatisfy(\.isNumber), let value = Int(stripped) else { return nil }
        return value
    }

    static func validateOdometer(_ raw: String, fieldName: String = "Odometer") -> Outcome {
        guard let value = parseOdometer(raw) else {
            return .invalid("Enter a whole-number \(fieldName.lowercased()) from 0 to 2,000,000.")
        }
        return validateOdometerValue(value, fieldName: fieldName)
    }

    static func validateOdometerValue(_ value: Int, fieldName: String = "Odometer") -> Outcome {
        guard value >= 0, value <= maxOdometer else {
            return .invalid("\(fieldName) must be between 0 and 2,000,000.")
        }
        return .valid
    }

    static func parseDecimal(_ raw: String) -> Double? {
        let stripped = stripNumericNoise(raw)
        guard !stripped.isEmpty, stripped != ".", let value = Double(stripped) else { return nil }
        return value
    }

    static func validateGeneratorHours(_ raw: String) -> Outcome {
        let stripped = stripNumericNoise(raw)
        guard !stripped.isEmpty else {
            return .invalid("Enter generator hours from 0 to 50,000.")
        }
        guard fractionDigitCount(stripped) <= 1 else {
            return .invalid("Generator hours can include at most 1 decimal place.")
        }
        guard let value = Double(stripped) else {
            return .invalid("Enter generator hours from 0 to 50,000.")
        }
        guard value >= 0, value <= maxGeneratorHours else {
            return .invalid("Generator hours must be between 0 and 50,000.")
        }
        return .valid
    }

    static func validateCost(_ raw: String) -> Outcome {
        let stripped = stripCostNoise(raw)
        if stripped.isEmpty {
            return .valid
        }
        guard fractionDigitCount(stripped) <= 2 else {
            return .invalid("Cost can include at most 2 decimal places.")
        }
        guard let value = Double(stripped) else {
            return .invalid("Enter a cost from 0 to 1,000,000.")
        }
        guard value >= 0, value <= maxCost else {
            return .invalid("Cost must be between 0 and 1,000,000.")
        }
        return .valid
    }

    static func parsedCost(_ raw: String) -> Double {
        parseDecimal(stripCostNoise(raw)) ?? 0
    }

    static func validateRequiredTitle(_ raw: String, maxLength: Int, fieldName: String = "Title") -> Outcome {
        let value = trimmed(raw)
        if value.isEmpty {
            return .invalid("Enter a \(fieldName.lowercased()).")
        }
        if value.count > maxLength {
            return .invalid("\(fieldName) must be \(maxLength) characters or fewer.")
        }
        return .valid
    }

    static func validateOptionalText(_ raw: String, maxLength: Int, fieldName: String) -> Outcome {
        if trimmed(raw).count > maxLength {
            return .invalid("\(fieldName) must be \(maxLength) characters or fewer.")
        }
        return .valid
    }

    static func validateYear(_ year: Int, calendar: Calendar = .current, now: Date = Date()) -> Outcome {
        let upper = maxYear(calendar: calendar, now: now)
        guard year >= minYear, year <= upper, String(year).count == 4 else {
            return .invalid("Year must be a 4-digit year from \(minYear) to \(upper).")
        }
        return .valid
    }

    static func normalizeVIN(_ raw: String) -> String {
        let filtered = raw.uppercased().filter { $0.isLetter || $0.isNumber }
        return String(filtered.prefix(maxVINLength))
    }

    static func validateVIN(_ raw: String) -> Outcome {
        let vin = normalizeVIN(raw)
        if vin.isEmpty {
            return .valid
        }
        if vin.count > maxVINLength {
            return .invalid("VIN must be 17 characters or fewer.")
        }
        return .valid
    }

    static func vinHint(for raw: String) -> String? {
        let vin = normalizeVIN(raw)
        guard !vin.isEmpty, vin.count < maxVINLength else { return nil }
        return vinSoftHint
    }

    static func normalizeLicensePlate(_ raw: String) -> String {
        String(trimmed(raw).uppercased().prefix(maxLicensePlateLength))
    }

    static func validateLicensePlate(_ raw: String) -> Outcome {
        if trimmed(raw).count > maxLicensePlateLength {
            return .invalid("License plate must be \(maxLicensePlateLength) characters or fewer.")
        }
        return .valid
    }

    static func validateNotes(_ raw: String) -> Outcome {
        validateOptionalText(raw, maxLength: maxNotesLength, fieldName: "Notes")
    }

    static func validateServiceDate(_ date: Date, now: Date = Date()) -> Outcome {
        if date > now {
            return .invalid("Service date cannot be in the future.")
        }
        return .valid
    }

    static func validateDueSchedule(hasDueDate: Bool, hasDueOdometer: Bool, dueOdometerText: String) -> Outcome {
        if !hasDueDate && !hasDueOdometer {
            return .invalid("Set a due date, a due mileage, or both.")
        }
        if hasDueOdometer {
            return validateOdometer(dueOdometerText, fieldName: "Due mileage")
        }
        return .valid
    }

    static func validateRepeatMonths(_ raw: String) -> Outcome {
        let value = trimmed(raw)
        if value.isEmpty {
            return .valid
        }
        guard value.allSatisfy(\.isNumber), let months = Int(value) else {
            return .invalid("Repeat months must be a whole number from 1 to 120.")
        }
        guard months >= minRepeatMonths, months <= maxRepeatMonths else {
            return .invalid("Repeat months must be between 1 and 120.")
        }
        return .valid
    }

    static func parsedRepeatMonths(_ raw: String) -> Int? {
        let value = trimmed(raw)
        guard !value.isEmpty, validateRepeatMonths(value).isValid else { return nil }
        return Int(value)
    }

    static func validateRepeatMileage(_ raw: String) -> Outcome {
        let value = trimmed(raw)
        if value.isEmpty {
            return .valid
        }
        guard let mileage = parseDecimal(value) else {
            return .invalid("Repeat mileage must be between 100 and 500,000.")
        }
        guard mileage >= minRepeatMileage, mileage <= maxRepeatMileage else {
            return .invalid("Repeat mileage must be between 100 and 500,000.")
        }
        return .valid
    }

    static func parsedRepeatMileage(_ raw: String) -> Double? {
        let value = trimmed(raw)
        guard !value.isEmpty, validateRepeatMileage(value).isValid else { return nil }
        return parseDecimal(value)
    }

    static func validateReferenceNumber(_ raw: String) -> Outcome {
        let value = trimmed(raw)
        if value.count > maxReferenceNumberLength {
            return .invalid("Reference number must be \(maxReferenceNumberLength) characters or fewer.")
        }
        let allowed = CharacterSet.alphanumerics
            .union(.whitespaces)
            .union(CharacterSet(charactersIn: "-+().#"))
        if value.unicodeScalars.contains(where: { !allowed.contains($0) }) {
            return .invalid("Reference number can include letters, numbers, spaces, hyphens, and phone characters.")
        }
        return .valid
    }

    static func isPDFWithinLimit(_ byteCount: Int) -> Bool {
        byteCount <= maxPDFBytes
    }

    static func validatePDFSize(_ byteCount: Int) -> Outcome {
        if isPDFWithinLimit(byteCount) {
            return .valid
        }
        return .invalid(pdfTooLargeMessage)
    }

    static func firstInvalid(_ outcomes: [Outcome]) -> Outcome {
        outcomes.first(where: { !$0.isValid }) ?? .valid
    }

    private static func stripNumericNoise(_ raw: String) -> String {
        raw.replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: " ", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func stripCostNoise(_ raw: String) -> String {
        let currencySymbols = CharacterSet(charactersIn: "$€£¥₩₹₽¢")
        let scalars = raw.unicodeScalars.filter { !currencySymbols.contains($0) }
        return stripNumericNoise(String(String.UnicodeScalarView(scalars)))
    }

    private static func fractionDigitCount(_ value: String) -> Int {
        guard let dot = value.firstIndex(of: ".") else { return 0 }
        return value.distance(from: value.index(after: dot), to: value.endIndex)
    }
}

enum DocumentAttachmentError: LocalizedError, Equatable {
    case pdfTooLarge

    var errorDescription: String? {
        switch self {
        case .pdfTooLarge:
            return InputValidator.pdfTooLargeMessage
        }
    }
}
