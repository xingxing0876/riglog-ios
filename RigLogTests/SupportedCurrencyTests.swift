import XCTest
@testable import RigLog

final class SupportedCurrencyTests: XCTestCase {
    func testDefaultCurrencyIsUSD() {
        XCTAssertEqual(SupportedCurrency.defaultCode, "USD")
        XCTAssertEqual(SupportedCurrency.usd.rawValue, "USD")
        XCTAssertEqual(SupportedCurrency.resolvedDefault(storedCode: nil), "USD")
        XCTAssertEqual(SupportedCurrency.resolvedDefault(storedCode: ""), "USD")
        XCTAssertEqual(SupportedCurrency.resolvedDefault(storedCode: "not-a-code"), "USD")
        XCTAssertEqual(MaintenanceRecord(title: "Oil Change").currencyCode, "USD")
    }

    func testParsingIsCaseInsensitiveAndTrimsWhitespace() {
        XCTAssertEqual(SupportedCurrency.parse("usd"), .usd)
        XCTAssertEqual(SupportedCurrency.parse(" CAD "), .cad)
        XCTAssertEqual(SupportedCurrency.parse("cny"), .cny)
        XCTAssertNil(SupportedCurrency.parse("BTC"))
        XCTAssertEqual(SupportedCurrency.normalizedCode("eur"), "EUR")
        XCTAssertEqual(SupportedCurrency.normalizedCode("XYZ"), "XYZ")
    }

    func testDisplayLabelsIncludeISOCodeAndSymbol() {
        XCTAssertEqual(SupportedCurrency.usd.displayLabel, "USD ($)")
        XCTAssertEqual(SupportedCurrency.cad.displayLabel, "CAD (CA$)")
        XCTAssertEqual(SupportedCurrency.aud.displayLabel, "AUD (A$)")
        XCTAssertEqual(SupportedCurrency.gbp.displayLabel, "GBP (£)")
        XCTAssertEqual(SupportedCurrency.eur.displayLabel, "EUR (€)")
        XCTAssertEqual(SupportedCurrency.nzd.displayLabel, "NZD (NZ$)")
        XCTAssertEqual(SupportedCurrency.mxn.displayLabel, "MXN (MX$)")
        XCTAssertEqual(SupportedCurrency.cny.displayLabel, "CNY (¥)")
        XCTAssertEqual(SupportedCurrency.displayLabel(for: "usd"), "USD ($)")
        XCTAssertEqual(SupportedCurrency.displayLabel(for: "XYZ"), "XYZ")
    }

    func testPickerPreservesLegacyCurrencyCodes() {
        let codes = SupportedCurrency.pickerCodes(including: "CHF")
        XCTAssertTrue(codes.contains("USD"))
        XCTAssertTrue(codes.contains("CHF"))
        XCTAssertEqual(SupportedCurrency.allCases.count, 8)
    }

    func testSpendingSummaryDefaultsToUSD() {
        let summary = SpendingSummaryCalculator.summarize(lines: [])
        XCTAssertEqual(summary.currencyCode, "USD")
        XCTAssertEqual(SpendingSummary.empty.currencyCode, "USD")
    }
}
