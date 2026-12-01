import Foundation
import WidgetKit

enum WidgetBridge {
    static func reloadAll() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}
