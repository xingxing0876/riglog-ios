import SwiftUI

struct SpendingSummaryCard: View {
    let summary: SpendingSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Maintenance Spend", systemImage: "dollarsign.circle.fill")
                .font(.headline)

            if summary.hasMixedCurrencies {
                ForEach(summary.totalsByCurrency, id: \.currencyCode) { total in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(total.currencyCode)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        HStack(spacing: 16) {
                            spendColumn(
                                title: "This Year",
                                value: total.annualTotal,
                                currencyCode: total.currencyCode,
                                caption: "\(total.recordCount) records"
                            )
                            Divider()
                            spendColumn(
                                title: "All Time",
                                value: total.allTimeTotal,
                                currencyCode: total.currencyCode,
                                caption: "\(total.recordCount) records"
                            )
                        }
                    }
                }
            } else {
                HStack(spacing: 16) {
                    spendColumn(
                        title: "This Year",
                        value: summary.annualTotal,
                        currencyCode: summary.currencyCode,
                        caption: "\(summary.annualRecordCount) records"
                    )
                    Divider()
                    spendColumn(
                        title: "All Time",
                        value: summary.allTimeTotal,
                        currencyCode: summary.currencyCode,
                        caption: "\(summary.recordCount) records"
                    )
                }
            }
        }
        .rigLogCard()
        .accessibilityElement(children: .combine)
    }

    private func spendColumn(title: String, value: Double, currencyCode: String, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(RigLogFormatters.currency(value, code: currencyCode))
                .font(.title3.weight(.semibold))
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(caption)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
