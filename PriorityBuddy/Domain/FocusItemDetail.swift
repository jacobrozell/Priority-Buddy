import Foundation

public enum FocusItemDetail {
    public struct Stats: Equatable, Sendable {
        public var timesTouched: Int
        public var lastTouched: Date?
        /// Inclusive days from the created day through completion, or today.
        public var daysOnList: Int
    }

    public static func stats(
        for item: FocusItem,
        checkIns: [CategoryCheckIn],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Stats {
        let touches = checkIns.filter { $0.touchedItemIDs.contains(item.id) }
        let last = touches
            .map(\.dayKey)
            .sorted()
            .last
            .flatMap { CheckInLogic.date(fromDayKey: $0, calendar: calendar) }
        let start = calendar.startOfDay(for: item.createdAt)
        let end = calendar.startOfDay(for: item.completedAt ?? now)
        let span = calendar.dateComponents([.day], from: start, to: end).day ?? 0
        return Stats(
            timesTouched: touches.count,
            lastTouched: last,
            daysOnList: max(1, span + 1)
        )
    }

    /// Quiet due line. Nil when the item has no deadline. Past dates stay factual.
    public static func deadlineLine(
        for item: FocusItem,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> String? {
        guard let deadline = item.deadline else { return nil }
        let day = calendar.startOfDay(for: deadline)
        let today = calendar.startOfDay(for: now)
        let days = calendar.dateComponents([.day], from: today, to: day).day ?? 0
        if days == 0 { return "Due today" }
        if days == 1 { return "Due tomorrow" }
        if days < 0 {
            return "Was due \(dayLabel(day, now: now, calendar: calendar))"
        }
        return "Due \(dayLabel(day, now: now, calendar: calendar))"
    }

    private static func dayLabel(_ day: Date, now: Date, calendar: Calendar) -> String {
        if calendar.component(.year, from: day) == calendar.component(.year, from: now) {
            return day.formatted(.dateTime.month(.abbreviated).day())
        }
        return day.formatted(date: .abbreviated, time: .omitted)
    }

    /// Card line. Nil when streaks are off, or the run is still zero.
    public static func streakLine(
        for item: FocusItem,
        categoryID: UUID,
        checkIns: [CategoryCheckIn],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> String? {
        guard item.streaksEnabled else { return nil }
        let count = CheckInLogic.itemStreak(
            itemID: item.id,
            categoryID: categoryID,
            checkIns: checkIns,
            endingOn: CheckInLogic.dayKey(for: now, calendar: calendar),
            calendar: calendar
        )
        guard count > 0 else { return nil }
        return count == 1 ? "1-day streak" : "\(count)-day streak"
    }

    public static func reminderLine(for item: FocusItem) -> String? {
        guard let when = item.reminderAt else { return nil }
        return "Remind \(when.formatted(date: .abbreviated, time: .shortened))"
    }

    public static func statsLine(
        for item: FocusItem,
        checkIns: [CategoryCheckIn],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> String {
        let stats = stats(for: item, checkIns: checkIns, now: now, calendar: calendar)
        let times = stats.timesTouched == 1 ? "1 check-in" : "\(stats.timesTouched) check-ins"
        let last: String
        if let date = stats.lastTouched {
            last = "Last \(date.formatted(date: .abbreviated, time: .omitted))"
        } else {
            last = "No check-in yet"
        }
        let days = stats.daysOnList == 1 ? "1 day on the list" : "\(stats.daysOnList) days on the list"
        return "\(times) · \(last) · \(days)"
    }
}
