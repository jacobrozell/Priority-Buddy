import XCTest
@testable import PriorityBuddy

final class CheckInLogicTests: XCTestCase {
    private var calendar: Calendar!

    override func setUp() {
        super.setUp()
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        cal.firstWeekday = 2 // Monday
        calendar = cal
    }

    func testDayKeyFormatsLocalComponents() {
        let date = calendar.date(from: DateComponents(year: 2026, month: 3, day: 5))!
        XCTAssertEqual(CheckInLogic.dayKey(for: date, calendar: calendar), "2026-03-05")
    }

    func testDateFromDayKeyRoundTrips() {
        let key = "2026-11-30"
        let date = CheckInLogic.date(fromDayKey: key, calendar: calendar)!
        XCTAssertEqual(CheckInLogic.dayKey(for: date, calendar: calendar), key)
    }

    func testDateFromDayKeyRejectsMalformed() {
        XCTAssertNil(CheckInLogic.date(fromDayKey: "2026-11", calendar: calendar))
        XCTAssertNil(CheckInLogic.date(fromDayKey: "not-a-date", calendar: calendar))
    }

    func testUpsertReplacesSameDay() {
        let categoryID = UUID()
        var checkIns: [CategoryCheckIn] = []
        checkIns = CheckInLogic.upsert(
            categoryID: categoryID,
            dayKey: "2026-11-30",
            outcome: .skipped,
            into: checkIns
        )
        checkIns = CheckInLogic.upsert(
            categoryID: categoryID,
            dayKey: "2026-11-30",
            outcome: .didSomething,
            touchedItemIDs: [UUID()],
            into: checkIns
        )
        XCTAssertEqual(checkIns.count, 1)
        XCTAssertEqual(checkIns[0].outcome, .didSomething)
        XCTAssertEqual(checkIns[0].touchedItemIDs.count, 1)
    }

    func testPendingCategories() {
        let a = FocusCategory(name: "A", sortIndex: 0)
        let b = FocusCategory(name: "B", sortIndex: 1)
        let checkIns = [
            CategoryCheckIn(categoryID: a.id, dayKey: "2026-11-30", outcome: .didSomething)
        ]
        let pending = CheckInLogic.pendingCategoryIDs(
            categories: [a, b],
            checkIns: checkIns,
            dayKey: "2026-11-30"
        )
        XCTAssertEqual(pending, [b.id])
    }

    func testStreakCountsConsecutivePresence() {
        let id = UUID()
        let checkIns = [
            entry(id, "2026-11-28", .didSomething),
            entry(id, "2026-11-29", .skipped),
            entry(id, "2026-11-30", .didSomething),
        ]
        XCTAssertEqual(
            CheckInLogic.streak(categoryID: id, checkIns: checkIns, endingOn: "2026-11-30", calendar: calendar),
            3
        )
    }

    func testStreakIgnoresPendingToday() {
        let id = UUID()
        let checkIns = [
            entry(id, "2026-11-29", .didSomething),
            entry(id, "2026-11-28", .didSomething),
        ]
        XCTAssertEqual(
            CheckInLogic.streak(categoryID: id, checkIns: checkIns, endingOn: "2026-11-30", calendar: calendar),
            2
        )
    }

    func testStreakOneMissPauses() {
        let id = UUID()
        let checkIns = [
            entry(id, "2026-11-30", .didSomething),
            // 11-29 miss
            entry(id, "2026-11-28", .didSomething),
            entry(id, "2026-11-27", .skipped),
        ]
        XCTAssertEqual(
            CheckInLogic.streak(categoryID: id, checkIns: checkIns, endingOn: "2026-11-30", calendar: calendar),
            3
        )
    }

    func testStreakTwoMissesBreak() {
        let id = UUID()
        let checkIns = [
            entry(id, "2026-11-30", .didSomething),
            // 11-29 miss
            // 11-28 miss
            entry(id, "2026-11-27", .didSomething),
        ]
        XCTAssertEqual(
            CheckInLogic.streak(categoryID: id, checkIns: checkIns, endingOn: "2026-11-30", calendar: calendar),
            1
        )
    }

    func testStreakNotTodayCountsAsMiss() {
        let id = UUID()
        let checkIns = [
            entry(id, "2026-11-30", .didSomething),
            entry(id, "2026-11-29", .notToday),
            entry(id, "2026-11-28", .notToday),
            entry(id, "2026-11-27", .didSomething),
        ]
        XCTAssertEqual(
            CheckInLogic.streak(categoryID: id, checkIns: checkIns, endingOn: "2026-11-30", calendar: calendar),
            1
        )
    }

