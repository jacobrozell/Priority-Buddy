import XCTest
@testable import PriorityBuddy

final class OnboardingLogicTests: XCTestCase {
    func testFirstLaunchDoneKeepsNamedTitlesAndSlotCount() {
        let snapshot = OnboardingLogic.apply(
            existing: AppSnapshot(),
            completion: .finished(
                slotCount: .five,
                categoryName: "  Books ",
                symbolName: "book",
                emoji: nil,
                accentColorName: "blue",
                titles: [" Piranesi ", "", "  "]
            ),
            replay: false
        )

        XCTAssertTrue(snapshot.preferences.hasCompletedOnboarding)
        XCTAssertEqual(snapshot.preferences.slotCount, .five)
        XCTAssertEqual(snapshot.categories.map(\.name), ["Books"])
        XCTAssertEqual(snapshot.categories[0].symbolName, "book")
        XCTAssertEqual(snapshot.categories[0].items.map(\.title), ["Piranesi"])
        XCTAssertTrue(snapshot.checkIns.isEmpty)
    }

    func testFirstLaunchDoneWithNoNameAndNoTitlesSavesNothing() {
        let snapshot = OnboardingLogic.apply(
            existing: AppSnapshot(),
            completion: .finished(
                slotCount: .three,
                categoryName: "   ",
                symbolName: "book",
                emoji: nil,
                accentColorName: "blue",
                titles: ["", " "]
            ),
            replay: false
        )

        XCTAssertTrue(snapshot.preferences.hasCompletedOnboarding)
        XCTAssertTrue(snapshot.categories.isEmpty)
    }

    func testBlankNameWithATitleSavesNoCategory() {
        let snapshot = OnboardingLogic.apply(
            existing: AppSnapshot(),
            completion: .finished(
                slotCount: .three,
                categoryName: " ",
                symbolName: "graduationcap",
                emoji: "📚",
                accentColorName: "green",
                titles: ["Calculus"]
            ),
            replay: false
        )

        XCTAssertTrue(snapshot.preferences.hasCompletedOnboarding)
        XCTAssertEqual(snapshot.preferences.slotCount, .three)
        XCTAssertTrue(snapshot.categories.isEmpty)
    }

    func testSavedCategoryKeepsEmojiAndAccentName() {
        let snapshot = OnboardingLogic.apply(
            existing: AppSnapshot(),
            completion: .finished(
                slotCount: .three,
                categoryName: " Games ",
                symbolName: "target",
                emoji: "🎮",
                accentColorName: "purple",
                titles: ["Hades"]
            ),
            replay: false
        )

        XCTAssertEqual(snapshot.categories.map(\.name), ["Games"])
        XCTAssertEqual(snapshot.categories[0].emoji, "🎮")
        XCTAssertEqual(snapshot.categories[0].accentColorName, "purple")
        XCTAssertEqual(snapshot.categories[0].symbolName, "target")
        XCTAssertEqual(snapshot.categories[0].items.map(\.title), ["Hades"])
        XCTAssertEqual(CategoryAccent(storedName: "purple"), .purple)
        XCTAssertEqual(CategoryAccent(storedName: "nope"), .blue)
    }

    func testCustomAccentStoresHexAndUnknownFallsBackToBlue() {
        XCTAssertEqual(CategoryColor.storedName(hex: 0xFF8800), "#FF8800")
        XCTAssertEqual(CategoryColor.customHex("#FF8800"), 0xFF8800)
        let custom = CategoryColor.hexes(storedName: "#FF8800")
        XCTAssertEqual(custom.light, 0xFF8800)
        XCTAssertEqual(custom.dark, 0xFF8800)
        XCTAssertNil(CategoryColor.customHex("#XYZ123"))
        XCTAssertNil(CategoryColor.customHex("teal"))
        let fallback = CategoryColor.hexes(storedName: "#12")
        XCTAssertEqual(fallback.light, CategoryAccent.blue.lightHex)
        XCTAssertEqual(CategoryColor.hexes(storedName: "teal").dark, CategoryAccent.teal.darkHex)
    }

