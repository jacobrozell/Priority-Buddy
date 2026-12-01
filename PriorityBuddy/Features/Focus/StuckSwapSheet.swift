import SwiftUI

/// Pick a backlog item to take the stuck active item’s shortlist slot.
struct StuckSwapSheet: View {
    @EnvironmentObject private var session: AppSession
    @Environment(\.dismiss) private var dismiss
    let category: FocusCategory
    let stuckActiveID: UUID

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Choose a backlog idea to take this shortlist slot. The current focus item moves to backlog.")
                        .foregroundStyle(Color.pbTextSecondary)
                }
                Section("Promote from backlog") {
                    ForEach(category.backlogItems) { item in
                        Button {
                            swap(with: item.id)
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

    private func swap(with backlogID: UUID) {
        switch FocusListLogic.swapActiveWithBacklog(
            activeID: stuckActiveID,
            backlogID: backlogID,
            in: category
        ) {
        case .success(let updated):
            session.upsertCategory(updated)
            dismiss()
        case .failure:
            dismiss()
        }
    }
}
