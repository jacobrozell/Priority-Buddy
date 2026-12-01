import SwiftUI

struct TodayScreen: View {
    @EnvironmentObject private var session: AppSession
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var productiveOnly = false
    @State private var checkInCategory: FocusCategory?
    @State private var showSettings = false
    @State private var replayOnboarding = false
    @State private var replayAfterSettings = false
    @State private var stuckSwap: StuckSwapTarget?
    @State private var editing: ItemEditTarget?
    @State private var dismissedStuckIDs: Set<UUID> = []

    private var todayKey: String { CheckInLogic.dayKey(for: Date()) }

    private var pendingIDs: Set<UUID> {
        Set(
            CheckInLogic.pendingCategoryIDs(
                categories: session.snapshot.categories,
                checkIns: session.snapshot.checkIns,
                dayKey: todayKey
            )
        )
    }

    private var pendingCategories: [FocusCategory] {
        session.snapshot.categories
            .filter { pendingIDs.contains($0.id) }
            .sorted { $0.sortIndex < $1.sortIndex }
    }

    private var todayStuck: (category: FocusCategory, item: FocusItem)? {
        for category in session.snapshot.categories.sorted(by: { $0.sortIndex < $1.sortIndex }) {
            if let item = FocusListLogic.stuckActiveItems(
                in: category,
                checkIns: session.snapshot.checkIns
            ).first(where: { !dismissedStuckIDs.contains($0.id) }) {
                return (category, item)
            }
        }
        return nil
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                let columns = AdaptiveLayout.usesLandscapeColumns(
                    vertical: verticalSizeClass,
                    width: geo.size.width,
                    dynamicType: dynamicTypeSize
                )
                ScrollView {
                    ReadableColumn {
                        VStack(alignment: .leading, spacing: columns ? Spacing.m : Spacing.l) {
                            // Titles first — answer “what now?” before check-in chrome.
                            glanceSections(columns: columns)
                            if !session.snapshot.categories.isEmpty {
                                filterRow
                                if !LaunchFlags.hidesTodayCheckInStrip {
                                    checkInStrip
                                }
                            }
                            if let stuck = todayStuck {
                                StuckFocusBanner(
                                    itemTitle: stuck.item.title,
                                    canSwap: !stuck.category.backlogItems.isEmpty,
                                    onSwap: { handleStuckSwap(stuck.category, item: stuck.item) },
                                    onKeep: { dismissedStuckIDs.insert(stuck.item.id) }
                                )
                            }
                        }
                        .padding(.vertical, columns ? Spacing.s : Spacing.l)
                    }
                }
            }
            .tabBarScrollClearance()
            .background(Color.pbBackground)
            .navigationTitle("Today")
            .shortHeightNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                }
            }
            .sheet(item: $checkInCategory) { category in
                CheckInSheet(category: category)
            }
            .sheet(item: $stuckSwap) { target in
                StuckSwapSheet(category: target.category, stuckActiveID: target.stuckActiveID)
            }
            .sheet(isPresented: $showSettings, onDismiss: {
                if replayAfterSettings {
                    replayAfterSettings = false
                    replayOnboarding = true
                }
            }) {
                SettingsScreen {
                    replayAfterSettings = true
                }
            }
            .fullScreenCover(isPresented: $replayOnboarding) {
                OnboardingView(replay: true)
                    .environmentObject(session)
            }
            .sheet(item: $editing) { target in
                AddItemSheet(categoryID: target.categoryID, item: target.item)
            }
            .navigationDestination(for: UUID.self) { id in
                CategoryDetailScreen(categoryID: id)
            }
        }
    }

    private func handleStuckSwap(_ category: FocusCategory, item: FocusItem) {
        if category.backlogItems.isEmpty {
            if case .success(let updated) = FocusListLogic.moveToBacklog(id: item.id, in: category) {
                session.upsertCategory(updated)
            }
            dismissedStuckIDs.insert(item.id)
        } else {
            stuckSwap = StuckSwapTarget(category: category, stuckActiveID: item.id)
        }
    }

    private var filterRow: some View {
        HStack(spacing: Spacing.s) {
            filterChip("All", selected: !productiveOnly) { productiveOnly = false }
            filterChip("Productive", selected: productiveOnly) { productiveOnly = true }
            Spacer(minLength: 0)
        }
        .accessibilityHint("Filters the shortlist above. Optional.")
    }

    private func filterChip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, Spacing.m)
                .padding(.vertical, Spacing.s)
                .foregroundStyle(selected ? Color.pbOnBrand : Color.pbTextPrimary)
                .background(
                    selected ? Color.pbBrand : Color.pbSurfaceMuted,
                    in: Capsule()
                )
        }
        .buttonStyle(.pressable)
    }

    @ViewBuilder
    private var checkInStrip: some View {
        let pending = pendingCategories

        if pending.isEmpty {
            Text("You’re set for today.")
                .font(.subheadline)
                .foregroundStyle(Color.pbTextSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel("You’re set for today")
        } else {
            VStack(alignment: .leading, spacing: Spacing.s) {
                Text("CHECK IN")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.pbTextSecondary)
                    .accessibilityAddTraits(.isHeader)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.s) {
                        ForEach(pending) { category in
                            Button {
                                checkInCategory = category
                            } label: {
                                HStack(spacing: Spacing.s) {
                                    CategoryMark(
                                        emoji: category.emoji,
                                        symbolName: category.symbolName,
                                        accentColorName: category.accentColorName,
                                        font: .subheadline
                                    )
                                    Text(category.name)
                                }
                                .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, Spacing.m)
                                    .padding(.vertical, Spacing.s)
                                    .frame(minHeight: 44)
                                    .background(Color.pbSurfaceMuted, in: Capsule())
                                    .foregroundStyle(Color.pbTextPrimary)
                            }
                            .buttonStyle(.pressable)
                            .accessibilityHint("Logs whether you touched this shortlist today")
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func glanceSections(columns: Bool) -> some View {
        if session.snapshot.categories.isEmpty {
            EmptyState(
                systemImage: "target",
                title: "Nothing on your shortlist yet",
                message: "When you get stuck choosing — games, books, learning — keep a short list here so the answer is ready."
            )
        } else if columns {
            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: Spacing.m), GridItem(.flexible(), spacing: Spacing.m)],
                alignment: .leading,
                spacing: Spacing.m
            ) {
                categoryCells(compact: true)
            }
        } else {
            VStack(alignment: .leading, spacing: Spacing.l) {
                categoryCells(compact: false)
            }
        }
    }

    @ViewBuilder
    private func categoryCells(compact: Bool) -> some View {
        ForEach(session.snapshot.categories.sorted { $0.sortIndex < $1.sortIndex }) { category in
            let items = category.activeItems.filter { !productiveOnly || $0.isProductive }
            if !productiveOnly || !items.isEmpty {
                categoryGlance(category: category, items: items, compact: compact)
            }
        }
    }

    private func categoryGlance(category: FocusCategory, items: [FocusItem], compact: Bool) -> some View {
        let pending = pendingIDs.contains(category.id)
        return VStack(alignment: .leading, spacing: Spacing.s) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
                NavigationLink(value: category.id) {
                    HStack(spacing: Spacing.xs) {
                        Text(category.name.uppercased())
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Color.pbTextSecondary)
                        CategoryMark(
                            emoji: category.emoji,
                            symbolName: category.symbolName,
                            accentColorName: category.accentColorName,
                            font: .footnote
                        )
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(category.name)
                .accessibilityHint("Opens this category")
                Spacer(minLength: 0)
                SlotDots(filled: category.activeItems.count, total: session.slotCount.rawValue)
                if pending {
                    Button {
                        checkInCategory = category
                    } label: {
                        Text("Check in")
                            .font(.subheadline.weight(.semibold))
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.pressable)
                    .foregroundStyle(Color.pbBrand)
                }
            }

            if items.isEmpty {
                Text(productiveOnly
                     ? "Nothing tagged Productive in this shortlist."
                     : "No focus items yet — name a few on the Focus tab.")
                    .font(.body)
                    .foregroundStyle(Color.pbTextSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, Spacing.xs)
            } else {
                VStack(alignment: .leading, spacing: compact ? Spacing.s : Spacing.m) {
                    ForEach(items) { item in
                        Button {
                            editing = ItemEditTarget(categoryID: category.id, item: item)
                        } label: {
                            FocusItemRow(
                                item: item,
                                titleFirst: true,
                                detailLine: FocusItemDetail.deadlineLine(for: item),
                                reminderLine: FocusItemDetail.reminderLine(for: item),
                                caption: FocusItemCaption.line(for: item, checkIns: session.snapshot.checkIns),
                                streakLine: FocusItemDetail.streakLine(
                                    for: item,
                                    categoryID: category.id,
                                    checkIns: session.snapshot.checkIns
                                )
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Edit deadline, reminder, or notes")
                        .padding(Spacing.m)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.pbSurfaceMuted, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
                    }
                }
            }
        }
        .padding(compact ? Spacing.m : Spacing.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.pbSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .contain)
    }
}

