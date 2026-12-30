import SwiftUI
import WidgetKit

struct RigLogWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct RigLogWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> RigLogWidgetEntry {
        RigLogWidgetEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (RigLogWidgetEntry) -> Void) {
        completion(RigLogWidgetEntry(date: Date(), snapshot: WidgetStoreReader.loadSnapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RigLogWidgetEntry>) -> Void) {
        let entry = RigLogWidgetEntry(date: Date(), snapshot: WidgetStoreReader.loadSnapshot())
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date().addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct RigLogWidget: Widget {
    let kind = "RigLogWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: RigLogWidgetProvider()) { entry in
            RigLogWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    Color(.systemBackground)
                }
        }
        .configurationDisplayName("Next Maintenance")
        .description("See the next overdue or upcoming task for your primary RV.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct RigLogWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: RigLogWidgetEntry

    var body: some View {
        switch family {
        case .systemMedium:
            mediumLayout
        default:
            smallLayout
        }
    }

    private var smallLayout: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(entry.snapshot.urgencyLabel, systemImage: urgencySymbol)
                .font(.caption.weight(.semibold))
                .foregroundStyle(urgencyColor)
            Text(entry.snapshot.taskTitle)
                .font(.headline)
                .lineLimit(3)
            Spacer(minLength: 0)
            Text(entry.snapshot.vehicleName)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var mediumLayout: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(entry.snapshot.vehicleName)
                    .font(.headline)
                Text(entry.snapshot.vehicleSubtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                Spacer(minLength: 0)
                HStack(spacing: 12) {
                    countBadge(value: entry.snapshot.overdueCount, label: "Overdue", color: .red)
                    countBadge(value: entry.snapshot.dueSoonCount, label: "Due Soon", color: .orange)
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                Label(entry.snapshot.urgencyLabel, systemImage: urgencySymbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(urgencyColor)
                Text(entry.snapshot.taskTitle)
                    .font(.title3.weight(.semibold))
                    .lineLimit(2)
                Text(entry.snapshot.dueDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func countBadge(value: Int, label: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(value)")
                .font(.headline)
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private var urgencySymbol: String {
        switch entry.snapshot.urgencyLabel {
        case "Overdue": return "exclamationmark.triangle.fill"
        case "Due Soon": return "clock.badge.exclamationmark.fill"
        case "Upcoming": return "calendar"
        default: return "checkmark.circle.fill"
        }
    }

    private var urgencyColor: Color {
        switch entry.snapshot.urgencyLabel {
        case "Overdue": return .red
        case "Due Soon": return .orange
        case "Upcoming": return Color(red: 0.122, green: 0.420, blue: 0.227)
        default: return .secondary
        }
    }
}

#Preview(as: .systemSmall) {
    RigLogWidget()
} timeline: {
    RigLogWidgetEntry(date: .now, snapshot: .placeholder)
}

#Preview(as: .systemMedium) {
    RigLogWidget()
} timeline: {
    RigLogWidgetEntry(
        date: .now,
        snapshot: WidgetSnapshot(
            vehicleName: "Wanderer",
            vehicleSubtitle: "2019 Winnebago Travato 59K",
            taskTitle: "Propane Leak Test",
            urgencyLabel: "Overdue",
            dueDescription: "Due last week",
            overdueCount: 1,
            dueSoonCount: 2,
            updatedAt: .now
        )
    )
}
