import XCTest
@testable import RigLog

final class SpendingSummaryTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()

    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 6, day: 15))!
    }

    func testEmptySummary() {
        let summary = SpendingSummaryCalculator.summarize(
            lines: [],
            now: now,
            calendar: calendar,
            fallbackCurrency: "USD"
        )
        XCTAssertEqual(summary.annualTotal, 0)
        XCTAssertEqual(summary.allTimeTotal, 0)
        XCTAssertEqual(summary.recordCount, 0)
        XCTAssertEqual(summary.currencyCode, "USD")
        XCTAssertFalse(summary.hasMixedCurrencies)
    }

    func testAnnualAndAllTimeTotals() {
        let lines = [
            SpendingLine(date: date(2026, 1, 10), cost: 120, currencyCode: "USD"),
            SpendingLine(date: date(2026, 5, 2), cost: 80.5, currencyCode: "USD"),
            SpendingLine(date: date(2025, 11, 20), cost: 200, currencyCode: "USD")
        ]
        let summary = SpendingSummaryCalculator.summarize(
            lines: lines,
            now: now,
            calendar: calendar,
            fallbackCurrency: "USD"
        )
        XCTAssertEqual(summary.annualTotal, 200.5, accuracy: 0.001)
        XCTAssertEqual(summary.allTimeTotal, 400.5, accuracy: 0.001)
        XCTAssertEqual(summary.recordCount, 3)
        XCTAssertEqual(summary.annualRecordCount, 2)
        XCTAssertEqual(summary.currencyCode, "USD")
        XCTAssertFalse(summary.hasMixedCurrencies)
    }

    func testYearBoundaryExcludesPreviousDecember() {
        let lines = [
            SpendingLine(date: date(2025, 12, 31), cost: 50, currencyCode: "USD"),
            SpendingLine(date: date(2026, 1, 1), cost: 75, currencyCode: "USD")
        ]
        let summary = SpendingSummaryCalculator.summarize(
            lines: lines,
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(summary.annualTotal, 75, accuracy: 0.001)
        XCTAssertEqual(summary.allTimeTotal, 125, accuracy: 0.001)
        XCTAssertEqual(summary.annualRecordCount, 1)
    }

    func testMixedCurrenciesAreFlaggedAndPrimaryCurrencyIsMostCommon() {
        let lines = [
            SpendingLine(date: date(2026, 2, 1), cost: 40, currencyCode: "USD"),
            SpendingLine(date: date(2026, 3, 1), cost: 60, currencyCode: "USD"),
            SpendingLine(date: date(2026, 4, 1), cost: 25, currencyCode: "CAD")
        ]
        let summary = SpendingSummaryCalculator.summarize(
            lines: lines,
            now: now,
            calendar: calendar
        )
        XCTAssertTrue(summary.hasMixedCurrencies)
        XCTAssertEqual(summary.currencyCode, "USD")
        XCTAssertEqual(summary.allTimeTotal, 100, accuracy: 0.001)
        XCTAssertEqual(summary.totalsByCurrency.count, 2)
        XCTAssertEqual(summary.totalsByCurrency[0].currencyCode, "USD")
        XCTAssertEqual(summary.totalsByCurrency[0].allTimeTotal, 100, accuracy: 0.001)
        XCTAssertEqual(summary.totalsByCurrency[1].currencyCode, "CAD")
        XCTAssertEqual(summary.totalsByCurrency[1].allTimeTotal, 25, accuracy: 0.001)
    }

    func testMixedCurrencyBreakdownDoesNotCombineUnlikeCurrencies() {
        let lines = [
            SpendingLine(date: date(2026, 1, 4), cost: 10, currencyCode: "CAD"),
            SpendingLine(date: date(2026, 2, 4), cost: 40, currencyCode: "EUR"),
            SpendingLine(date: date(2026, 3, 4), cost: 15, currencyCode: "CAD")
        ]
        let summary = SpendingSummaryCalculator.summarize(
            lines: lines,
            now: now,
            calendar: calendar
        )
        XCTAssertTrue(summary.hasMixedCurrencies)
        XCTAssertEqual(summary.currencyCode, "EUR")
        XCTAssertEqual(summary.allTimeTotal, 40, accuracy: 0.001)
        XCTAssertEqual(summary.totalsByCurrency.map(\.currencyCode), ["EUR", "CAD"])
        XCTAssertEqual(summary.totalsByCurrency[1].allTimeTotal, 25, accuracy: 0.001)
        XCTAssertEqual(summary.annualTotal, 40, accuracy: 0.001)
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }
}