    func testOldFocusCategoryJSONWithoutEmojiDecodes() throws {
        let id = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
        let itemID = UUID(uuidString: "22222222-2222-2222-2222-222222222222")!
        let json = """
        {
          "id": "\(id.uuidString)",
          "name": "Games",
          "symbolName": "gamecontroller",
          "accentColorName": "teal",
          "sortIndex": 2,
          "items": [
            { "id": "\(itemID.uuidString)", "title": "Hades", "sortIndex": 0 }
          ]
        }
        """
        let decoded = try JSONDecoder().decode(FocusCategory.self, from: Data(json.utf8))
        XCTAssertEqual(decoded.id, id)
        XCTAssertEqual(decoded.name, "Games")
        XCTAssertEqual(decoded.symbolName, "gamecontroller")
        XCTAssertEqual(decoded.accentColorName, "teal")
        XCTAssertNil(decoded.emoji)
        XCTAssertEqual(decoded.sortIndex, 2)
        XCTAssertEqual(decoded.items.map(\.id), [itemID])
        XCTAssertEqual(decoded.items.map(\.title), ["Hades"])

        let encoded = try JSONEncoder().encode(decoded)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        XCTAssertNil(object["emoji"])
        XCTAssertEqual(object["name"] as? String, "Games")
        XCTAssertEqual(object["symbolName"] as? String, "gamecontroller")
        XCTAssertEqual(object["accentColorName"] as? String, "teal")
        XCTAssertEqual(object["sortIndex"] as? Int, 2)
        let roundTrip = try JSONDecoder().decode(FocusCategory.self, from: encoded)
        XCTAssertEqual(roundTrip.id, decoded.id)
        XCTAssertEqual(roundTrip.name, decoded.name)
        XCTAssertEqual(roundTrip.symbolName, decoded.symbolName)
        XCTAssertEqual(roundTrip.accentColorName, decoded.accentColorName)
        XCTAssertNil(roundTrip.emoji)
        XCTAssertEqual(roundTrip.sortIndex, decoded.sortIndex)
        XCTAssertEqual(roundTrip.items.map(\.title), ["Hades"])

        var withEmoji = decoded
        withEmoji.emoji = "🎮"
        let emojiData = try JSONEncoder().encode(withEmoji)
        let emojiObject = try XCTUnwrap(JSONSerialization.jsonObject(with: emojiData) as? [String: Any])
        XCTAssertEqual(emojiObject["emoji"] as? String, "🎮")
        let emojiDecoded = try JSONDecoder().decode(FocusCategory.self, from: emojiData)
        XCTAssertEqual(emojiDecoded.emoji, "🎮")
        XCTAssertEqual(emojiDecoded.name, "Games")
        XCTAssertEqual(emojiDecoded.accentColorName, "teal")
        XCTAssertEqual(emojiDecoded.items.map(\.title), ["Hades"])
    }

    func testSkipOpensAnEmptyShortlistAtTheChosenSize() {
        var existing = AppSnapshot()
        existing.categories = [FocusCategory(name: "Old")]
        let snapshot = OnboardingLogic.apply(
            existing: existing,
            completion: .skipped(slotCount: .five),
            replay: false
        )

        XCTAssertTrue(snapshot.preferences.hasCompletedOnboarding)
        XCTAssertEqual(snapshot.preferences.slotCount, .five)
        XCTAssertTrue(snapshot.categories.isEmpty)
        XCTAssertTrue(snapshot.checkIns.isEmpty)
    }

    func testReplayKeepsCategoriesCheckInsAndSlotCount() {
        var existing = AppSnapshot()
        existing.preferences.slotCount = .five
        existing.preferences.appearance = .dark
        existing.preferences.reminderEnabled = true
        existing.preferences.reminderMinuteOfDay = 20 * 60
        existing.preferences.hasCompletedOnboarding = true
        let games = FocusCategory(name: "Games", symbolName: "gamecontroller")
        existing.categories = [games]
        existing.checkIns = [
            CategoryCheckIn(
                categoryID: games.id,
                dayKey: "2026-12-01",
                outcome: .didSomething,
                touchedItemIDs: []
            )
        ]

        let skipped = OnboardingLogic.apply(
            existing: existing,
            completion: .skipped(slotCount: .three),
            replay: true
        )
        let finished = OnboardingLogic.apply(
            existing: existing,
            completion: .finished(
                slotCount: .three,
                categoryName: "Books",
                symbolName: "book",
                emoji: nil,
                accentColorName: "blue",
                titles: ["Piranesi"]
            ),
            replay: true
        )

        XCTAssertEqual(skipped, existing)
        XCTAssertEqual(finished, existing)
    }

    func testTitleFieldsGrowAndShrinkWithTheSlotCount() {
        XCTAssertEqual(OnboardingLogic.titleFields(["A", "B"], count: 3), ["A", "B", ""])
        XCTAssertEqual(OnboardingLogic.titleFields(["A", "B", "C", "D", "E"], count: 3), ["A", "B", "C"])
    }
}
