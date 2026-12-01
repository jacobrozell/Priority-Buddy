import Foundation

public enum CheckInDayMark: Equatable, Sendable {
    /// `didSomething` or `skipped` for the filtered scope.
    case present
    /// Only `notToday` (no present check-in that day).
    case softMiss
    /// No check-in.
    case empty
}

public enum CheckInLogic {

    public static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        let y = comps.year ?? 0
        let m = comps.month ?? 0
        let d = comps.day ?? 0
        return String(format: "%04d-%02d-%02d", y, m, d)
    }

    public static func date(fromDayKey key: String, calendar: Calendar = .current) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var comps = DateComponents()
        comps.year = parts[0]
        comps.month = parts[1]
        comps.day = parts[2]
        return calendar.date(from: comps)
    }

    public static func upsert(
        categoryID: UUID,
        dayKey: String,
        outcome: CheckInOutcome,
        touchedItemIDs: [UUID] = [],
        note: String? = nil,
        into checkIns: [CategoryCheckIn],
        now: Date = Date()
    ) -> [CategoryCheckIn] {
        var result = checkIns
        if let index = result.firstIndex(where: { $0.categoryID == categoryID && $0.dayKey == dayKey }) {
            result[index].outcome = outcome
            result[index].touchedItemIDs = touchedItemIDs
            result[index].note = note?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
            result[index].updatedAt = now
            return result
        }
        result.append(
            CategoryCheckIn(
                categoryID: categoryID,
                dayKey: dayKey,
                outcome: outcome,
                touchedItemIDs: touchedItemIDs,
                note: note?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty,
                updatedAt: now
            )
        )
        return result
    }

    public static func checkIn(
        for categoryID: UUID,
        dayKey: String,
        in checkIns: [CategoryCheckIn]
    ) -> CategoryCheckIn? {
        checkIns.first { $0.categoryID == categoryID && $0.dayKey == dayKey }
    }

    public static func pendingCategoryIDs(
        categories: [FocusCategory],
        checkIns: [CategoryCheckIn],
        dayKey: String
    ) -> [UUID] {
        let done = Set(
            checkIns
                .filter { $0.dayKey == dayKey }
                .map(\.categoryID)
        )
        return categories
            .sorted { $0.sortIndex < $1.sortIndex }
            .map(\.id)
            .filter { !done.contains($0) }
    }

    /// Heatmap mark for a local day. Pass `categoryID` to scope; `nil` = any category.
    public static func dayMark(
        dayKey: String,
        checkIns: [CategoryCheckIn],
        categoryID: UUID? = nil
    ) -> CheckInDayMark {
        let entries = checkIns.filter { entry in
            entry.dayKey == dayKey && (categoryID == nil || entry.categoryID == categoryID)
        }
        if entries.contains(where: { $0.outcome == .didSomething || $0.outcome == .skipped }) {
            return .present
        }
        if entries.contains(where: { $0.outcome == .notToday }) {
            return .softMiss
        }
        return .empty
    }

    /// Distinct local days in the current week (locale `firstWeekday`) with a present check-in.
    public static func presentDaysThisWeek(
        checkIns: [CategoryCheckIn],
        categoryID: UUID? = nil,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        guard let weekInterval = calendar.dateInterval(of: .weekOfYear, for: now) else { return 0 }
        let startKey = dayKey(for: weekInterval.start, calendar: calendar)
        let endKey = dayKey(for: now, calendar: calendar)
        let keys = Set(
            checkIns
                .filter { entry in
                    (categoryID == nil || entry.categoryID == categoryID)
                        && (entry.outcome == .didSomething || entry.outcome == .skipped)
                        && entry.dayKey >= startKey
                        && entry.dayKey <= endKey
                }
                .map(\.dayKey)
        )
        return keys.count
    }

    /// Never-miss-twice: one gap pauses; two consecutive misses end the run.
    /// `didSomething` and `skipped` count as present; `notToday` and no entry are misses.
    /// Today with no check-in yet is skipped (not a miss) so the streak can still show yesterday’s run.
    public static func streak(
        categoryID: UUID,
        checkIns: [CategoryCheckIn],
        endingOn dayKey: String,
        calendar: Calendar = .current
    ) -> Int {
        let byDay = Dictionary(
            uniqueKeysWithValues: checkIns
                .filter { $0.categoryID == categoryID }
                .map { ($0.dayKey, $0) }
        )

        guard var cursor = date(fromDayKey: dayKey, calendar: calendar) else { return 0 }
        var streak = 0
        var consecutiveMisses = 0

        for _ in 0..<366 {
            let key = Self.dayKey(for: cursor, calendar: calendar)
            let outcome = byDay[key]?.outcome

            if key == dayKey && outcome == nil {
                guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
                cursor = previous
                continue
            }

            switch outcome {
            case .didSomething, .skipped:
                streak += 1
                consecutiveMisses = 0
            case .notToday, .none:
                consecutiveMisses += 1
                if consecutiveMisses >= 2 {
                    return streak
                }
            }

            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }

    /// Solid when this item was touched. Ring when the category was checked in without it. Hollow when nobody checked in.
    public static func itemDayMark(
        itemID: UUID,
        categoryID: UUID,
        dayKey: String,
        checkIns: [CategoryCheckIn]
    ) -> CheckInDayMark {
        let entries = checkIns.filter { $0.categoryID == categoryID && $0.dayKey == dayKey }
        if entries.contains(where: { $0.touchedItemIDs.contains(itemID) }) {
            return .present
        }
        return entries.isEmpty ? .empty : .softMiss
    }

    /// Same never-miss-twice rule as a category, counting only days this item was touched.
    /// Today with no check-in yet is not a miss.
    public static func itemStreak(
        itemID: UUID,
        categoryID: UUID,
        checkIns: [CategoryCheckIn],
        endingOn dayKey: String,
        calendar: Calendar = .current
    ) -> Int {
        let byDay = Dictionary(grouping: checkIns.filter { $0.categoryID == categoryID }, by: \.dayKey)
        guard var cursor = date(fromDayKey: dayKey, calendar: calendar) else { return 0 }
        var streak = 0
        var consecutiveMisses = 0

        for _ in 0..<366 {
            let key = Self.dayKey(for: cursor, calendar: calendar)
            let entries = byDay[key] ?? []
            let touched = entries.contains { $0.touchedItemIDs.contains(itemID) }

            if key == dayKey && entries.isEmpty {
                guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
                cursor = previous
                continue
            }

            if touched {
                streak += 1
                consecutiveMisses = 0
            } else {
                consecutiveMisses += 1
                if consecutiveMisses >= 2 {
                    return streak
                }
            }

            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
