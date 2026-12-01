import XCTest
@testable import PriorityBuddy

final class FocusItemDetailTests: XCTestCase {
    func testStatsCountTouchesAndDays() {
        let created = CheckInLogic.date(fromDayKey: "2026-11-28")!
        let now = CheckInLogic.date(fromDayKey: "2026-12-01")!
        let item = FocusItem(title: "Hades II", createdAt: created, sortIndex: 0)
        let checkIns = [
            CategoryCheckIn(categoryID: UUID(), dayKey: "2026-11-30", outcome: .didSomething, touchedItemIDs: [item.id]),
            CategoryCheckIn(categoryID: UUID(), dayKey: "2026-12-01", outcome: .didSomething, touchedItemIDs: [item.id]),
            CategoryCheckIn(categoryID: UUID(), dayKey: "2026-12-01", outcome: .didSomething, touchedItemIDs: []),
        ]
        let stats = FocusItemDetail.stats(for: item, checkIns: checkIns, now: now)
        XCTAssertEqual(stats.timesTouched, 2)
        XCTAssertEqual(CheckInLogic.dayKey(for: stats.lastTouched!), "2026-12-01")
        XCTAssertEqual(stats.daysOnList, 4)
    }

    func testDeadlineLineIsAbsentUntilSet() {
        let item = FocusItem(title: "Piranesi", sortIndex: 0)
        let now = CheckInLogic.date(fromDayKey: "2026-12-01")!
        XCTAssertNil(FocusItemDetail.deadlineLine(for: item, now: now))
        XCTAssertNil(FocusItemDetail.reminderLine(for: item))
    }

    func testDeadlineLineTodayTomorrowAndPast() {
        let now = CheckInLogic.date(fromDayKey: "2026-12-01")!
        let today = FocusItem(title: "A", deadline: now, sortIndex: 0)
        let tomorrow = FocusItem(
            title: "B",
            deadline: CheckInLogic.date(fromDayKey: "2026-12-02"),
            sortIndex: 1
        )
        let past = FocusItem(
            title: "C",
            deadline: CheckInLogic.date(fromDayKey: "2026-11-20"),
            sortIndex: 2
        )
        XCTAssertEqual(FocusItemDetail.deadlineLine(for: today, now: now), "Due today")
        XCTAssertEqual(FocusItemDetail.deadlineLine(for: tomorrow, now: now), "Due tomorrow")
        let pastLine = FocusItemDetail.deadlineLine(for: past, now: now)
        XCTAssertTrue(pastLine?.hasPrefix("Was due") == true)
    }

    func testOldItemJSONOmitsOptionalFields() throws {
        let json = """
        {"id":"00000000-0000-0000-0000-000000000001","title":"Hades II","status":"active","placement":"active","tags":[],"createdAt":0,"sortIndex":0}
        """
        let item = try JSONDecoder().decode(FocusItem.self, from: Data(json.utf8))
        XCTAssertNil(item.notes)
        XCTAssertNil(item.deadline)
        XCTAssertNil(item.reminderAt)
        XCTAssertFalse(item.streaksEnabled)
        XCTAssertEqual(item.title, "Hades II")
    }

    func testUpdateStoresAndClearsDeadlineAndReminder() throws {
        var category = FocusCategory(name: "Books")
        category = try FocusListLogic.addItem(title: "Dune", to: category, slotCount: .three).get()
        let id = category.items[0].id
        let due = CheckInLogic.date(fromDayKey: "2026-12-08")!
        let remind = due.addingTimeInterval(9 * 60 * 60)
        category = try FocusListLogic.updateItem(
            id: id,
            title: "Dune",
            notes: nil,
            tags: [],
            deadline: due,
            reminderAt: remind,
            in: category
        ).get()
        XCTAssertEqual(category.items[0].deadline, due)
        XCTAssertEqual(category.items[0].reminderAt, remind)

        category = try FocusListLogic.updateItem(
            id: id,
            title: "Dune",
            notes: nil,
            tags: [],
            in: category
        ).get()
        XCTAssertNil(category.items[0].deadline)
        XCTAssertNil(category.items[0].reminderAt)
    }

    func testItemStreakCountsTouchesAndHidesWhenOff() {
        let now = CheckInLogic.date(fromDayKey: "2026-12-01")!
        let categoryID = UUID()
        let tracked = FocusItem(title: "Hades II", streaksEnabled: true, sortIndex: 0)
        let plain = FocusItem(title: "Balatro", sortIndex: 1)
        let checkIns = ["2026-11-29", "2026-11-30", "2026-12-01"].map { day in
            CategoryCheckIn(
                categoryID: categoryID,
                dayKey: day,
                outcome: .didSomething,
                touchedItemIDs: [tracked.id]
            )
        }
        XCTAssertEqual(
            CheckInLogic.itemStreak(
                itemID: tracked.id,
                categoryID: categoryID,
                checkIns: checkIns,
                endingOn: "2026-12-01"
            ),
            3
        )
        XCTAssertEqual(
            CheckInLogic.itemDayMark(
                itemID: plain.id,
                categoryID: categoryID,
                dayKey: "2026-12-01",
                checkIns: checkIns
            ),
            .softMiss
        )
        XCTAssertEqual(
            FocusItemDetail.streakLine(for: tracked, categoryID: categoryID, checkIns: checkIns, now: now),
            "3-day streak"
        )
        XCTAssertNil(
            FocusItemDetail.streakLine(for: plain, categoryID: categoryID, checkIns: checkIns, now: now)
        )
    }