    func testStreakEmptyIsZero() {
        let id = UUID()
        XCTAssertEqual(
            CheckInLogic.streak(categoryID: id, checkIns: [], endingOn: "2026-11-30", calendar: calendar),
            0
        )
    }

    func testStreakIgnoresOtherCategories() {
        let id = UUID()
        let other = UUID()
        let checkIns = [
            entry(id, "2026-11-30", .didSomething),
            entry(other, "2026-11-29", .didSomething),
            entry(id, "2026-11-28", .didSomething),
        ]
        // 11-29 missing for `id` → pause; 11-28 still counts
        XCTAssertEqual(
            CheckInLogic.streak(categoryID: id, checkIns: checkIns, endingOn: "2026-11-30", calendar: calendar),
            2
        )
    }

    func testDayMarkPresentForDidSomethingOrSkipped() {
        let id = UUID()
        XCTAssertEqual(
            CheckInLogic.dayMark(
                dayKey: "2026-11-30",
                checkIns: [entry(id, "2026-11-30", .didSomething)],
                categoryID: id
            ),
            .present
        )
        XCTAssertEqual(
            CheckInLogic.dayMark(
                dayKey: "2026-11-30",
                checkIns: [entry(id, "2026-11-30", .skipped)],
                categoryID: id
            ),
            .present
        )
    }

    func testDayMarkSoftMissAndEmpty() {
        let id = UUID()
        XCTAssertEqual(
            CheckInLogic.dayMark(
                dayKey: "2026-11-30",
                checkIns: [entry(id, "2026-11-30", .notToday)],
                categoryID: id
            ),
            .softMiss
        )
        XCTAssertEqual(
            CheckInLogic.dayMark(dayKey: "2026-11-30", checkIns: [], categoryID: id),
            .empty
        )
    }

    func testDayMarkAllCategoriesUsesAnyPresence() {
        let a = UUID()
        let b = UUID()
        let checkIns = [
            entry(a, "2026-11-30", .notToday),
            entry(b, "2026-11-30", .skipped),
        ]
        XCTAssertEqual(
            CheckInLogic.dayMark(dayKey: "2026-11-30", checkIns: checkIns, categoryID: nil),
            .present
        )
        XCTAssertEqual(
            CheckInLogic.dayMark(dayKey: "2026-11-30", checkIns: checkIns, categoryID: a),
            .softMiss
        )
    }

    func testPresentDaysThisWeekCountsDistinctDays() {
        let id = UUID()
        // Week of Mon 2026-11-30 with firstWeekday Monday: Mon 11-30 is start of week containing that day.
        // dateInterval of weekOfYear for 2026-11-30 with firstWeekday=2 → Mon 11-30 … Sun 12-06
        let now = calendar.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: 15))!
        let checkIns = [
            entry(id, "2026-11-30", .didSomething),
            entry(id, "2026-11-30", .skipped), // same day, other category-style duplicate shouldn't double-count — same id though
            entry(UUID(), "2026-11-29", .didSomething), // prior week (Sunday if Mon-start) — outside
            entry(id, "2026-11-28", .didSomething), // prior week
        ]
        // Only 11-30 is in this week for Monday-start calendar when now is Mon 11-30
        // Wait: with firstWeekday=2 (Mon), week containing Mon 11-30 starts Mon 11-30.
        // 11-29 is Sunday previous week. 11-28 Saturday previous week.
        // But we have two entries on 11-30 for same category from upsert style - I added duplicate same id same day which Dictionary would collide in streak but here it's two array entries.
        // Distinct day keys: just 2026-11-30 → 1

        // Add another day in week: need Tue Dec 1 - but now is Mon so endKey is 11-30. Add a second category same day still 1.
        let other = UUID()
        let more = checkIns + [entry(other, "2026-11-30", .skipped)]
        XCTAssertEqual(
            CheckInLogic.presentDaysThisWeek(checkIns: more, now: now, calendar: calendar),
            1
        )

        // Mid-week: Wednesday with Mon+Tue present
        let wed = calendar.date(from: DateComponents(year: 2026, month: 12, day: 2, hour: 12))!
        let midWeek = [
            entry(id, "2026-11-30", .didSomething),
            entry(id, "2026-12-01", .skipped),
            entry(id, "2026-12-02", .notToday),
        ]
        XCTAssertEqual(
            CheckInLogic.presentDaysThisWeek(checkIns: midWeek, now: wed, calendar: calendar),
            2
        )
    }

    private func entry(_ categoryID: UUID, _ dayKey: String, _ outcome: CheckInOutcome) -> CategoryCheckIn {
        CategoryCheckIn(categoryID: categoryID, dayKey: dayKey, outcome: outcome)
    }
}
