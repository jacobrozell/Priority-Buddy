import SwiftUI

struct CategoryDetailScreen: View {
    @EnvironmentObject private var session: AppSession
    let categoryID: UUID
    @State private var showAdd = false
    @State private var checkIn = false
    @State private var swapBacklogID: UUID?
    @State private var stuckSwapItemID: UUID?
    @State private var dismissedStuckIDs: Set<UUID> = []
    @State private var editing: ItemEditTarget?
    @State private var pendingDelete: FocusItem?
    @State private var showEditCategory = false
    @State private var showCompleted = false

    private var category: FocusCategory? {
        session.snapshot.categories.first { $0.id == categoryID }
    }

    var body: some View {
        Group {
            if let category {
                content(category)
            } else {
                Text("Category missing")
                    .foregroundStyle(Color.pbTextSecondary)
            }
        }
    }

    private func visibleStuckItem(in category: FocusCategory) -> FocusItem? {
        FocusListLogic.stuckActiveItems(
            in: category,
            checkIns: session.snapshot.checkIns
        )
        .first { !dismissedStuckIDs.contains($0.id) }
    }

    @ViewBuilder
    private func content(_ category: FocusCategory) -> some View {
        ScrollView {
            ReadableColumn {
                VStack(alignment: .leading, spacing: Spacing.l) {
                    HStack {
                        SlotDots(filled: category.activeItems.count, total: session.slotCount.rawValue)
                        Spacer()
                        Button("Check in") { checkIn = true }
                            .buttonStyle(.borderedProminent)
                    }

                    if let stuck = visibleStuckItem(in: category) {
                        StuckFocusBanner(
                            itemTitle: stuck.title,
                            canSwap: !category.backlogItems.isEmpty,
                            onSwap: {
                                if category.backlogItems.isEmpty {
                                    backlog(stuck, in: category)
                                    dismissedStuckIDs.insert(stuck.id)
                                } else {
                                    stuckSwapItemID = stuck.id
                                }
                            },
                            onKeep: { dismissedStuckIDs.insert(stuck.id) }
                        )
                    }

                    section(title: "Shortlist", items: category.activeItems, category: category, empty: "Name up to \(session.slotCount.rawValue) things you’re focused on right now — what you’ll see when the urge hits.")
                    section(title: "Backlog", items: category.backlogItems, category: category, empty: "Ideas waiting for a shortlist slot. Swap anytime.")
                    if !category.completedItems.isEmpty {
                        section(title: "Completed", items: category.completedItems, category: category, empty: "", collapsed: true)
                    }
                }
                .padding(.vertical, Spacing.l)
            }
        }
        .tabBarScrollClearance()
        .background(Color.pbBackground)
        .navigationTitle(category.name)
        .shortHeightNavigationTitle()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showEditCategory = true
                } label: {
                    Image(systemName: "pencil")
                }
                .accessibilityLabel("Edit category")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAdd = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add focus item")
            }
        }
        .sheet(isPresented: $showEditCategory) {
            NewCategorySheet(existing: category)
        }
        .sheet(isPresented: $showAdd) {
            AddItemSheet(categoryID: category.id)
        }
        .sheet(item: $editing) { target in
            AddItemSheet(categoryID: target.categoryID, item: target.item)
        }
        .sheet(isPresented: $checkIn) {
            CheckInSheet(category: category)
        }
        .sheet(isPresented: Binding(
            get: { swapBacklogID != nil },
            set: { if !$0 { swapBacklogID = nil } }
        )) {
            if let backlogID = swapBacklogID {
                SwapSheet(category: category, backlogID: backlogID)
            }
        }
        .sheet(isPresented: Binding(
            get: { stuckSwapItemID != nil },
            set: { if !$0 { stuckSwapItemID = nil } }
        )) {
            if let stuckID = stuckSwapItemID {
                StuckSwapSheet(category: category, stuckActiveID: stuckID)
            }
        }
        .confirmationDialog(
            "Delete \(pendingDelete?.title ?? "this item")?",
            isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let item = pendingDelete {
                    delete(item, in: category)
                }
                pendingDelete = nil
            }
            Button("Cancel", role: .cancel) { pendingDelete = nil }
        } message: {
            Text("It leaves this category.")
        }
    }

    private func section(
        title: String,
        items: [FocusItem],
        category: FocusCategory,
        empty: String,
        collapsed: Bool = false
    ) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            if collapsed {
                DisclosureGroup(isExpanded: $showCompleted) {
                    itemCard(title: title, items: items, category: category, empty: empty)
                } label: {
                    SectionHeader(title: "\(title) · \(items.count)")
                }
                .tint(Color.pbTextPrimary)
            } else {
                SectionHeader(title: title)
                itemCard(title: title, items: items, category: category, empty: empty)
            }
        }
    }

    private func itemCard(
        title: String,
        items: [FocusItem],
        category: FocusCategory,
        empty: String
    ) -> some View {
        Card {
                if items.isEmpty {
                    Text(empty).foregroundStyle(Color.pbTextSecondary)
                } else {
                    VStack(alignment: .leading, spacing: Spacing.s) {
                        ForEach(items) { item in
                            HStack(alignment: .top, spacing: Spacing.s) {
                                if title == "Shortlist" {
                                    Image(systemName: "line.3.horizontal")
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(Color.pbTextSecondary)
                                        .frame(width: 44, height: 44)
                                        .accessibilityLabel("Reorder \(item.title)")
                                        .draggable(item.id.uuidString)
                                }
                                Button {
                                    editing = ItemEditTarget(categoryID: category.id, item: item)
                                } label: {
                                    FocusItemRow(
                                        item: item,
                                        detailLine: FocusItemDetail.deadlineLine(for: item),
                                        reminderLine: FocusItemDetail.reminderLine(for: item),
                                        caption: FocusItemCaption.line(
                                            for: item,
                                            checkIns: session.snapshot.checkIns
                                        ),
                                        streakLine: FocusItemDetail.streakLine(
                                            for: item,
                                            categoryID: category.id,
                                            checkIns: session.snapshot.checkIns
                                        )
                                    )
                                }
                                .buttonStyle(.plain)
                                .accessibilityHint("Edit deadline, reminder, or notes")
                                if title == "Backlog" {
                                    Button("Promote") {
                                        promote(item, in: category)
                                    }
                                    .font(.subheadline.weight(.semibold))
                                    .frame(minHeight: 44)
                                    Menu {
                                        Button("Delete", role: .destructive) { pendingDelete = item }
                                    } label: {
                                        Image(systemName: "ellipsis.circle")
                                            .frame(width: 44, height: 44)
                                    }
                                } else if title == "Completed" {
                                    Menu {
                                        Button("Delete", role: .destructive) { pendingDelete = item }
                                    } label: {
                                        Image(systemName: "ellipsis.circle")
                                            .frame(width: 44, height: 44)
                                    }
                                } else if title == "Shortlist" && item.status == .active {
                                    Menu {
                                        Button("Edit") {
                                            editing = ItemEditTarget(categoryID: category.id, item: item)
                                        }
                                        if let index = items.firstIndex(where: { $0.id == item.id }), index > 0 {
                                            Button("Move up") { move(item, by: -1, in: category) }
                                        }
                                        if let index = items.firstIndex(where: { $0.id == item.id }), index < items.count - 1 {
                                            Button("Move down") { move(item, by: 1, in: category) }
                                        }
                                        Button("Complete") { complete(item, in: category) }
                                        Button("Move to backlog") { backlog(item, in: category) }
                                        Button("Delete", role: .destructive) { pendingDelete = item }
                                    } label: {
                                        Image(systemName: "ellipsis.circle")
                                            .frame(width: 44, height: 44)
                                    }
                                }
                            }
                            .dropDestination(for: String.self) { dropped, _ in
                                guard title == "Shortlist",
                                      let raw = dropped.first,
                                      let dragged = UUID(uuidString: raw),
                                      let index = items.firstIndex(where: { $0.id == item.id })
                                else { return false }
                                session.upsertCategory(
                                    FocusListLogic.moveActiveItem(id: dragged, toIndex: index, in: category)
                                )
                                return true
                            }
                            if item.id != items.last?.id {
                                Divider()
                            }
                        }
                    }
                }
            }
        }

    private func move(_ item: FocusItem, by offset: Int, in category: FocusCategory) {
        session.upsertCategory(FocusListLogic.moveActiveItem(id: item.id, by: offset, in: category))
    }

    private func delete(_ item: FocusItem, in category: FocusCategory) {
        if case .success(let updated) = FocusListLogic.removeItem(id: item.id, in: category) {
            session.upsertCategory(updated)
        }
    }

    private func promote(_ item: FocusItem, in category: FocusCategory) {
        if category.isFull(slotCount: session.slotCount) {
            swapBacklogID = item.id
            return
        }
        switch FocusListLogic.promoteBacklogToActive(
            backlogID: item.id,
            replacingActiveID: nil,
            in: category,
            slotCount: session.slotCount
        ) {
        case .success(let updated):
            session.upsertCategory(updated)
        case .failure:
            swapBacklogID = item.id
        }
    }

    private func complete(_ item: FocusItem, in category: FocusCategory) {
        if case .success(let updated) = FocusListLogic.completeItem(id: item.id, in: category) {
            session.upsertCategory(updated)
        }
    }

    private func backlog(_ item: FocusItem, in category: FocusCategory) {
        if case .success(let updated) = FocusListLogic.moveToBacklog(id: item.id, in: category) {
            session.upsertCategory(updated)
        }
    }
}
