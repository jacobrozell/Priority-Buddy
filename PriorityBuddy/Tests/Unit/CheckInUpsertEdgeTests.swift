import XCTest
@testable import PriorityBuddy

final class CheckInUpsertEdgeTests: XCTestCase {
    func testUpsertTrimsEmptyNoteToNil() {
        let categoryID = UUID()
        let checkIns = CheckInLogic.upsert(
            categoryID: categoryID,
            dayKey: "2026-11-30",
            outcome: .didSomething,
            note: "   ",
            into: []
        )
        XCTAssertEqual(checkIns.count, 1)
        XCTAssertNil(checkIns[0].note)
    }

    func testUpsertPreservesSeparateDaysAndCategories() {
        let a = UUID()
        let b = UUID()
        var checkIns: [CategoryCheckIn] = []
        checkIns = CheckInLogic.upsert(
            categoryID: a,
            dayKey: "2026-11-29",
            outcome: .skipped,
            into: checkIns
        )
        checkIns = CheckInLogic.upsert(
            categoryID: a,
            dayKey: "2026-11-30",
            outcome: .didSomething,
            into: checkIns
        )
        checkIns = CheckInLogic.upsert(
            categoryID: b,
            dayKey: "2026-11-30",
            outcome: .notToday,
            into: checkIns
        )
        XCTAssertEqual(checkIns.count, 3)
        XCTAssertEqual(
            CheckInLogic.checkIn(for: a, dayKey: "2026-11-30", in: checkIns)?.outcome,
            .didSomething
        )
        XCTAssertEqual(
            CheckInLogic.checkIn(for: b, dayKey: "2026-11-30", in: checkIns)?.outcome,
            .notToday
        )
    }

    func testCaptionTouchedTodayAndUntouched() {
        let touched = FocusItem(title: "Hades II", notes: "Finish the run", sortIndex: 0)
        let waiting = FocusItem(title: "Piranesi", sortIndex: 1)
        let today = "2026-11-30"
        let now = CheckInLogic.date(fromDayKey: today)!
        let checkIns = [
            CategoryCheckIn(
                categoryID: UUID(),
                dayKey: today,
                outcome: .didSomething,
                touchedItemIDs: [touched.id]
            )
        ]
        XCTAssertEqual(
            FocusItemCaption.line(for: touched, checkIns: checkIns, now: now),
            "Today"
        )
        XCTAssertNil(FocusItemCaption.line(for: waiting, checkIns: checkIns, now: now))
    }

    func testPendingEmptyWhenAllCheckedIn() {
        let a = FocusCategory(name: "A", sortIndex: 0)
        let b = FocusCategory(name: "B", sortIndex: 1)
        let day = "2026-11-30"
        let checkIns = [
            CategoryCheckIn(categoryID: a.id, dayKey: day, outcome: .skipped),
            CategoryCheckIn(categoryID: b.id, dayKey: day, outcome: .notToday),
        ]
        XCTAssertTrue(
            CheckInLogic.pendingCategoryIDs(
                categories: [a, b],
                checkIns: checkIns,
                dayKey: day
            ).isEmpty
        )
    }
}
