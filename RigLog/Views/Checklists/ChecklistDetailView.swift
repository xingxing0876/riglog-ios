import SwiftData
import SwiftUI

struct ChecklistDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var checklist: TripChecklist

    @State private var showEditor = false
    @State private var showAddItem = false
    @State private var newItemTitle = ""
    @State private var confirmReset = false
    @State private var confirmDelete = false
    @State private var itemValidationMessage: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Section {
                HStack(alignment: .center, spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        if !checklist.subtitle.isEmpty {
                            Text(checklist.subtitle)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Text(checklist.progress.label)
                            .font(.subheadline.weight(.semibold))
                    }
                    Spacer(minLength: 8)
                    ChecklistProgressRing(
                        fraction: checklist.progress.fraction,
                        isComplete: checklist.progress.isComplete,
                        size: 64
                    )
                }
                .padding(.vertical, 4)

                Button("Reset Checklist", systemImage: "arrow.counterclockwise") {
                    confirmReset = true
                }
            }

            Section("Items") {
                if checklist.sortedItems.isEmpty {
                    Text("No items yet. Add the steps you actually use.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(checklist.sortedItems, id: \.id) { item in
                        Button {
                            item.isChecked.toggle()
                            RigLogPersistence.save(modelContext)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(item.isChecked ? RigLogTheme.forest : .secondary)
                                    .font(.title3)
                                Text(item.title)
                                    .foregroundStyle(.primary)
                                    .strikethrough(item.isChecked, color: .secondary)
                                Spacer()
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(item.title)
                        .accessibilityValue(item.isChecked ? "Completed" : "Not completed")
                        .accessibilityAddTraits(.isButton)
                    }
                    .onDelete(perform: deleteItems)
                    .onMove(perform: moveItems)
                }
            }

            Section {
                Button("Add Item", systemImage: "plus") {
                    newItemTitle = ""
                    showAddItem = true
                }
                Button("Delete Checklist", role: .destructive) {
                    confirmDelete = true
                }
            }
        }
        .navigationTitle(checklist.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                EditButton()
            }
            ToolbarItem(placement: .secondaryAction) {
                Button("Edit") { showEditor = true }
            }
        }
        .sheet(isPresented: $showEditor) {
            ChecklistFormView(checklist: checklist)
        }
        .alert("Add Item", isPresented: $showAddItem) {
            TextField("Item title", text: $newItemTitle)
            Button("Add") { addItem() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Item titles are required and can be up to 120 characters.")
        }
        .alert("Check Item Title", isPresented: Binding(
            get: { itemValidationMessage != nil },
            set: { if !$0 { itemValidationMessage = nil } }
        )) {
            Button("OK", role: .cancel) { itemValidationMessage = nil }
        } message: {
            Text(itemValidationMessage ?? "")
        }
        .alert("Reset this checklist?", isPresented: $confirmReset) {
            Button("Reset Checklist", role: .destructive) {
                checklist.resetChecks()
                RigLogPersistence.save(modelContext)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("All items will be unchecked so you can reuse this list on the next trip.")
        }
        .confirmationDialog("Delete this checklist?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete Checklist", role: .destructive) {
                modelContext.delete(checklist)
                RigLogPersistence.save(modelContext)
                dismiss()
            }
        }
    }

    private func addItem() {
        let outcome = InputValidator.validateRequiredTitle(
            newItemTitle,
            maxLength: InputValidator.maxChecklistItemTitleLength,
            fieldName: "Item title"
        )
        guard outcome.isValid else {
            itemValidationMessage = outcome.message
            return
        }
        let trimmed = InputValidator.trimmed(newItemTitle)
        let nextOrder = (checklist.itemList.map(\.sortOrder).max() ?? -1) + 1
        let item = ChecklistItem(title: trimmed, sortOrder: nextOrder, checklist: checklist)
        modelContext.insert(item)
        RigLogPersistence.save(modelContext)
        newItemTitle = ""
    }

    private func deleteItems(at offsets: IndexSet) {
        let sorted = checklist.sortedItems
        for index in offsets {
            modelContext.delete(sorted[index])
        }
        RigLogPersistence.save(modelContext)
    }

    private func moveItems(from source: IndexSet, to destination: Int) {
        var sorted = checklist.sortedItems
        sorted.move(fromOffsets: source, toOffset: destination)
        for (index, item) in sorted.enumerated() {
            item.sortOrder = index
        }
        RigLogPersistence.save(modelContext)
    }
}
