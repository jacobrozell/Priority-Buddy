import Foundation

enum OnboardingCompletion: Equatable {
    case skipped(slotCount: FocusSlotCount)
    case finished(
        slotCount: FocusSlotCount,
        categoryName: String,
        symbolName: String,
        emoji: String?,
        accentColorName: String,
        titles: [String]
    )
}

enum OnboardingLogic {
    /// First launch replaces the store with the setup the person just entered.
    /// A replay only marks the intro seen again and leaves categories, check-ins, and reminders alone.
    static func apply(
        existing: AppSnapshot,
        completion: OnboardingCompletion,
        replay: Bool
    ) -> AppSnapshot {
        if replay {
            var next = existing
            next.preferences.hasCompletedOnboarding = true
            return next
        }

        switch completion {
        case .skipped(let slotCount):
            return AppSnapshot(
                preferences: AppPreferences(slotCount: slotCount, hasCompletedOnboarding: true)
            )
        case .finished(let slotCount, let categoryName, let symbolName, let emoji, let accentColorName, let titles):
            let trimmedName = categoryName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedName.isEmpty else {
                return AppSnapshot(
                    preferences: AppPreferences(slotCount: slotCount, hasCompletedOnboarding: true)
                )
            }
            var category = FocusCategory(
                name: trimmedName,
                symbolName: symbolName,
                accentColorName: accentColorName,
                emoji: emoji,
                sortIndex: 0
            )
            for title in titles {
                if case .success(let updated) = FocusListLogic.addItem(
                    title: title,
                    to: category,
                    placement: .active,
                    slotCount: slotCount
                ) {
                    category = updated
                }
            }
            return AppSnapshot(
                preferences: AppPreferences(slotCount: slotCount, hasCompletedOnboarding: true),
                categories: [category]
            )
        }
    }

    static func titleFields(_ titles: [String], count: Int) -> [String] {
        if titles.count < count {
            return titles + Array(repeating: "", count: count - titles.count)
        }
        return Array(titles.prefix(count))
    }
}
