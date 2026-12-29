import Foundation
import UIKit

struct PDFExportPayload {
    var vehicle: Vehicle
    var records: [MaintenanceRecord]
    var watermarked: Bool
    var exportedAt: Date = Date()
}

enum PDFExportService {
    static let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792)
    private static let margin: CGFloat = 36
    private static let footerHeight: CGFloat = 28

    static func makePDF(payload: PDFExportPayload) -> Data {
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let records = payload.records.sorted { $0.serviceDate < $1.serviceDate }
        let summary = SpendingSummaryCalculator.summarize(records: records, now: payload.exportedAt)

        return renderer.pdfData { context in
            var pageIndex = 1
            var cursorY = beginPage(context: context, payload: payload, pageIndex: pageIndex, includeSummary: true, summary: summary, recordCount: records.count)

            if records.isEmpty {
                drawEmptyState(at: cursorY)
            } else {
                drawTableHeader(at: &cursorY)
                for record in records {
                    var remainingNotes = record.notes
                    var isContinuation = false
                    repeat {
                        let slice = recordSlice(record, notes: remainingNotes, continuation: isContinuation)
                        var rowHeight = heightForRecord(slice)
                        let pageBottom = pageRect.height - margin - footerHeight
                        if cursorY + rowHeight > pageBottom {
                            finishPage(pageIndex: pageIndex, watermarked: payload.watermarked)
                            pageIndex += 1
                            cursorY = beginPage(context: context, payload: payload, pageIndex: pageIndex, includeSummary: false, summary: summary, recordCount: records.count)
                            drawTableHeader(at: &cursorY)
                        }
                        let available = pageBottom - cursorY
                        if rowHeight > available {
                            let fitted = fittedNotes(remainingNotes, maxHeight: max(22, available - 10))
                            remainingNotes = String(remainingNotes.dropFirst(fitted.count)).trimmingCharacters(in: .newlines)
                            let fittedSlice = recordSlice(record, notes: fitted, continuation: isContinuation)
                            rowHeight = heightForRecord(fittedSlice)
                            drawRecord(fittedSlice, unit: payload.vehicle.distanceUnit, at: &cursorY, rowHeight: rowHeight)
                            isContinuation = true
                        } else {
                            drawRecord(slice, unit: payload.vehicle.distanceUnit, at: &cursorY, rowHeight: rowHeight)
                            remainingNotes = ""
                        }
                    } while !remainingNotes.isEmpty
                }
            }

            finishPage(pageIndex: pageIndex, watermarked: payload.watermarked)
        }
    }

    static func writeTemporaryPDF(payload: PDFExportPayload) throws -> URL {
        let data = makePDF(payload: payload)
        let safeName = payload.vehicle.name.replacingOccurrences(of: "/", with: "-")
        let filename = "RigLog-\(safeName)-History.pdf"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        try data.write(to: url, options: .atomic)
        return url
    }

    private static func beginPage(
        context: UIGraphicsPDFRendererContext,
        payload: PDFExportPayload,
        pageIndex: Int,
        includeSummary: Bool,
        summary: SpendingSummary,
        recordCount: Int
    ) -> CGFloat {
        context.beginPage()
        var y = margin
        y = drawHeader(payload: payload, at: y)
        if includeSummary {
            y = drawSummary(payload: payload, summary: summary, recordCount: recordCount, at: y + 10)
        }
        return y + 12
    }

    private static func drawHeader(payload: PDFExportPayload, at startY: CGFloat) -> CGFloat {
        let vehicle = payload.vehicle
        let title = "RigLog Maintenance History"
        title.draw(at: CGPoint(x: margin, y: startY), withAttributes: [
            .font: UIFont.systemFont(ofSize: 18, weight: .bold),
            .foregroundColor: UIColor(red: 0.12, green: 0.42, blue: 0.23, alpha: 1)
        ])

        var y = startY + 26
        let nameLine = vehicle.name
        nameLine.draw(at: CGPoint(x: margin, y: y), withAttributes: [
            .font: UIFont.systemFont(ofSize: 14, weight: .semibold),
            .foregroundColor: UIColor.black
        ])
        y += 18

        let details = [
            vehicle.yearMakeModel,
            vehicle.rvType.rawValue,
            vehicle.vin.nilIfEmpty.map { "VIN \($0)" },
            "Odometer \(RigLogFormatters.odometer(vehicle.currentOdometer, unit: vehicle.distanceUnit))",
            "Exported \(RigLogFormatters.longDate.string(from: payload.exportedAt))"
        ].compactMap { $0 }.joined(separator: "  ·  ")

        let detailRect = CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 36)
        details.draw(with: detailRect, options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: [
            .font: UIFont.systemFont(ofSize: 10),
            .foregroundColor: UIColor.darkGray
        ], context: nil)

        y += 40
        let path = UIBezierPath()
        path.move(to: CGPoint(x: margin, y: y))
        path.addLine(to: CGPoint(x: pageRect.width - margin, y: y))
        UIColor(red: 0.12, green: 0.42, blue: 0.23, alpha: 1).setStroke()
        path.lineWidth = 1.5
        path.stroke()
        return y + 8
    }

    private static func drawSummary(
        payload: PDFExportPayload,
        summary: SpendingSummary,
        recordCount: Int,
        at startY: CGFloat
    ) -> CGFloat {
        let records = payload.records
        let dates = records.map(\.serviceDate)
        let range: String
        if let first = dates.min(), let last = dates.max() {
            range = "\(RigLogFormatters.mediumDate.string(from: first)) – \(RigLogFormatters.mediumDate.string(from: last))"
        } else {
            range = "No dated records"
        }

        let spendLabel: String
        if summary.hasMixedCurrencies {
            spendLabel = summary.totalsByCurrency
                .map { RigLogFormatters.currency($0.allTimeTotal, code: $0.currencyCode) }
                .joined(separator: " · ")
        } else {
            spendLabel = RigLogFormatters.currency(summary.allTimeTotal, code: summary.currencyCode)
        }

        let boxHeight: CGFloat = summary.hasMixedCurrencies ? 68 : 52
        let box = CGRect(x: margin, y: startY, width: pageRect.width - margin * 2, height: boxHeight)
        UIColor(white: 0.95, alpha: 1).setFill()
        UIBezierPath(roundedRect: box, cornerRadius: 6).fill()

        let items = [
            ("Records", "\(recordCount)"),
            ("Total Spend", spendLabel),
            ("Date Range", range)
        ]
        let columnWidth = box.width / 3
        for (index, item) in items.enumerated() {
            let x = box.minX + CGFloat(index) * columnWidth + 10
            item.0.draw(at: CGPoint(x: x, y: box.minY + 8), withAttributes: [
                .font: UIFont.systemFont(ofSize: 9, weight: .medium),
                .foregroundColor: UIColor.darkGray
            ])
            item.1.draw(in: CGRect(x: x, y: box.minY + 22, width: columnWidth - 16, height: boxHeight - 28), withAttributes: [
                .font: UIFont.systemFont(ofSize: 11, weight: .semibold),
                .foregroundColor: UIColor.black
            ])
        }
        return box.maxY
    }

    private static func drawTableHeader(at y: inout CGFloat) {
        let headers = ["Date", "Category", "Task", "Odometer", "DIY/Shop", "Cost", "Notes"]
        let widths = columnWidths()
        var x = margin
        UIColor(red: 0.12, green: 0.42, blue: 0.23, alpha: 1).setFill()
        UIBezierPath(rect: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 20)).fill()
        for (index, header) in headers.enumerated() {
            header.draw(in: CGRect(x: x + 3, y: y + 4, width: widths[index] - 6, height: 14), withAttributes: [
                .font: UIFont.systemFont(ofSize: 8, weight: .semibold),
                .foregroundColor: UIColor.white
            ])
            x += widths[index]
        }
        y += 22
    }

    private static func drawRecord(
        _ record: MaintenanceRecord,
        unit: DistanceUnit,
        at y: inout CGFloat,
        rowHeight: CGFloat
    ) {
        let values = [
            RigLogFormatters.shortDate.string(from: record.serviceDate),
            record.category.rawValue,
            record.title,
            RigLogFormatters.odometer(record.odometerAtService, unit: unit),
            record.isDIY ? "DIY" : (record.serviceProvider.nilIfEmpty ?? "Shop"),
            RigLogFormatters.currency(record.cost, code: record.currencyCode),
            record.notes
        ]
        let widths = columnWidths()
        var x = margin
        let background = Int(y) % 2 == 0 ? UIColor(white: 0.97, alpha: 1) : UIColor.white
        background.setFill()
        UIBezierPath(rect: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: rowHeight)).fill()

        for (index, value) in values.enumerated() {
            value.draw(
                with: CGRect(x: x + 3, y: y + 4, width: widths[index] - 6, height: rowHeight - 8),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: [
                    .font: UIFont.systemFont(ofSize: 8),
                    .foregroundColor: UIColor.black
                ],
                context: nil
            )
            x += widths[index]
        }
        y += rowHeight
    }

    private static func recordSlice(
        _ record: MaintenanceRecord,
        notes: String,
        continuation: Bool
    ) -> MaintenanceRecord {
        MaintenanceRecord(
            id: record.id,
            title: continuation ? "\(record.title) (continued)" : record.title,
            category: record.category,
            serviceDate: record.serviceDate,
            odometerAtService: record.odometerAtService,
            generatorHoursAtService: record.generatorHoursAtService,
            cost: record.cost,
            currencyCode: record.currencyCode,
            isDIY: record.isDIY,
            serviceProvider: record.serviceProvider,
            notes: notes,
            vehicle: record.vehicle
        )
    }

    private static func fittedNotes(_ notes: String, maxHeight: CGFloat) -> String {
        let width = columnWidths()[6] - 6
        let font = UIFont.systemFont(ofSize: 8)
        if notes.isEmpty { return notes }
        var low = 1
        var high = notes.count
        var best = String(notes.prefix(1))
        while low <= high {
            let mid = (low + high) / 2
            let candidate = String(notes.prefix(mid))
            let height = (candidate as NSString).boundingRect(
                with: CGSize(width: width, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: [.font: font],
                context: nil
            ).height
            if height <= maxHeight {
                best = candidate
                low = mid + 1
            } else {
                high = mid - 1
            }
        }
        return best
    }

    private static func heightForRecord(_ record: MaintenanceRecord) -> CGFloat {
        let notesWidth = columnWidths()[6] - 6
        let notesHeight = (record.notes as NSString).boundingRect(
            with: CGSize(width: notesWidth, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: UIFont.systemFont(ofSize: 8)],
            context: nil
        ).height
        let titleHeight = (record.title as NSString).boundingRect(
            with: CGSize(width: columnWidths()[2] - 6, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: UIFont.systemFont(ofSize: 8)],
            context: nil
        ).height
        return max(22, ceil(max(notesHeight, titleHeight)) + 10)
    }

    private static func columnWidths() -> [CGFloat] {
        let usable = pageRect.width - margin * 2
        return [
            usable * 0.12,
            usable * 0.16,
            usable * 0.18,
            usable * 0.12,
            usable * 0.12,
            usable * 0.10,
            usable * 0.20
        ]
    }

    private static func drawEmptyState(at y: CGFloat) {
        "No maintenance records have been logged for this RV yet.".draw(
            at: CGPoint(x: margin, y: y),
            withAttributes: [
                .font: UIFont.systemFont(ofSize: 11),
                .foregroundColor: UIColor.darkGray
            ]
        )
    }

    private static func finishPage(pageIndex: Int, watermarked: Bool) {
        if watermarked {
            drawWatermark()
        }
        drawFooter(pageIndex: pageIndex)
    }

    private static func drawFooter(pageIndex: Int) {
        let text = "RigLog  ·  Page \(pageIndex)  ·  For buyer and dealer review"
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 9),
            .foregroundColor: UIColor.gray
        ]
        let size = text.size(withAttributes: attributes)
        text.draw(
            at: CGPoint(x: (pageRect.width - size.width) / 2, y: pageRect.height - margin + 4),
            withAttributes: attributes
        )
    }

    private static func drawWatermark() {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        context.saveGState()
        context.translateBy(x: pageRect.midX, y: pageRect.midY)
        context.rotate(by: -.pi / 5)
        let text = "PREVIEW  ·  Upgrade to RigLog Pro"
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 28, weight: .bold),
            .foregroundColor: UIColor(red: 0.12, green: 0.42, blue: 0.23, alpha: 0.18)
        ]
        let size = text.size(withAttributes: attributes)
        text.draw(at: CGPoint(x: -size.width / 2, y: -size.height / 2), withAttributes: attributes)
        context.restoreGState()
    }
}
