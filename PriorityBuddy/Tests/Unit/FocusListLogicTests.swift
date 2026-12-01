import XCTest
@testable import PriorityBuddy

final class FocusListLogicTests: XCTestCase {
    func testActiveCapBlocksSixthItemWhenFive() {
        var category = FocusCategory(name: "Games")
        for i in 1...5 {
            let result = FocusListLogic.addItem(
                title: "Item \(i)",
                to: category,
                placement: .active,
                slotCount: .five
            )
            guard case .success(let updated) = result else {
                return XCTFail("add \(i)")
            }
            category = updated
        }
        let overflow = FocusListLogic.addItem(
            title: "Too many",
            to: category,
            placement: .active,
            slotCount: .five
        )
        guard case .failure(.categoryFull) = overflow else {
            return XCTFail("expected full")
        }
    }

    func testShrinkFiveToThreeDemotesOverflow() {
        var category = FocusCategory(name: "Books")
        for i in 1...5 {
            let result = FocusListLogic.addItem(
                title: "B\(i)",
                to: category,
                placement: .active,
                slotCount: .five
            )
            category = try! result.get()
        }
        let shrunk = FocusListLogic.applySlotCount(.three, to: category)
        XCTAssertEqual(shrunk.activeItems.count, 3)
        XCTAssertEqual(shrunk.backlogItems.count, 2)
        XCTAssertEqual(shrunk.activeItems.map(\.title), ["B1", "B2", "B3"])
    }

    func testSwapActiveWithBacklog() {
        var category = FocusCategory(name: "Learn")
        category = try! FocusListLogic.addItem(
            title: "Active",
            to: category,
            placement: .active,
            slotCount: .three
        ).get()
        category = try! FocusListLogic.addItem(
            title: "Waiting",
            to: category,
            placement: .backlog,
            slotCount: .three
        ).get()
        let activeID = category.activeItems[0].id
        let backlogID = category.backlogItems[0].id
        category = try! FocusListLogic.swapActiveWithBacklog(
            activeID: activeID,
            backlogID: backlogID,
            in: category
        ).get()
        XCTAssertEqual(category.activeItems.map(\.title), ["Waiting"])
        XCTAssertEqual(category.backlogItems.map(\.title), ["Active"])
    }

    func testProductiveTagNormalized() {
        let tags = FocusListLogic.normalizeTags([" Productive ", "productive", "Custom"])
        XCTAssertEqual(tags, ["productive", "Custom"])
    }

    func testStuckActiveItemsRequiresFullDidSomethingWindow() {
        let categoryID = UUID()
        var category = FocusCategory(id: categoryID, name: "Games")
        category = try! FocusListLogic.addItem(
            title: "Stale",
            to: category,
            placement: .active,
            slotCount: .three,
            now: day(2026, 1, 1)
        ).get()
        let staleID = category.activeItems[0].id

        let checkIns = (1...4).map { day -> CategoryCheckIn in
            CategoryCheckIn(
                categoryID: categoryID,
                dayKey: String(format: "2026-01-%02d", day + 1),
                outcome: .didSomething,
                touchedItemIDs: []
            )
        }

        XCTAssertTrue(
            FocusListLogic.stuckActiveItems(in: category, checkIns: checkIns).isEmpty,
            "Fewer than \(FocusListLogic.stuckDidSomethingThreshold) didSomething check-ins → not stuck"
        )

        let fifth = CategoryCheckIn(
            categoryID: categoryID,
            dayKey: "2026-01-07",
            outcome: .didSomething,
            touchedItemIDs: []
        )
        let stuck = FocusListLogic.stuckActiveItems(in: category, checkIns: checkIns + [fifth])
        XCTAssertEqual(stuck.map(\.id), [staleID])
    }

    func testStuckActiveItemsIgnoresTouchedItem() {
        let categoryID = UUID()
        var category = FocusCategory(id: categoryID, name: "Books")
        category = try! FocusListLogic.addItem(
            title: "Touched",
            to: category,
            placement: .active,
            slotCount: .three,
            now: day(2026, 1, 1)
        ).get()
        category = try! FocusListLogic.addItem(
            title: "Ignored",
            to: category,
            placement: .active,
            slotCount: .three,
            now: day(2026, 1, 1)
        ).get()
        let touchedID = category.activeItems[0].id
        let ignoredID = category.activeItems[1].id

        let checkIns = (1...FocusListLogic.stuckDidSomethingThreshold).map { offset -> CategoryCheckIn in
            CategoryCheckIn(
                categoryID: categoryID,
                dayKey: String(format: "2026-01-%02d", offset + 1),
                outcome: .didSomething,
                touchedItemIDs: [touchedID]
            )
        }

        let stuck = FocusListLogic.stuckActiveItems(in: category, checkIns: checkIns)
        XCTAssertEqual(stuck.map(\.id), [ignoredID])
    }

    func testStuckActiveItemsIgnoresSkippedAndNotToday() {
        let categoryID = UUID()
        var category = FocusCategory(id: categoryID, name: "Learn")
        category = try! FocusListLogic.addItem(
            title: "Only",
            to: category,
            placement: .active,
            slotCount: .three,
            now: day(2026, 1, 1)
        ).get()

        var checkIns: [CategoryCheckIn] = (1...FocusListLogic.stuckDidSomethingThreshold).map { offset in
            CategoryCheckIn(
                categoryID: categoryID,
                dayKey: String(format: "2026-01-%02d", offset + 1),
                outcome: .didSomething,
                touchedItemIDs: []
            )
        }
        checkIns.append(
            contentsOf: [
                CategoryCheckIn(categoryID: categoryID, dayKey: "2026-01-20", outcome: .skipped),
                CategoryCheckIn(categoryID: categoryID, dayKey: "2026-01-21", outcome: .notToday),
            ]
        )

        let stuck = FocusListLogic.stuckActiveItems(in: category, checkIns: checkIns)
        XCTAssertEqual(stuck.count, 1)
    }

    func testStuckActiveItemsSkipsNewItemsWithoutFullWindow() {
        let categoryID = UUID()
        var category = FocusCategory(id: categoryID, name: "Shows")
        category = try! FocusListLogic.addItem(
            title: "Old",
            to: category,
            placement: .active,
            slotCount: .three,
            now: day(2026, 1, 1)
        ).get()
        category = try! FocusListLogic.addItem(
            title: "New",
            to: category,
            placement: .active,
            slotCount: .three,
            now: day(2026, 1, 10)
        ).get()
        let oldID = category.activeItems[0].id
        let newID = category.activeItems[1].id

        let checkIns = [
            "2026-01-02", "2026-01-03", "2026-01-04", "2026-01-05", "2026-01-06",
            "2026-01-11", "2026-01-12",
        ].map { key in
            CategoryCheckIn(
                categoryID: categoryID,
                dayKey: key,
                outcome: .didSomething,
                touchedItemIDs: []
            )
        }

        let stuck = FocusListLogic.stuckActiveItems(in: category, checkIns: checkIns)
        XCTAssertEqual(stuck.map(\.id), [oldID])
        XCTAssertFalse(stuck.map(\.id).contains(newID))
    }

    func testStuckDidSomethingThresholdIsFive() {
        XCTAssertEqual(FocusListLogic.stuckDidSomethingThreshold, 5)
    }

    private func day(_ y: Int, _ m: Int, _ d: Int) -> Date {
        var comps = DateComponents()
        comps.year = y
        comps.month = m
        comps.day = d
        return Calendar(identifier: .gregorian).date(from: comps)!
    }
}
