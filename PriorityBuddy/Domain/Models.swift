import Foundation

/// Global active-slot preference. Recommended default is three.
public enum FocusSlotCount: Int, Codable, CaseIterable, Identifiable, Sendable {
    case three = 3
    case five = 5

    public var id: Int { rawValue }

    public var displayName: String {
        switch self {
        case .three: return "3 · Recommended"
        case .five: return "5"
        }
    }
}

public enum ItemPlacement: String, Codable, Hashable, Sendable {
    case active
    case backlog
}

public enum ItemStatus: String, Codable, CaseIterable, Hashable, Sendable {
    case active
    case completed

    public var isFocusable: Bool { self == .active }
}

/// Built-in tag ids. Custom tags use free-form strings; presets are stable ids.
public enum PresetTag: String, Codable, CaseIterable, Identifiable, Sendable {
    case productive
    case fun
    case quick
    case long
    case learning
    case health

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .productive: return "Productive"
        case .fun: return "Fun"
        case .quick: return "Quick"
        case .long: return "Long"
        case .learning: return "Learning"
        case .health: return "Health"
        }
    }
}

public struct FocusItem: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var title: String
    public var notes: String?
    public var status: ItemStatus
    public var placement: ItemPlacement
    public var tags: [String]
    public var createdAt: Date
    public var completedAt: Date?
    /// Optional calendar day. Absent means no deadline.
    public var deadline: Date?
    /// Optional one-time reminder. Absent means no reminder.
    public var reminderAt: Date?
    /// Chosen when the item is created. Off items never show a streak on the card.
    public var streaksEnabled: Bool
    public var sortIndex: Int

    public init(
        id: UUID = UUID(),
        title: String,
        notes: String? = nil,
        status: ItemStatus = .active,
        placement: ItemPlacement = .active,
        tags: [String] = [],
        createdAt: Date = Date(),
        completedAt: Date? = nil,
        deadline: Date? = nil,
        reminderAt: Date? = nil,
        streaksEnabled: Bool = false,
        sortIndex: Int
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.status = status
        self.placement = placement
        self.tags = tags
        self.createdAt = createdAt
        self.completedAt = completedAt
        self.deadline = deadline
        self.reminderAt = reminderAt
        self.streaksEnabled = streaksEnabled
        self.sortIndex = sortIndex
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, notes, status, placement, tags, createdAt, completedAt, deadline, reminderAt, streaksEnabled, sortIndex
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        notes = try container.decodeIfPresent(String.self, forKey: .notes)
        status = try container.decodeIfPresent(ItemStatus.self, forKey: .status) ?? .active
        placement = try container.decodeIfPresent(ItemPlacement.self, forKey: .placement) ?? .active
        tags = try container.decodeIfPresent([String].self, forKey: .tags) ?? []
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        completedAt = try container.decodeIfPresent(Date.self, forKey: .completedAt)
        deadline = try container.decodeIfPresent(Date.self, forKey: .deadline)
        reminderAt = try container.decodeIfPresent(Date.self, forKey: .reminderAt)
        streaksEnabled = try container.decodeIfPresent(Bool.self, forKey: .streaksEnabled) ?? false
        sortIndex = try container.decodeIfPresent(Int.self, forKey: .sortIndex) ?? 0
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encodeIfPresent(notes, forKey: .notes)
        try container.encode(status, forKey: .status)
        try container.encode(placement, forKey: .placement)
        try container.encode(tags, forKey: .tags)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encodeIfPresent(completedAt, forKey: .completedAt)
        try container.encodeIfPresent(deadline, forKey: .deadline)
        try container.encodeIfPresent(reminderAt, forKey: .reminderAt)
        try container.encode(streaksEnabled, forKey: .streaksEnabled)
        try container.encode(sortIndex, forKey: .sortIndex)
    }

    public var isCompleted: Bool { status == .completed }
    public var isProductive: Bool {
        tags.contains { $0.caseInsensitiveCompare(PresetTag.productive.rawValue) == .orderedSame }
    }
}

public struct FocusCategory: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var symbolName: String
    public var accentColorName: String
    public var sortIndex: Int
    public var items: [FocusItem]

    public init(
        id: UUID = UUID(),
        name: String,
        symbolName: String = "target",
        accentColorName: String = "blue",
        sortIndex: Int = 0,
        items: [FocusItem] = []
    ) {
        self.id = id
        self.name = name
        self.symbolName = symbolName
        self.accentColorName = accentColorName
        self.sortIndex = sortIndex
        self.items = items
    }

    public var activeItems: [FocusItem] {
        items
            .filter { $0.status == .active && $0.placement == .active }
            .sorted { $0.sortIndex < $1.sortIndex }
    }

    public var backlogItems: [FocusItem] {
        items
            .filter { $0.status == .active && $0.placement == .backlog }
            .sorted { $0.sortIndex < $1.sortIndex }
    }

    public var completedItems: [FocusItem] {
        items
            .filter(\.isCompleted)
            .sorted { ($0.completedAt ?? .distantPast) > ($1.completedAt ?? .distantPast) }
    }

    public func isFull(slotCount: FocusSlotCount) -> Bool {
        activeItems.count >= slotCount.rawValue
    }
}

public enum CheckInOutcome: String, Codable, Hashable, Sendable {
    case didSomething
    case skipped
    case notToday
}

public struct CategoryCheckIn: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var categoryID: UUID
    /// Local calendar day key `yyyy-MM-dd`.
    public var dayKey: String
    public var outcome: CheckInOutcome
    public var touchedItemIDs: [UUID]
    public var note: String?
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        categoryID: UUID,
        dayKey: String,
        outcome: CheckInOutcome,
        touchedItemIDs: [UUID] = [],
        note: String? = nil,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.categoryID = categoryID
        self.dayKey = dayKey
        self.outcome = outcome
        self.touchedItemIDs = touchedItemIDs
        self.note = note
        self.updatedAt = updatedAt
    }
}

public enum Appearance: String, Codable, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
}

public struct AppPreferences: Codable, Equatable, Sendable {
    public var appearance: Appearance
    public var slotCount: FocusSlotCount
    public var hasCompletedOnboarding: Bool
    public var reminderEnabled: Bool
    /// Minutes from midnight local; ignored when reminder disabled.
    public var reminderMinuteOfDay: Int

    public init(
        appearance: Appearance = .system,
        slotCount: FocusSlotCount = .three,
        hasCompletedOnboarding: Bool = false,
        reminderEnabled: Bool = false,
        reminderMinuteOfDay: Int = 9 * 60
    ) {
        self.appearance = appearance
        self.slotCount = slotCount
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.reminderEnabled = reminderEnabled
        self.reminderMinuteOfDay = reminderMinuteOfDay
    }

    public static let `default` = AppPreferences()
}

public struct AppSnapshot: Codable, Equatable, Sendable {
    public var preferences: AppPreferences
    public var categories: [FocusCategory]
    public var checkIns: [CategoryCheckIn]

    public init(
        preferences: AppPreferences = .default,
        categories: [FocusCategory] = [],
        checkIns: [CategoryCheckIn] = []
    ) {
        self.preferences = preferences
        self.categories = categories
        self.checkIns = checkIns
    }

    public static let empty = AppSnapshot()
}
