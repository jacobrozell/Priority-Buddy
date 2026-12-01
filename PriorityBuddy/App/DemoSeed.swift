import Foundation

enum LaunchFlags {
    static let seedDemo = "-seed-demo"
    static let resetOnboarding = "-reset-onboarding"

    static var shouldSeedDemo: Bool {
        ProcessInfo.processInfo.arguments.contains(seedDemo)
    }

    static var shouldResetOnboarding: Bool {
        ProcessInfo.processInfo.arguments.contains(resetOnboarding)
    }

    /// `-screenshot-tab today|focus|category|progress` opens that screen after the demo seed.
    static var screenshotTab: Int {
        switch screenshotTabName {
        case "focus", "category": return 1
        case "progress": return 2
        default: return 0
        }
    }

    static var opensFirstCategory: Bool {
        screenshotTabName == "category"
    }

    /// Store shots of Today keep the glance. The check-in strip sits under the tab bar on a tall phone.
    static var hidesTodayCheckInStrip: Bool {
        screenshotTabName == "today"
    }

    static var isProgressScreenshot: Bool {
        screenshotTabName == "progress"
    }

    private static var screenshotTabName: String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-screenshot-tab"),
              index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }
}

enum DemoSeed {
    static func snapshot(now: Date = Date()) -> AppSnapshot {
        var games = FocusCategory(name: "Games", symbolName: "gamecontroller", sortIndex: 0)
        var books = FocusCategory(name: "Books", symbolName: "book", sortIndex: 1)
        let gameItems: [(String, String?, [String], Bool)] = [
            ("Hades II", "surface", [], true),
            ("Balatro", nil, [PresetTag.fun.rawValue], false),
            ("Celeste", "farewell", [PresetTag.productive.rawValue], false),
        ]
        for (title, notes, tags, streaks) in gameItems {
            if case .success(let updated) = FocusListLogic.addItem(
                title: title,
                tags: tags,
                notes: notes,
                streaksEnabled: streaks,
                to: games,
                placement: .active,
                slotCount: .three,
                now: now
            ) {
                games = updated
            }
        }
        let libraryDue = CheckInLogic.date(fromDayKey: "2026-12-08")
        let bookItems: [(String, String?, Date?)] = [
            ("Project Hail Mary", nil, libraryDue),
            ("Piranesi", nil, nil),
        ]
        for (title, notes, deadline) in bookItems {
            if case .success(let updated) = FocusListLogic.addItem(
                title: title,
                notes: notes,
                deadline: deadline,
                to: books,
                placement: .active,
                slotCount: .three,
                now: now
            ) {
                books = updated
            }
        }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        if let index = games.items.firstIndex(where: { $0.streaksEnabled }) {
            games.items[index].createdAt = calendar.date(byAdding: .day, value: -2, to: today) ?? today
        }
        let hadesID = games.activeItems[0].id
        let checkIns = (0..<3).compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }.map { day in
            CategoryCheckIn(
                categoryID: games.id,
                dayKey: CheckInLogic.dayKey(for: day, calendar: calendar),
                outcome: .didSomething,
                touchedItemIDs: [hadesID]
            )
        }
        return AppSnapshot(
            preferences: AppPreferences(slotCount: .three, hasCompletedOnboarding: true),
            categories: [games, books],
            checkIns: checkIns
        )
    }
}
