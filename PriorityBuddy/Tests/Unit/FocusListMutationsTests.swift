import XCTest
@testable import PriorityBuddy

final class FocusListMutationsTests: XCTestCase {
    func testAddItemRejectsEmptyTitle() {
        let category = FocusCategory(name: "Games")
        let result = FocusListLogic.addItem(
            title: "   ",
            to: category,
            placement: .active,
            slotCount: .three
        )
        guard case .failure(.emptyTitle) = result else {
            return XCTFail("expected emptyTitle")
        }
    }

    func testAddItemGoesToBacklogWhenShortlistFull() {
        var category = FocusCategory(name: "Games")
        for i in 1...3 {
            category = try! FocusListLogic.addItem(
                title: "A\(i)",
                to: category,
                placement: .active,
                slotCount: .three
            ).get()
        }
        category = try! FocusListLogic.addItem(
            title: "Waiting",
            to: category,
            placement: .backlog,
            slotCount: .three
        ).get()
        XCTAssertEqual(category.activeItems.count, 3)
        XCTAssertEqual(category.backlogItems.map(\.title), ["Waiting"])
    }

    func testCompleteItemSetsCompletedAt() {
        var category = FocusCategory(name: "Books")
        category = try! FocusListLogic.addItem(
            title: "Dune",
            to: category,
            placement: .active,
            slotCount: .three
        ).get()
        let id = category.activeItems[0].id
        let when = Date(timeIntervalSince1970: 1_700_000_000)
        category = try! FocusListLogic.completeItem(id: id, in: category, completedAt: when).get()
        XCTAssertTrue(category.activeItems.isEmpty)
        XCTAssertEqual(category.completedItems.count, 1)
        XCTAssertEqual(category.completedItems[0].completedAt, when)
        XCTAssertTrue(category.completedItems[0].isCompleted)
    }

    func testMoveToBacklogAndPromoteIntoFreeSlot() {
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

        category = try! FocusListLogic.moveToBacklog(id: activeID, in: category).get()
        XCTAssertEqual(category.activeItems.count, 0)
        XCTAssertEqual(category.backlogItems.count, 2)

        category = try! FocusListLogic.promoteBacklogToActive(
            backlogID: backlogID,
            replacingActiveID: nil,
            in: category,
            slotCount: .three
        ).get()
        XCTAssertEqual(category.activeItems.map(\.title), ["Waiting"])
    }

    func testPromoteIntoFullShortlistRequiresReplacement() {
        var category = FocusCategory(name: "Games")
        for i in 1...3 {
            category = try! FocusListLogic.addItem(
                title: "A\(i)",
                to: category,
                placement: .active,
                slotCount: .three
            ).get()
        }
        category = try! FocusListLogic.addItem(
            title: "Back",
            to: category,
            placement: .backlog,
            slotCount: .three
        ).get()
        let backlogID = category.backlogItems[0].id
        let fail = FocusListLogic.promoteBacklogToActive(
            backlogID: backlogID,
            replacingActiveID: nil,
            in: category,
            slotCount: .three
        )
        guard case .failure(.categoryFull) = fail else {
            return XCTFail("expected full")
        }

        let replaceID = category.activeItems[0].id
        category = try! FocusListLogic.promoteBacklogToActive(
            backlogID: backlogID,
            replacingActiveID: replaceID,
            in: category,
            slotCount: .three
        ).get()
        XCTAssertTrue(category.activeItems.contains { $0.title == "Back" })
        XCTAssertTrue(category.backlogItems.contains { $0.title == "A1" })
    }

    func testUpdateAndRemoveItem() {
        var category = FocusCategory(name: "Exercise")
        category = try! FocusListLogic.addItem(
            title: "Run",
            tags: ["Health"],
            to: category,
            placement: .active,
            slotCount: .three
        ).get()
        let id = category.activeItems[0].id
        category = try! FocusListLogic.updateItem(
            id: id,
            title: "Long run",
            notes: "  keep it easy  ",
            tags: [" health ", "Productive"],
            in: category
        ).get()
        XCTAssertEqual(category.activeItems[0].title, "Long run")
        XCTAssertEqual(category.activeItems[0].notes, "keep it easy")
        XCTAssertEqual(category.activeItems[0].tags, ["health", "productive"])
        XCTAssertTrue(category.activeItems[0].isProductive)

        category = try! FocusListLogic.removeItem(id: id, in: category).get()
        XCTAssertTrue(category.items.isEmpty)

        let missing = FocusListLogic.removeItem(id: id, in: category)
        guard case .failure(.itemNotFound) = missing else {
            return XCTFail("expected itemNotFound")
        }
    }

    func testMoveActiveItemRewritesSortOrder() throws {
        var category = FocusCategory(name: "Games")
        for title in ["Hades II", "Balatro", "Celeste"] {
            category = try FocusListLogic.addItem(title: title, to: category, slotCount: .three).get()
        }
        let celeste = category.activeItems[2].id
        category = FocusListLogic.moveActiveItem(id: celeste, toIndex: 0, in: category)
        XCTAssertEqual(category.activeItems.map(\.title), ["Celeste", "Hades II", "Balatro"])
        let hades = category.activeItems[1].id
        category = FocusListLogic.moveActiveItem(id: hades, by: 1, in: category)
        XCTAssertEqual(category.activeItems.map(\.title), ["Celeste", "Balatro", "Hades II"])
    }

    func testApplySlotCountToAllCategories() {
        var a = FocusCategory(name: "A", sortIndex: 0)
        var b = FocusCategory(name: "B", sortIndex: 1)
        for i in 1...5 {
            a = try! FocusListLogic.addItem(title: "A\(i)", to: a, placement: .active, slotCount: .five).get()
            b = try! FocusListLogic.addItem(title: "B\(i)", to: b, placement: .active, slotCount: .five).get()
        }
        let shrunk = FocusListLogic.applySlotCountToAll(.three, categories: [a, b])
        XCTAssertEqual(shrunk[0].activeItems.count, 3)
        XCTAssertEqual(shrunk[1].activeItems.count, 3)
        XCTAssertEqual(shrunk[0].backlogItems.count, 2)
        XCTAssertEqual(shrunk[1].backlogItems.count, 2)
    }

    func testCategoryFullErrorMessageMentionsShortlist() {
        let message = FocusListError.categoryFull(slotCount: 3).message
        XCTAssertTrue(message.contains("shortlist"))
        XCTAssertTrue(message.contains("3"))
    }

    func testInvalidSwapWhenPromotingCompleted() {
        var category = FocusCategory(name: "Games")
        category = try! FocusListLogic.addItem(
            title: "Done",
            to: category,
            placement: .active,
            slotCount: .three
        ).get()
        let id = category.activeItems[0].id
        category = try! FocusListLogic.completeItem(id: id, in: category).get()
        let move = FocusListLogic.moveToBacklog(id: id, in: category)
        guard case .failure(.invalidSwap) = move else {
            return XCTFail("completed items cannot move to backlog")
        }
    }
}
