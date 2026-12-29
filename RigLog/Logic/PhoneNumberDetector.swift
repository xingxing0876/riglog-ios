import Foundation

enum PhoneNumberDetector {
    static func looksLikePhoneNumber(_ value: String) -> Bool {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }

        let allowed = CharacterSet(charactersIn: "+0123456789-(). ")
        guard trimmed.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            return false
        }

        let digits = trimmed.filter(\.isNumber)
        return digits.count >= 7 && digits.count <= 15
    }

    static func telURL(from value: String) -> URL? {
        guard looksLikePhoneNumber(value) else { return nil }
        let dialable = value.filter { $0.isNumber || $0 == "+" }
        guard !dialable.isEmpty else { return nil }
        return URL(string: "tel:\(dialable)")
    }
}
