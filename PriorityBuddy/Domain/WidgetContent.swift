import Foundation

public struct WidgetTitle: Equatable, Sendable {
    public var title: String
    public var isProductive: Bool

    public init(title: String, isProductive: Bool) {
        self.title = title
        self.isProductive = isProductive
    }
}

public struct WidgetGlance: Equatable, Sendable {
    public var categoryID: UUID?
    public var categoryName: String
    public var symbolName: String
    public var emoji: String?
    public var accentColorName: String
    public var titles: [WidgetTitle]
    public var filled: Int
    public var total: Int
    public var checkedIn: Bool

    public init(
        categoryID: UUID?,
        categoryName: String,
        symbolName: String,
        emoji: String? = nil,
        accentColorName: String = "blue",
        titles: [WidgetTitle],
        filled: Int,
        total: Int,
        checkedIn: Bool
    ) {
        self.categoryID = categoryID
        self.categoryName = categoryName
        self.symbolName = symbolName
        self.emoji = emoji
        self.accentColorName = accentColorName
        self.titles = titles
        self.filled = filled
        self.total = total
        self.checkedIn = checkedIn
    }
}

public struct WidgetCheckIn: Equatable, Sendable {
    public var done: Int
    public var total: Int
    public var caption: String

    public init(done: Int, total: Int, caption: String) {
        self.done = done
        self.total = total
        self.caption = caption
    }
}

public enum WidgetContent {
    /// `selectedCategoryID == nil` is “Today’s top”: first category still pending today, else the first category.
    public static func glance(
        snapshot: AppSnapshot,
        selectedCategoryID: UUID?,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> WidgetGlance {
        let today = CheckInLogic.dayKey(for: now, calendar: calendar)
        let categories = snapshot.categories.sorted { $0.sortIndex < $1.sortIndex }
        let total = snapshot.preferences.slotCount.rawValue
        let category: FocusCategory?
        if let selectedCategoryID, let match = categories.first(where: { $0.id == selectedCategoryID }) {
            category = match
        } else {
            let pending = Set(
                CheckInLogic.pendingCategoryIDs(
                    categories: categories,
                    checkIns: snapshot.checkIns,
                    dayKey: today
                )
            )
            category = categories.first { pending.contains($0.id) } ?? categories.first
        }

        guard let category else {
            return WidgetGlance(
                categoryID: nil,
                categoryName: "Priorities",
                symbolName: "target",
                emoji: nil,
                accentColorName: "blue",
                titles: [],
                filled: 0,
                total: total,
                checkedIn: false
            )
        }

        let titles = category.activeItems.map {
            WidgetTitle(title: $0.title, isProductive: $0.isProductive)
        }
        let checkedIn = CheckInLogic.checkIn(
            for: category.id,
            dayKey: today,
            in: snapshot.checkIns
        ) != nil
        return WidgetGlance(
            categoryID: category.id,
            categoryName: category.name,
            symbolName: category.symbolName,
            emoji: category.emoji,
            accentColorName: category.accentColorName,
            titles: titles,
            filled: titles.count,
            total: total,
            checkedIn: checkedIn
        )
    }

    public static func checkIn(
        snapshot: AppSnapshot,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> WidgetCheckIn {
        let today = CheckInLogic.dayKey(for: now, calendar: calendar)
        let total = snapshot.categories.count
        let pending = CheckInLogic.pendingCategoryIDs(
            categories: snapshot.categories,
            checkIns: snapshot.checkIns,
            dayKey: today
        ).count
        let done = max(total - pending, 0)
        let caption: String
        if total == 0 {
            caption = "Add a shortlist"
        } else if done >= total {
            caption = "You’re set"
        } else {
            let left = total - done
            caption = left == 1 ? "1 left today" : "\(left) left today"
        }
        return WidgetCheckIn(done: done, total: total, caption: caption)
    }

    /// One line for the daily notification. Pending shortlist wins; otherwise the day is done.
    public static func dailyNotificationBody(
        snapshot: AppSnapshot,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> String {
        let today = CheckInLogic.dayKey(for: now, calendar: calendar)
        let categories = snapshot.categories.sorted { $0.sortIndex < $1.sortIndex }
        let pending = CheckInLogic.pendingCategoryIDs(
            categories: categories,
            checkIns: snapshot.checkIns,
            dayKey: today
        )
        if let id = pending.first, let category = categories.first(where: { $0.id == id }) {
            if let title = category.activeItems.first?.title {
                return "\(category.name) · \(title)"
            }
            return category.name
        }
        if categories.isEmpty {
            return "Nothing on your shortlist yet"
        }
        return "You’re set"
    }
}