private struct StuckSwapTarget: Identifiable {
    let category: FocusCategory
    let stuckActiveID: UUID
    var id: UUID { stuckActiveID }
}

enum FocusItemCaption {
    /// A line under the title only when there is something to say. Untouched and backlog items stay title-only.
    static func line(
        for item: FocusItem,
        checkIns: [CategoryCheckIn],
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> String? {
        if item.isCompleted {
            if let completedAt = item.completedAt {
                return "Finished \(completedAt.formatted(date: .abbreviated, time: .omitted))"
            }
            return "Finished"
        }
        let today = CheckInLogic.dayKey(for: now, calendar: calendar)
        let touchedDays = checkIns
            .filter { $0.touchedItemIDs.contains(item.id) }
            .map(\.dayKey)
            .sorted()
        if touchedDays.contains(today) {
            return "Today"
        }
        if let last = touchedDays.last, let date = CheckInLogic.date(fromDayKey: last, calendar: calendar) {
            return date.formatted(date: .abbreviated, time: .omitted)
        }
        return nil
    }
}

struct FocusItemRow: View {
    let item: FocusItem
    var titleFirst: Bool = false
    var detailLine: String? = nil
    var reminderLine: String? = nil
    var caption: String? = nil
    var streakLine: String? = nil

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.s) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(item.title)
                .font(titleFirst ? .title3.weight(.semibold) : .headline)
                .foregroundStyle(Color.pbTextPrimary)
            if let notes = item.notes, !notes.isEmpty {
                Text(notes)
                    .font(.subheadline)
                    .foregroundStyle(Color.pbTextSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let detailLine {
                Text(detailLine)
                    .font(.subheadline)
                    .foregroundStyle(Color.pbTextSecondary)
            }
            if let reminderLine {
                Text(reminderLine)
                    .font(.subheadline)
                    .foregroundStyle(Color.pbTextSecondary)
            }
            if let caption {
                Text(caption)
                    .font(.caption)
                    .foregroundStyle(Color.pbTextSecondary)
            }
            if let streakLine {
                Text(streakLine)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.pbBrand)
            }
            if !item.tags.isEmpty {
                HStack(spacing: Spacing.xs) {
                    ForEach(item.tags, id: \.self) { tag in
                        Text(tagDisplay(tag))
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, Spacing.s)
                            .padding(.vertical, 2)
                            .foregroundStyle(tagIsProductive(tag) ? Color.pbProductive : Color.pbBrand)
                            .background(
                                tagIsProductive(tag) ? Color.pbProductiveSoft : Color.pbBrandSoft,
                                in: Capsule()
                            )
                    }
                }
            }
            }
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.pbTextSecondary)
                .padding(.top, Spacing.xs)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Edits this item")
    }

    private func tagIsProductive(_ tag: String) -> Bool {
        tag.caseInsensitiveCompare(PresetTag.productive.rawValue) == .orderedSame
    }

    private func tagDisplay(_ tag: String) -> String {
        PresetTag(rawValue: tag.lowercased())?.displayName ?? tag
    }
}
