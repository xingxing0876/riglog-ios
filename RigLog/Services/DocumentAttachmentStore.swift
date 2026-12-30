import Foundation

enum DocumentAttachmentStore {
    static func writeTemporaryFile(
        data: Data,
        filename: String?,
        isPDF: Bool
    ) throws -> URL {
        let fallback = isPDF ? "RigLog-Document.pdf" : "RigLog-Document.jpg"
        let rawName = filename?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let sanitized = (rawName.isEmpty ? fallback : rawName)
            .replacingOccurrences(of: "/", with: "-")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(sanitized)
        try data.write(to: url, options: .atomic)
        return url
    }

    static func loadPDF(from url: URL) throws -> (data: Data, filename: String) {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                url.stopAccessingSecurityScopedResource()
            }
        }
        let data = try Data(contentsOf: url)
        guard InputValidator.isPDFWithinLimit(data.count) else {
            throw DocumentAttachmentError.pdfTooLarge
        }
        return (data, url.lastPathComponent)
    }
}
