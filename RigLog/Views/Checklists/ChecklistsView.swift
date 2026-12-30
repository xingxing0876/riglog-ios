import SwiftData
import SwiftUI

struct ChecklistsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TripChecklist.sortOrder) private var checklists: [TripChecklist]

    @State private var showAdd = false

    var body: some View {
        NavigationStack {
            Group {
                if checklists.isEmpty {
                    EmptyStateView(
                        symbolName: "checklist",
                        title: "No Checklists Yet",
                        message: "Create a trip or seasonal list, or restore the starter RV checklists.",
                        primaryTitle: "Create Checklist",
                        primaryAction: { showAdd = true },
                        secondaryTitle: "Restore Starter Lists",
                        secondaryAction: restoreStarters
                    )
                } else {
                    List {
                        Section {
                            Text("Tap an item to check it off. Reset a list after the trip so it is ready next time.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }

                        Section("Trip & Seasonal") {
                            ForEach(checklists, id: \.id) { checklist in
                                NavigationLink {
                                    ChecklistDetailView(checklist: checklist)
                                } label: {
                                    ChecklistRow(checklist: checklist)
                                }
                            }
                            .onDelete(perform: delete)
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Checklists")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showAdd = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Create Checklist")
                }
            }
            .sheet(isPresented: $showAdd) {
                ChecklistFormView()
            }
        }
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(checklists[index])
        }
        RigLogPersistence.save(modelContext)
    }

    private func restoreStarters() {
        ChecklistSeeder.seedIfNeeded(context: modelContext)
    }
}

struct ChecklistRow: View {
    let checklist: TripChecklist

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: checklist.iconName)
                .font(.title2)
                .foregroundStyle(RigLogTheme.accent)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 6) {
                Text(checklist.title)
                    .font(.headline)
                if !checklist.subtitle.isEmpty {
                    Text(checklist.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(checklist.progress.label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            ChecklistProgressRing(
                fraction: checklist.progress.fraction,
                isComplete: checklist.progress.isComplete
            )
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}
