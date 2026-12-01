import AppIntents
import Foundation

/// Selectable category for Focus Glance, plus a “Today’s top” sentinel.
struct FocusCategoryEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Category")
    static let defaultQuery = FocusCategoryEntityQuery()

    /// `"todays-top"` or a category UUID string.
    var id: String
    var title: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(title)")
    }

    static let todaysTopID = "todays-top"

    static var todaysTop: FocusCategoryEntity {
        FocusCategoryEntity(id: todaysTopID, title: "Today’s top")
    }

    var isTodaysTop: Bool { id == Self.todaysTopID }

    var categoryUUID: UUID? {
        guard !isTodaysTop else { return nil }
        return UUID(uuidString: id)
    }
}

struct FocusCategoryEntityQuery: EntityQuery {
    func entities(for identifiers: [FocusCategoryEntity.ID]) async throws -> [FocusCategoryEntity] {
        let all = try await suggestedEntities()
        let map = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
        return identifiers.compactMap { map[$0] }
    }

    func suggestedEntities() async throws -> [FocusCategoryEntity] {
        var result = [FocusCategoryEntity.todaysTop]
        let snapshot = UserDefaultsSnapshotStore().load()
        let categories = snapshot.categories.sorted { $0.sortIndex < $1.sortIndex }
        result += categories.map {
            FocusCategoryEntity(id: $0.id.uuidString, title: $0.name)
        }
        return result
    }

    func defaultResult() async -> FocusCategoryEntity? {
        .todaysTop
    }
}

struct FocusGlanceConfigurationIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Focus Glance"
    static let description = IntentDescription(
        "Show active focus items for a category, or today’s top pending category."
    )

    /// `nil` or “Today’s top” → first pending check-in category, else first by sort.
    @Parameter(title: "Category")
    var category: FocusCategoryEntity?
}