    func testItemStreakPausesOnOneMiss() {
        let categoryID = UUID()
        let item = FocusItem(title: "Hades II", streaksEnabled: true, sortIndex: 0)
        let checkIns = [
            CategoryCheckIn(categoryID: categoryID, dayKey: "2026-11-28", outcome: .didSomething, touchedItemIDs: [item.id]),
            CategoryCheckIn(categoryID: categoryID, dayKey: "2026-11-29", outcome: .didSomething, touchedItemIDs: [item.id]),
            CategoryCheckIn(categoryID: categoryID, dayKey: "2026-11-30", outcome: .didSomething, touchedItemIDs: []),
        ]
        XCTAssertEqual(
            CheckInLogic.itemStreak(
                itemID: item.id,
                categoryID: categoryID,
                checkIns: checkIns,
                endingOn: "2026-12-01"
            ),
            2
        )
    }

    func testReminderRequestOnlyWhenSetAndInTheFuture() {
        let now = CheckInLogic.date(fromDayKey: "2026-12-01")!
        let soon = now.addingTimeInterval(3 * 60 * 60)
        let past = now.addingTimeInterval(-60)
        let upcoming = FocusItem(title: "Hades II", reminderAt: soon, sortIndex: 0)
        let missed = FocusItem(title: "Balatro", reminderAt: past, sortIndex: 1)
        let plain = FocusItem(title: "Celeste", sortIndex: 2)
        var games = FocusCategory(name: "Games")
        games.items = [upcoming, missed, plain]
        let requests = ItemReminderScheduler.pendingRequests(
            in: AppSnapshot(categories: [games]),
            now: now
        )
        XCTAssertEqual(requests.map(\.identifier), [ItemReminderScheduler.prefix + upcoming.id.uuidString])
    }

    func testGlancePicksThePendingCategory() throws {
        var games = FocusCategory(name: "Games", symbolName: "gamecontroller", sortIndex: 0)
        var books = FocusCategory(name: "Books", symbolName: "book", accentColorName: "teal", emoji: "📚", sortIndex: 1)
        games = try FocusListLogic.addItem(title: "Hades II", to: games, slotCount: .three).get()
        books = try FocusListLogic.addItem(title: "Piranesi", to: books, slotCount: .three).get()
        let now = CheckInLogic.date(fromDayKey: "2026-12-01")!
        let snapshot = AppSnapshot(
            categories: [games, books],
            checkIns: [
                CategoryCheckIn(
                    categoryID: games.id,
                    dayKey: "2026-12-01",
                    outcome: .didSomething,
                    touchedItemIDs: [games.activeItems[0].id]
                )
            ]
        )
        let top = WidgetContent.glance(snapshot: snapshot, selectedCategoryID: nil, now: now)
        XCTAssertEqual(top.categoryName, "Books")
        XCTAssertEqual(top.emoji, "📚")
        XCTAssertEqual(top.accentColorName, "teal")
        XCTAssertEqual(top.titles.map(\.title), ["Piranesi"])
        XCTAssertFalse(top.checkedIn)

        let pinned = WidgetContent.glance(snapshot: snapshot, selectedCategoryID: games.id, now: now)
        XCTAssertEqual(pinned.categoryName, "Games")
        XCTAssertNil(pinned.emoji)
        XCTAssertEqual(pinned.accentColorName, "blue")
        XCTAssertTrue(pinned.checkedIn)

        let status = WidgetContent.checkIn(snapshot: snapshot, now: now)
        XCTAssertEqual(status.done, 1)
        XCTAssertEqual(status.total, 2)
        XCTAssertEqual(status.caption, "1 left today")
        XCTAssertEqual(WidgetContent.dailyNotificationBody(snapshot: snapshot, now: now), "Books · Piranesi")
    }

    func testDailyReminderIsOneRepeatingNotification() {
        var preferences = AppPreferences()
        preferences.reminderEnabled = true
        preferences.reminderMinuteOfDay = 9 * 60
        let on = AppSnapshot(preferences: preferences)
        let requests = ItemReminderScheduler.scheduledRequests(in: on)
        XCTAssertEqual(requests.map(\.identifier), [ItemReminderScheduler.dailyID])
        let trigger = requests[0].trigger as? UNCalendarNotificationTrigger
        XCTAssertEqual(trigger?.repeats, true)
        XCTAssertEqual(trigger?.dateComponents.hour, 9)
        XCTAssertEqual(trigger?.dateComponents.minute, 0)
        XCTAssertEqual(requests[0].content.userInfo["url"] as? String, "prioritybuddy://today")
        XCTAssertEqual(requests[0].content.body, "Nothing on your shortlist yet")

        preferences.reminderEnabled = false
        XCTAssertTrue(ItemReminderScheduler.dailyRequests(in: AppSnapshot(preferences: preferences)).isEmpty)
    }
}
