import SwiftData
import SwiftUI

struct ChecklistFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \TripChecklist.sortOrder) private var checklists: [TripChecklist]

    var checklist: TripChecklist?

    @State private var title = ""
    @State private var subtitle = ""
    @State private var iconName = "checklist"
    @State private var validationMessage: String?

    private let iconChoices = [
        "checklist",
        "checkmark.shield.fill",
        "tent.fill",
        "arrow.right.circle.fill",
        "snowflake",
        "wrench.and.screwdriver.fill",
        "drop.fill",
        "flame.fill"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Checklist") {
                    TextField("Title", text: $title)
                    TextField("Subtitle", text: $subtitle)
                    Picker("Icon", selection: $iconName) {
                        ForEach(iconChoices, id: \.self) { symbol in
                            Label(symbol, systemImage: symbol).tag(symbol)
                        }
                    }
                }

                if let validationMessage {
                    Section {
                        Text(validationMessage).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(checklist == nil ? "New Checklist" : "Edit Checklist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
            .onAppear(perform: populate)
        }
    }

    private func populate() {
        guard let checklist else { return }
        title = checklist.title
        subtitle = checklist.subtitle
        iconName = checklist.iconName
    }

    private func save() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            validationMessage = "Enter a checklist title."
            return
        }

        let target = checklist ?? TripChecklist(
            title: trimmed,
            iconName: iconName,
            subtitle: subtitle.trimmingCharacters(in: .whitespacesAndNewlines),
            sortOrder: (checklists.map(\.sortOrder).max() ?? -1) + 1
        )
        if checklist == nil {
            modelContext.insert(target)
        }
        target.title = trimmed
        target.subtitle = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        target.iconName = iconName

        RigLogPersistence.save(modelContext)
        dismiss()
    }
}
