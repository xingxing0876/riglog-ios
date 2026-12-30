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
    @State private var hasAttemptedSubmit = false
    @State private var titleTouched = false
    @State private var formReady = false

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
                        .onChange(of: title) { _, _ in
                            if formReady { titleTouched = true }
                        }
                    ValidationMessageText(
                        message: FormValidationDisplay.message(
                            for: InputValidator.validateRequiredTitle(title, maxLength: InputValidator.maxChecklistTitleLength, fieldName: "Checklist title"),
                            value: title,
                            required: true,
                            touched: titleTouched,
                            submitted: hasAttemptedSubmit
                        )
                    )
                    TextField("Subtitle", text: $subtitle)
                    Picker("Icon", selection: $iconName) {
                        ForEach(iconChoices, id: \.self) { symbol in
                            Label(symbol, systemImage: symbol).tag(symbol)
                        }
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
            .rigLogKeyboardDismiss()
            .onAppear {
                populate()
                formReady = true
            }
        }
    }

    private func populate() {
        guard let checklist else { return }
        title = checklist.title
        subtitle = checklist.subtitle
        iconName = checklist.iconName
    }

    private var canSave: Bool {
        InputValidator.validateRequiredTitle(title, maxLength: InputValidator.maxChecklistTitleLength, fieldName: "Checklist title").isValid
    }

    private func save() {
        hasAttemptedSubmit = true
        guard canSave else { return }
        let trimmed = InputValidator.trimmed(title)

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
