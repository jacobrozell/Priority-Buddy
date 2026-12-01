import SwiftUI
import UIKit

enum AppTheme: String, CaseIterable, Identifiable {
    case cobalt

    var id: String { rawValue }
    nonisolated(unsafe) static var current: AppTheme = .cobalt

    var palette: ThemePalette {
        switch self {
        case .cobalt: .cobalt
        }
    }
}

struct ThemeColor {
    var light: UInt32
    var dark: UInt32

    init(light: UInt32, dark: UInt32) {
        self.light = light
        self.dark = dark
    }

    var color: Color {
        Color(UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

struct ThemePalette {
    var brand: ThemeColor
    var brandSoft: ThemeColor
    var onBrand: ThemeColor
    var productive: ThemeColor
    var productiveSoft: ThemeColor

    var contrastPairs: [(foreground: UInt32, background: UInt32)] {
        [
            (onBrand.light, brand.light), (onBrand.dark, brand.dark),
            (brand.light, brandSoft.light), (brand.dark, brandSoft.dark),
            (productive.light, productiveSoft.light), (productive.dark, productiveSoft.dark),
        ]
    }

    static let cobalt = ThemePalette(
        brand: ThemeColor(light: 0x1D4ED8, dark: 0x60A5FA),
        brandSoft: ThemeColor(light: 0xDBEAFE, dark: 0x1E3A5F),
        onBrand: ThemeColor(light: 0xFFFFFF, dark: 0x0B1220),
        productive: ThemeColor(light: 0x047857, dark: 0x34D399),
        productiveSoft: ThemeColor(light: 0xD1FAE5, dark: 0x064E3B)
    )
}

enum Spacing {
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
}

enum Radius {
    static let card: CGFloat = 20
    static let control: CGFloat = 14
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}
