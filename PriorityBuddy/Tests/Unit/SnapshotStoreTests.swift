import XCTest
@testable import PriorityBuddy

final class SnapshotStoreTests: XCTestCase {
    func testInMemoryRoundTrip() {
        let store = InMemorySnapshotStore()
        var snapshot = AppSnapshot()
        snapshot.preferences.slotCount = .five
        snapshot.preferences.hasCompletedOnboarding = true
        let category = FocusCategory(name: "Games", symbolName: "gamecontroller")
        snapshot.categories = [category]
        snapshot.checkIns = [
            CategoryCheckIn(
                categoryID: category.id,
                dayKey: "2026-11-30",
                outcome: .didSomething,
                touchedItemIDs: []
            )
        ]

        store.save(snapshot)
        let loaded = store.load()
        XCTAssertEqual(loaded.preferences.slotCount, .five)
        XCTAssertTrue(loaded.preferences.hasCompletedOnboarding)
        XCTAssertEqual(loaded.categories.map(\.name), ["Games"])
        XCTAssertEqual(loaded.checkIns.count, 1)
        XCTAssertEqual(loaded.checkIns[0].outcome, .didSomething)
    }

    func testUserDefaultsSuiteRoundTrip() throws {
        let suite = "test.com.jacobrozell.PriorityBuddy.\(UUID().uuidString)"
        let key = "snapshot-test"
        defer { UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite) }

        let store = UserDefaultsSnapshotStore(suiteName: suite, key: key)
        XCTAssertEqual(store.load(), .empty)

        var snapshot = AppSnapshot.empty
        snapshot.preferences.appearance = .dark
        snapshot.preferences.slotCount = .three
        store.save(snapshot)

        let again = UserDefaultsSnapshotStore(suiteName: suite, key: key)
        let loaded = again.load()
        XCTAssertEqual(loaded.preferences.appearance, .dark)
        XCTAssertEqual(loaded.preferences.slotCount, .three)
    }

    func testSnapshotCodablePreservesTagsAndPlacement() throws {
        var category = FocusCategory(name: "Books")
        category = try FocusListLogic.addItem(
            title: "Dune",
            tags: ["Learning", "productive"],
            notes: "reread",
            to: category,
            placement: .active,
            slotCount: .three
        ).get()
        category = try FocusListLogic.addItem(
            title: "Later",
            to: category,
            placement: .backlog,
            slotCount: .three
        ).get()

        let snapshot = AppSnapshot(
            preferences: .default,
            categories: [category],
            checkIns: []
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(AppSnapshot.self, from: data)
        XCTAssertEqual(decoded.categories[0].activeItems.map(\.title), ["Dune"])
        XCTAssertEqual(decoded.categories[0].activeItems[0].tags, ["learning", "productive"])
        XCTAssertEqual(decoded.categories[0].activeItems[0].notes, "reread")
        XCTAssertEqual(decoded.categories[0].backlogItems.map(\.title), ["Later"])
    }
}
