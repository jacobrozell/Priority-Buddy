import Foundation

/// Pure mutations for capped focus lists. Adapted from Name10Things bucket logic
/// for 3/5 slots, tags, and simpler status.
public enum FocusListError: Error, Equatable, Sendable {
    case emptyTitle
    case categoryFull(slotCount: Int)
    case itemNotFound
    case invalidSwap
    case emptyCategoryName

    public var message: String {
        switch self {
        case .emptyTitle:
            return "Give it a name first."
        case .categoryFull(let slotCount):
            return "This shortlist is full at \(slotCount). Complete, swap, or move something to backlog."
        case .itemNotFound:
            return "That focus item no longer exists."
        case .invalidSwap:
            return "That swap isn’t possible right now."
        case .emptyCategoryName:
            return "Name the category first."
        }
    }
}

public enum FocusListLogic {

    /// Consecutive `didSomething` check-ins without a touch before an active item is “stuck.”
    public static let stuckDidSomethingThreshold = 5

    public static func nextSortIndex(in category: FocusCategory) -> Int {
        (category.items.map(\.sortIndex).max() ?? -1) + 1
    }

    /// Active items that never appear in `touchedItemIDs` across the last `threshold`
    /// `didSomething` check-ins for this category (on or after the item’s created day).
    /// Needs a full window of `threshold` check-ins; fewer → not stuck.
    public static func stuckActiveItems(
        in category: FocusCategory,
        checkIns: [CategoryCheckIn],
        threshold: Int = stuckDidSomethingThreshold,
        calendar: Calendar = .current
    ) -> [FocusItem] {
        let didSomething = checkIns
            .filter { $0.categoryID == category.id && $0.outcome == .didSomething }
            .sorted { lhs, rhs in
                if lhs.dayKey != rhs.dayKey { return lhs.dayKey > rhs.dayKey }
                return lhs.updatedAt > rhs.updatedAt
            }

        return category.activeItems.filter { item in
            let createdDay = CheckInLogic.dayKey(for: item.createdAt, calendar: calendar)
            let window = Array(
                didSomething
                    .filter { $0.dayKey >= createdDay }
                    .prefix(threshold)
            )
            guard window.count >= threshold else { return false }
            return !window.contains { $0.touchedItemIDs.contains(item.id) }
        }
    }

    public static func addItem(
        title: String,
        tags: [String] = [],
        notes: String? = nil,
        deadline: Date? = nil,
        reminderAt: Date? = nil,
        streaksEnabled: Bool = false,
        to category: FocusCategory,
        placement: ItemPlacement = .active,
        slotCount: FocusSlotCount,
        now: Date = Date()
    ) -> Result<FocusCategory, FocusListError> {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .failure(.emptyTitle) }
        if placement == .active && category.isFull(slotCount: slotCount) {
            return .failure(.categoryFull(slotCount: slotCount.rawValue))
        }

