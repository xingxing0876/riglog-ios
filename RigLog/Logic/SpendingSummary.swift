import Foundation

struct SpendingLine: Equatable, Sendable {
    var date: Date
    var cost: Double
    var currencyCode: String
}

struct SpendingSummary: Equatable, Sendable {
    var annualTotal: Double
    var allTimeTotal: Double
    var recordCount: Int
    var annualRecordCount: Int
    var currencyCode: String
    var hasMixedCurrencies: Bool

    static let empty = SpendingSummary(
        annualTotal: 0,
        allTimeTotal: 0,
        recordCount: 0,
        annualRecordCount: 0,
        currencyCode: Locale.current.currency?.identifier ?? "USD",
        hasMixedCurrencies: false
    )
}

enum SpendingSummaryCalculator {
    static func summarize(
        lines: [SpendingLine],
        now: Date = Date(),
        calendar: Calendar = .current,
        fallbackCurrency: String = Locale.current.currency?.identifier ?? "USD"
    ) -> SpendingSummary {
        guard !lines.isEmpty else {
            return SpendingSummary(
                annualTotal: 0,
                allTimeTotal: 0,
                recordCount: 0,
                annualRecordCount: 0,
                currencyCode: fallbackCurrency,
                hasMixedCurrencies: false
            )
        }

        let year = calendar.component(.year, from: now)
        let currencies = Set(lines.map(\.currencyCode))
        let primaryCurrency = mostCommonCurrency(in: lines) ?? fallbackCurrency

        var annualTotal = 0.0
        var allTimeTotal = 0.0
        var annualCount = 0

        for line in lines {
            allTimeTotal += line.cost
            if calendar.component(.year, from: line.date) == year {
                annualTotal += line.cost
                annualCount += 1
            }
        }

        return SpendingSummary(
            annualTotal: annualTotal,
            allTimeTotal: allTimeTotal,
            recordCount: lines.count,
            annualRecordCount: annualCount,
            currencyCode: primaryCurrency,
            hasMixedCurrencies: currencies.count > 1
        )
    }

    static func summarize(
        records: [MaintenanceRecord],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> SpendingSummary {
        summarize(
            lines: records.map {
                SpendingLine(date: $0.serviceDate, cost: $0.cost, currencyCode: $0.currencyCode)
            },
            now: now,
            calendar: calendar
        )
    }

    private static func mostCommonCurrency(in lines: [SpendingLine]) -> String? {
        var counts: [String: Int] = [:]
        for line in lines {
            counts[line.currencyCode, default: 0] += 1
        }
        return counts.max(by: { $0.value < $1.value })?.key
    }
}
