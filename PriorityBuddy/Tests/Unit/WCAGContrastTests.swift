import XCTest
@testable import PriorityBuddy

final class WCAGContrastTests: XCTestCase {
    func testNeutralTextOnSurfacesMeetsBodyContrast() {
        // Spec DesignSystemSpec palette (light + dark text pairs).
        let pairs: [(UInt32, UInt32)] = [
            (0x0F172A, 0xF4F6F8), // TextPrimary on Background light
            (0xF1F5F9, 0x0B0E12), // TextPrimary on Background dark
            (0x0F172A, 0xFFFFFF), // TextPrimary on Surface light
            (0xF1F5F9, 0x151A21), // TextPrimary on Surface dark
            (0x475569, 0xF4F6F8), // TextSecondary on Background light
            (0x94A3B8, 0x0B0E12), // TextSecondary on Background dark
        ]
        for (foreground, background) in pairs {
            let ratio = WCAGContrast.ratio(foregroundHex: foreground, backgroundHex: background)
            XCTAssertGreaterThanOrEqual(
                ratio,
                WCAGContrast.minimumBodyRatio,
                String(format: "%06X on %06X = %.2f", foreground, background, ratio)
            )
        }
    }

    func testThemeContrastPairsMeetBodyContrast() {
        for theme in AppTheme.allCases {
            for (foreground, background) in theme.palette.contrastPairs {
                let ratio = WCAGContrast.ratio(foregroundHex: foreground, backgroundHex: background)
                XCTAssertGreaterThanOrEqual(
                    ratio,
                    WCAGContrast.minimumBodyRatio,
                    String(format: "\(theme.rawValue): %06X on %06X = %.2f", foreground, background, ratio)
                )
            }
        }
    }
}
