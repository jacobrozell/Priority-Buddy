import SwiftUI

@MainActor
final class AppSession: ObservableObject {
    @Published private(set) var snapshot: AppSnapshot
    @Published var deepLinkCategoryID: UUID?
    @Published var showTodayFromWidget = false

    private let store: SnapshotStore

    init(store: SnapshotStore = UserDefaultsSnapshotStore()) {
        self.store = store
        if LaunchFlags.shouldSeedDemo {
            let seeded = DemoSeed.snapshot()
            store.save(seeded)
            self.snapshot = seeded
        } else if LaunchFlags.shouldResetOnboarding {
            let fresh = AppSnapshot()
            store.save(fresh)
            self.snapshot = fresh
        } else {
            self.snapshot = store.load()
        }
    }

    var colorScheme: ColorScheme? {
        switch snapshot.preferences.appearance {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var slotCount: FocusSlotCount { snapshot.preferences.slotCount }

    func save(_ newValue: AppSnapshot) {
        snapshot = newValue
        store.save(newValue)
        WidgetBridge.reloadAll()
        ItemReminderScheduler.reconcile(newValue)
    }

    func updatePreferences(_ mutate: (inout AppPreferences) -> Void) {
        var next = snapshot
        mutate(&next.preferences)
        if next.preferences.slotCount != snapshot.preferences.slotCount {
            next.categories = FocusListLogic.applySlotCountToAll(
                next.preferences.slotCount,
                categories: next.categories
            )
        }
        save(next)
    }

    func replaceCategories(_ categories: [FocusCategory]) {
        var next = snapshot
        next.categories = categories
        save(next)
    }

    func upsertCategory(_ category: FocusCategory) {
        var next = snapshot
        if let index = next.categories.firstIndex(where: { $0.id == category.id }) {
            next.categories[index] = category
        } else {
            next.categories.append(category)
        }
        save(next)
    }

    func saveCheckIns(_ checkIns: [CategoryCheckIn]) {
        var next = snapshot
        next.checkIns = checkIns
        save(next)
    }

    func handle(url: URL) {
        guard url.scheme == "prioritybuddy" else { return }
        switch url.host {
        case "today":
            showTodayFromWidget = true
        case "category":
            if let id = url.pathComponents.dropFirst().first.flatMap(UUID.init(uuidString:)) {
                deepLinkCategoryID = id
            }
        default:
            break
        }
    }
}
