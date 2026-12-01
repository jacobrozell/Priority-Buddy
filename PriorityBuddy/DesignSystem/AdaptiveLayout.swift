import SwiftUI

enum AdaptiveLayout {
    static let textColumnWidth: CGFloat = 640
    /// Landscape uses the full window, capped so a very wide short window does not stretch titles.
    static let landscapeColumnWidth: CGFloat = 1_040
    static let twoColumnMinWidth: CGFloat = 700
    static let tabBarClearance: CGFloat = 112

    /// iPhone landscape, including Pro Max. Portrait and iPad stay regular height.
    static func isShortHeight(vertical: UserInterfaceSizeClass?) -> Bool {
        vertical == .compact
    }

    static func usesTwoColumns(width: CGFloat, dynamicType: DynamicTypeSize) -> Bool {
        width >= twoColumnMinWidth && !dynamicType.isAccessibilitySize
    }

    /// Side-by-side only in landscape. iPad portrait stays a single column until that pass.
    static func usesLandscapeColumns(
        vertical: UserInterfaceSizeClass?,
        width: CGFloat,
        dynamicType: DynamicTypeSize
    ) -> Bool {
        isShortHeight(vertical: vertical) && usesTwoColumns(width: width, dynamicType: dynamicType)
    }

    /// Extra scroll space under a bottom tab bar. None when the bar sits on top (iPad).
    static func tabBarBottomInset(
        horizontal: UserInterfaceSizeClass?,
        vertical: UserInterfaceSizeClass?
    ) -> CGFloat {
        if horizontal == .regular && vertical == .regular { return 0 }
        return tabBarClearance
    }
}

extension View {
    func tabBarScrollClearance() -> some View {
        modifier(TabBarScrollClearanceModifier())
    }

    func shortHeightNavigationTitle() -> some View {
        modifier(ShortHeightNavigationTitle())
    }
}

private struct TabBarScrollClearanceModifier: ViewModifier {
    @Environment(\.horizontalSizeClass) private var horizontal
    @Environment(\.verticalSizeClass) private var vertical

    func body(content: Content) -> some View {
        content.contentMargins(
            .bottom,
            AdaptiveLayout.tabBarBottomInset(horizontal: horizontal, vertical: vertical),
            for: .scrollContent
        )
    }
}

private struct ShortHeightNavigationTitle: ViewModifier {
    @Environment(\.verticalSizeClass) private var vertical

    func body(content: Content) -> some View {
        content.navigationBarTitleDisplayMode(
            AdaptiveLayout.isShortHeight(vertical: vertical) ? .inline : .large
        )
    }
}
