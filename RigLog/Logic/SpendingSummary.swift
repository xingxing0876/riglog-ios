import Foundation

struct SpendingLine: Equatable, Sendable {
    var date: Date
    var cost: Double
    var currencyCode: String
}

struct CurrencyTotal: Equatable, Sendable {
    var currencyCode: String
    var annualTotal: Double
    var allTimeTotal: Double
    var recordCount: Int
}

struct SpendingSummary: Equatable, Sendable {
    var annualTotal: Double
    var allTimeTotal: Double
    var recordCount: Int
    var annualRecordCount: Int
    var currencyCode: String
    var hasMixedCurrencies: Bool
    var totalsByCurrency: [CurrencyTotal]

    static let empty = SpendingSummary(
        annualTotal: 0,
        allTimeTotal: 0,
        recordCount: 0,
        annualRecordCount: 0,
        currencyCode: SupportedCurrency.defaultCode,
        hasMixedCurrencies: false,
        totalsByCurrency: []
    )
}

enum SpendingSummaryCalculator {
    static func summarize(
        lines: [SpendingLine],
        now: Date = Date(),
        calendar: Calendar = .current,
        fallbackCurrency: String = SupportedCurrency.defaultCode
    ) -> SpendingSummary {
        guard !lines.isEmpty else {
            return SpendingSummary(
                annualTotal: 0,
                allTimeTotal: 0,
                recordCount: 0,
                annualRecordCount: 0,
                currencyCode: fallbackCurrency,
                hasMixedCurrencies: false,
                totalsByCurrency: []
            )
        }

        let year = calendar.component(.year, from: now)
        let totalsByCurrency = currencyBreakdown(lines: lines, year: year, calendar: calendar)
        let primary = totalsByCurrency.first
        let primaryCurrency = primary?.currencyCode ?? fallbackCurrency
        let annualCount = lines.filter { calendar.component(.year, from: $0.date) == year }.count

        return SpendingSummary(
            annualTotal: primary?.annualTotal ?? 0,
            allTimeTotal: primary?.allTimeTotal ?? 0,
            recordCount: lines.count,
            annualRecordCount: annualCount,
            currencyCode: primaryCurrency,
            hasMixedCurrencies: totalsByCurrency.count > 1,
            totalsByCurrency: totalsByCurrency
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

    private static func currencyBreakdown(
        lines: [SpendingLine],
        year: Int,
        calendar: Calendar
    ) -> [CurrencyTotal] {
        var totals: [String: CurrencyTotal] = [:]
        for line in lines {
            let code = SupportedCurrency.normalizedCode(line.currencyCode)
            var current = totals[code] ?? CurrencyTotal(
                currencyCode: code,
                annualTotal: 0,
                allTimeTotal: 0,
                recordCount: 0
            )
            current.allTimeTotal += line.cost
            current.recordCount += 1
            if calendar.component(.year, from: line.date) == year {
                current.annualTotal += line.cost
            }
            totals[code] = current
        }

        return totals.values.sorted { lhs, rhs in
            if lhs.allTimeTotal != rhs.allTimeTotal {
                return lhs.allTimeTotal > rhs.allTimeTotal
            }
            if lhs.recordCount != rhs.recordCount {
                return lhs.recordCount > rhs.recordCount
            }
            return lhs.currencyCode < rhs.currencyCode
        }
    }
}
