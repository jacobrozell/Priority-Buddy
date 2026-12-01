import SwiftUI
import XCTest
@testable import PriorityBuddy

final class AdaptiveLayoutTests: XCTestCase {
    func testLandscapeColumnsNeedShortHeightAndWidth() {
        XCTAssertTrue(
            AdaptiveLayout.usesLandscapeColumns(vertical: .compact, width: 874, dynamicType: .large)
        )
        XCTAssertFalse(
            AdaptiveLayout.usesLandscapeColumns(vertical: .compact, width: 667, dynamicType: .large)
        )
        XCTAssertFalse(
            AdaptiveLayout.usesLandscapeColumns(vertical: .regular, width: 1024, dynamicType: .large)
        )
        XCTAssertFalse(
            AdaptiveLayout.usesLandscapeColumns(vertical: .compact, width: 874, dynamicType: .accessibility3)
        )
    }

    func testShortHeightIsCompactVertical() {
        XCTAssertTrue(AdaptiveLayout.isShortHeight(vertical: .compact))
        XCTAssertFalse(AdaptiveLayout.isShortHeight(vertical: .regular))
        XCTAssertFalse(AdaptiveLayout.isShortHeight(vertical: nil))
    }

    func testTabBarInsetSkipsIPad() {
        XCTAssertEqual(
            AdaptiveLayout.tabBarBottomInset(horizontal: .compact, vertical: .compact),
            AdaptiveLayout.tabBarClearance
        )
        XCTAssertEqual(
            AdaptiveLayout.tabBarBottomInset(horizontal: .regular, vertical: .regular),
            0
        )
    }
}
