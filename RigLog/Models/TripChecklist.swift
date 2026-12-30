import Foundation
import SwiftData

@Model
final class TripChecklist {
    var id: UUID = UUID()
    var title: String = ""
    var iconName: String = "checklist"
    var subtitle: String = ""
    var sortOrder: Int = 0
    var createdAt: Date = Date()

    @Relationship(deleteRule: .cascade, inverse: \ChecklistItem.checklist)
    var items: [ChecklistItem]? = []

    var itemList: [ChecklistItem] {
        get { items ?? [] }
        set { items = newValue }
    }

    var sortedItems: [ChecklistItem] {
        itemList.sorted { lhs, rhs in
            if lhs.sortOrder != rhs.sortOrder { return lhs.sortOrder < rhs.sortOrder }
            return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
        }
    }

    var progress: ChecklistCalculator.Progress {
        ChecklistCalculator.progress(isChecked: sortedItems.map(\.isChecked))
    }

    init(
        id: UUID = UUID(),
        title: String = "",
        iconName: String = "checklist",
        subtitle: String = "",
        sortOrder: Int = 0,
        createdAt: Date = Date(),
        items: [ChecklistItem] = []
    ) {
        self.id = id
        self.title = title
        self.iconName = iconName
        self.subtitle = subtitle
        self.sortOrder = sortOrder
        self.createdAt = createdAt
        self.items = items
    }

    func resetChecks() {
        for item in itemList {
            item.isChecked = false
        }
    }
}
