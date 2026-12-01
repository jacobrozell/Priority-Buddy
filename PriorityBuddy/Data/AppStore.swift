import Foundation

public enum AppGroup {
    public static let id = "group.com.jacobrozell.PriorityBuddy"
    public static let snapshotKey = "prioritybuddy.snapshot.v1"
}

public protocol SnapshotStore: Sendable {
    func load() -> AppSnapshot
    func save(_ snapshot: AppSnapshot)
}

public final class UserDefaultsSnapshotStore: SnapshotStore, @unchecked Sendable {
    private let defaults: UserDefaults
    private let key: String

    public init(suiteName: String = AppGroup.id, key: String = AppGroup.snapshotKey) {
        self.defaults = UserDefaults(suiteName: suiteName) ?? .standard
        self.key = key
    }

    public func load() -> AppSnapshot {
        guard
            let data = defaults.data(forKey: key),
            let snapshot = try? JSONDecoder().decode(AppSnapshot.self, from: data)
        else { return .empty }
        return snapshot
    }

    public func save(_ snapshot: AppSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: key)
    }
}

public final class InMemorySnapshotStore: SnapshotStore, @unchecked Sendable {
    private var snapshot: AppSnapshot

    public init(snapshot: AppSnapshot = .empty) {
        self.snapshot = snapshot
    }

    public func load() -> AppSnapshot { snapshot }
    public func save(_ snapshot: AppSnapshot) { self.snapshot = snapshot }
}
