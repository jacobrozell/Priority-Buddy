import SwiftUI

struct SwapSheet: View {
    @EnvironmentObject private var session: AppSession
    @Environment(\.dismiss) private var dismiss
    let category: FocusCategory
    let backlogID: UUID

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Your shortlist is full. Choose which focus item moves to backlog so this one can take its slot.")
                        .foregroundStyle(Color.pbTextSecondary)
                }
                Section("Move to backlog") {
                    ForEach(category.activeItems) { item in
                        Button {
                            swap(replacing: item.id)
                        } label: {
                            Text(item.title)
                                .foregroundStyle(Color.pbTextPrimary)
                        }
                    }
                }
            }
            .navigationTitle("Swap shortlist")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func swap(replacing activeID: UUID) {
        switch FocusListLogic.promoteBacklogToActive(
            backlogID: backlogID,
            replacingActiveID: activeID,
            in: category,
            slotCount: session.slotCount
        ) {
        case .success(let updated):
            session.upsertCategory(updated)
            dismiss()
        case .failure:
            dismiss()
        }
    }
}
