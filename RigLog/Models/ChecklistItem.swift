import Foundation
import SwiftData

@Model
final class ChecklistItem {
    var id: UUID = UUID()
    var title: String = ""
    var isChecked: Bool = false
    var sortOrder: Int = 0
    var checklist: TripChecklist?

    init(
        id: UUID = UUID(),
        title: String = "",
        isChecked: Bool = false,
        sortOrder: Int = 0,
        checklist: TripChecklist? = nil
    ) {
        self.id = id
        self.title = title
        self.isChecked = isChecked
        self.sortOrder = sortOrder
        self.checklist = checklist
    }
}