        var updated = category
        updated.items.append(
            FocusItem(
                title: trimmed,
                notes: notes?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty,
                status: .active,
                placement: placement,
                tags: normalizeTags(tags),
                createdAt: now,
                deadline: deadline,
                reminderAt: reminderAt,
                streaksEnabled: streaksEnabled,
                sortIndex: nextSortIndex(in: category)
            )
        )
        return .success(updated)
    }

    public static func completeItem(
        id: UUID,
        in category: FocusCategory,
        completedAt: Date? = nil,
        now: Date = Date()
    ) -> Result<FocusCategory, FocusListError> {
        guard let index = category.items.firstIndex(where: { $0.id == id }) else {
            return .failure(.itemNotFound)
        }
        var updated = category
        updated.items[index].status = .completed
        updated.items[index].completedAt = completedAt ?? now
        return .success(updated)
    }

    public static func moveToBacklog(
        id: UUID,
        in category: FocusCategory
    ) -> Result<FocusCategory, FocusListError> {
        guard let index = category.items.firstIndex(where: { $0.id == id }) else {
            return .failure(.itemNotFound)
        }
        guard category.items[index].status == .active else { return .failure(.invalidSwap) }
        var updated = category
        updated.items[index].placement = .backlog
        return .success(updated)
    }

    public static func swapActiveWithBacklog(
        activeID: UUID,
        backlogID: UUID,
        in category: FocusCategory
    ) -> Result<FocusCategory, FocusListError> {
        guard
            let activeIndex = category.items.firstIndex(where: { $0.id == activeID }),
            let backlogIndex = category.items.firstIndex(where: { $0.id == backlogID })
        else { return .failure(.itemNotFound) }

        let activeItem = category.items[activeIndex]
        let backlogItem = category.items[backlogIndex]
        guard activeItem.status.isFocusable, activeItem.placement == .active else {
            return .failure(.invalidSwap)
        }
        guard backlogItem.status.isFocusable, backlogItem.placement == .backlog else {
            return .failure(.invalidSwap)
        }

        var updated = category
        updated.items[activeIndex].placement = .backlog
        updated.items[backlogIndex].placement = .active
        let activeSort = activeItem.sortIndex
        updated.items[backlogIndex].sortIndex = activeSort
        updated.items[activeIndex].sortIndex = backlogItem.sortIndex
        return .success(updated)
    }

    public static func promoteBacklogToActive(
        backlogID: UUID,
        replacingActiveID: UUID?,
        in category: FocusCategory,
        slotCount: FocusSlotCount
    ) -> Result<FocusCategory, FocusListError> {
        guard let backlogIndex = category.items.firstIndex(where: { $0.id == backlogID }) else {
            return .failure(.itemNotFound)
        }
        let backlogItem = category.items[backlogIndex]
        guard backlogItem.status.isFocusable, backlogItem.placement == .backlog else {
            return .failure(.invalidSwap)
        }

        if let replacingActiveID {
            return swapActiveWithBacklog(
                activeID: replacingActiveID,
                backlogID: backlogID,
                in: category
            )
        }

        guard !category.isFull(slotCount: slotCount) else {
            return .failure(.categoryFull(slotCount: slotCount.rawValue))
        }

        var updated = category
        updated.items[backlogIndex].placement = .active
        return .success(updated)
    }

    public static func updateItem(
        id: UUID,
        title: String,
        notes: String?,
        tags: [String],
        deadline: Date? = nil,
        reminderAt: Date? = nil,
        streaksEnabled: Bool? = nil,
        in category: FocusCategory
    ) -> Result<FocusCategory, FocusListError> {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .failure(.emptyTitle) }
        guard let index = category.items.firstIndex(where: { $0.id == id }) else {
            return .failure(.itemNotFound)
        }
        var updated = category
        updated.items[index].title = trimmed
        updated.items[index].notes = notes?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        updated.items[index].tags = normalizeTags(tags)
        updated.items[index].deadline = deadline
        updated.items[index].reminderAt = reminderAt
        if let streaksEnabled {
            updated.items[index].streaksEnabled = streaksEnabled
        }
        return .success(updated)
    }

    /// Rewrites active `sortIndex` so `id` lands at `toIndex`. Other placements stay put.
    public static func moveActiveItem(
        id: UUID,
        toIndex: Int,
        in category: FocusCategory
    ) -> FocusCategory {
        var ordered = category.activeItems
        guard let from = ordered.firstIndex(where: { $0.id == id }) else { return category }
        let destination = min(max(toIndex, 0), ordered.count - 1)
        guard from != destination else { return category }
        let moved = ordered.remove(at: from)
        ordered.insert(moved, at: destination)
        var updated = category
        for (index, item) in ordered.enumerated() {
            if let slot = updated.items.firstIndex(where: { $0.id == item.id }) {
                updated.items[slot].sortIndex = index
            }
        }
        return updated
    }

    public static func moveActiveItem(
        id: UUID,
        by offset: Int,
        in category: FocusCategory
    ) -> FocusCategory {
        guard let index = category.activeItems.firstIndex(where: { $0.id == id }) else { return category }
        return moveActiveItem(id: id, toIndex: index + offset, in: category)
    }

    public static func removeItem(
        id: UUID,
        in category: FocusCategory
    ) -> Result<FocusCategory, FocusListError> {
        guard category.items.contains(where: { $0.id == id }) else {
            return .failure(.itemNotFound)
        }
        var updated = category
        updated.items.removeAll { $0.id == id }
        return .success(updated)
    }

    /// When shrinking 5 → 3 (or any smaller cap), keep the first `newCount` actives by sort order; demote the rest.
    public static func applySlotCount(
        _ newCount: FocusSlotCount,
        to category: FocusCategory
    ) -> FocusCategory {
        let actives = category.activeItems
        guard actives.count > newCount.rawValue else { return category }

        let keepIDs = Set(actives.prefix(newCount.rawValue).map(\.id))
        var updated = category
        for index in updated.items.indices {
            let item = updated.items[index]
            if item.status == .active,
               item.placement == .active,
               !keepIDs.contains(item.id) {
                updated.items[index].placement = .backlog
            }
        }
        return updated
    }

    public static func applySlotCountToAll(
        _ newCount: FocusSlotCount,
        categories: [FocusCategory]
    ) -> [FocusCategory] {
        categories.map { applySlotCount(newCount, to: $0) }
    }

    public static func normalizeTags(_ tags: [String]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        for raw in tags {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            let key = trimmed.lowercased()
            guard !seen.contains(key) else { continue }
            seen.insert(key)
            if let preset = PresetTag(rawValue: key) {
                result.append(preset.rawValue)
            } else {
                result.append(trimmed)
            }
        }
        return result
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
