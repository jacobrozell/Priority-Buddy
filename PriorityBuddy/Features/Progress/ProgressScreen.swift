import SwiftUI

struct ProgressScreen: View {
    @EnvironmentObject private var session: AppSession
    @Environment(\.calendar) private var calendar
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var visibleMonth: Date = Date()
    @State private var filterCategoryID: UUID?
    @State private var path = NavigationPath()

    private var todayKey: String { CheckInLogic.dayKey(for: Date(), calendar: calendar) }

    var body: some View {
        NavigationStack(path: $path) {
            GeometryReader { geo in
                let columns = AdaptiveLayout.usesLandscapeColumns(
                    vertical: verticalSizeClass,
                    width: geo.size.width,
                    dynamicType: dynamicTypeSize
                )
                ScrollView {
                    ReadableColumn {
                        progressStack(columns: columns)
                            .padding(.vertical, columns ? Spacing.s : Spacing.l)
                    }
                }
            }
            .tabBarScrollClearance()
            .background(Color.pbBackground)
            .navigationTitle("Progress")
            .navigationBarTitleDisplayMode(
                (LaunchFlags.isProgressScreenshot && horizontalSizeClass == .compact)
                    || AdaptiveLayout.isShortHeight(vertical: verticalSizeClass)
                    ? .inline : .large
            )
            .navigationDestination(for: UUID.self) { id in
                CategoryProgressScreen(categoryID: id)
            }
        }
    }

    @ViewBuilder
    private func progressStack(columns: Bool) -> some View {
        if columns {
            VStack(alignment: .leading, spacing: Spacing.m) {
                summaryCard
                HStack(alignment: .top, spacing: Spacing.m) {
                    streaksCard
                        .frame(maxWidth: .infinity, alignment: .leading)
                    calendarCard
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                completionsCard
            }
        } else {
            VStack(alignment: .leading, spacing: Spacing.l) {
                summaryCard
                streaksCard
                calendarCard
                if !(LaunchFlags.isProgressScreenshot && horizontalSizeClass == .compact) {
                    completionsCard
                }
            }
        }
    }

    private var summaryCard: some View {
        let pending = CheckInLogic.pendingCategoryIDs(
            categories: session.snapshot.categories,
            checkIns: session.snapshot.checkIns,
            dayKey: todayKey
        ).count
        let total = session.snapshot.categories.count
        let weekDays = CheckInLogic.presentDaysThisWeek(
            checkIns: session.snapshot.checkIns,
            now: Date(),
            calendar: calendar
        )
        return Card {
            VStack(alignment: .leading, spacing: Spacing.s) {
                Text("Today")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.pbTextSecondary)
                Text(total == 0 ? "No categories yet" : "\(total - pending) of \(total) checked in")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.pbTextPrimary)
                Text(weekCaption(weekDays))
                    .font(.subheadline)
                    .foregroundStyle(Color.pbTextSecondary)
            }
        }
    }

    private var streaksCard: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.m) {
                Text("Streaks")
                    .font(.headline)
                    .foregroundStyle(Color.pbTextPrimary)
                Text("One miss pauses; two in a row ends the streak.")
                    .font(.footnote)
                    .foregroundStyle(Color.pbTextSecondary)
                if session.snapshot.categories.isEmpty {
                    Text("Check in from Today and streaks show up here — no shame for a soft miss.")
                        .foregroundStyle(Color.pbTextSecondary)
                } else {
                    ForEach(session.snapshot.categories.sorted { $0.sortIndex < $1.sortIndex }) { category in
                        let streak = CheckInLogic.streak(
                            categoryID: category.id,
                            checkIns: session.snapshot.checkIns,
                            endingOn: todayKey,
                            calendar: calendar
                        )
                        NavigationLink(value: category.id) {
                            HStack(alignment: .center, spacing: Spacing.s) {
                                HStack(spacing: Spacing.s) {
                                    CategoryMark(
                                        emoji: category.emoji,
                                        symbolName: category.symbolName,
                                        accentColorName: category.accentColorName
                                    )
                                    Text(category.name)
                                        .foregroundStyle(Color.pbTextPrimary)
                                }
                                Spacer(minLength: Spacing.s)
                                HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                                    Text("\(streak)")
                                        .font(.title3.monospacedDigit().weight(.bold))
                                        .foregroundStyle(Color.pbBrand)
                                    Text(streak == 1 ? "day" : "days")
                                        .font(.footnote.weight(.semibold))
                                        .foregroundStyle(Color.pbTextSecondary)
                                }
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(Color.pbTextSecondary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Opens this category’s calendar")
                    }
                }
            }
        }
    }

    private var calendarCard: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.m) {
                monthHeader
                if !session.snapshot.categories.isEmpty {
                    categoryFilter
                }
                MonthCalendar(
                    month: visibleMonth,
                    markFor: { day in
                        CheckInLogic.dayMark(
                            dayKey: CheckInLogic.dayKey(for: day, calendar: calendar),
                            checkIns: session.snapshot.checkIns,
                            categoryID: filterCategoryID
                        )
                    }
                )
                calendarLegend
            }
        }
    }

    private var monthHeader: some View {
        HStack {
            Button {
                shiftMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.body.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .foregroundStyle(Color.pbTextPrimary)
            }
            .accessibilityLabel("Previous month")

            Spacer()

            Text(visibleMonth.formatted(.dateTime.month(.wide).year()))
                .font(.headline)
                .foregroundStyle(Color.pbTextPrimary)
                .accessibilityAddTraits(.isHeader)

            Spacer()

            Button {
                shiftMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.body.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .foregroundStyle(canGoForward ? Color.pbTextPrimary : Color.pbTextSecondary)
            }
            .disabled(!canGoForward)
            .accessibilityLabel("Next month")
        }
    }

    private var categoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.s) {
                filterChip(title: "All", selected: filterCategoryID == nil) {
                    filterCategoryID = nil
                }
                ForEach(session.snapshot.categories.sorted { $0.sortIndex < $1.sortIndex }) { category in
                    filterChip(title: category.name, selected: filterCategoryID == category.id) {
                        filterCategoryID = category.id
                    }
                }
            }
        }
        .accessibilityLabel("Calendar category filter")
    }

    private func filterChip(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, Spacing.m)
                .padding(.vertical, Spacing.s)
                .frame(minHeight: 44)
                .foregroundStyle(selected ? Color.pbOnBrand : Color.pbTextPrimary)
                .background(
                    selected ? Color.pbBrand : Color.pbSurfaceMuted,
                    in: Capsule()
                )
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var calendarLegend: some View {
        HStack(spacing: Spacing.l) {
            legendItem(mark: .present, title: "Checked in")
            legendItem(mark: .softMiss, title: "Not today")
            legendItem(mark: .empty, title: "No check-in")
        }
        .font(.caption)
        .foregroundStyle(Color.pbTextSecondary)
    }

    private func legendItem(mark: CheckInDayMark, title: String) -> some View {
        HStack(spacing: Spacing.xs) {
            CheckInDayMarkView(mark: mark, size: 10)
            Text(title)
        }
        .accessibilityElement(children: .combine)
    }

    private var completionsCard: some View {
        let completed = session.snapshot.categories.flatMap(\.completedItems)
        let year = calendar.component(.year, from: Date())
        let thisYear = completed.filter { item in
            guard let completedAt = item.completedAt else { return false }
            return calendar.component(.year, from: completedAt) == year
        }.count
        return Card {
            VStack(alignment: .leading, spacing: Spacing.s) {
                Text("Completed focus items")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.pbTextSecondary)
                Text("\(completed.count)")
                    .font(.system(.largeTitle, design: .rounded).weight(.bold).monospacedDigit())
                    .foregroundStyle(Color.pbTextPrimary)
                Text("\(thisYear) this year")
                    .font(.subheadline)
                    .foregroundStyle(Color.pbTextSecondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(completed.count) completed, \(thisYear) this year")
        }
    }

    private var canGoForward: Bool {
        let thisMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: Date())) ?? Date()
        let visible = calendar.date(from: calendar.dateComponents([.year, .month], from: visibleMonth)) ?? visibleMonth
        return visible < thisMonth
    }

    private func shiftMonth(by value: Int) {
        guard let next = calendar.date(byAdding: .month, value: value, to: visibleMonth) else { return }
        let thisMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: Date())) ?? Date()
        let candidate = calendar.date(from: calendar.dateComponents([.year, .month], from: next)) ?? next
        if candidate > thisMonth { return }
        visibleMonth = candidate
    }

    private func weekCaption(_ days: Int) -> String {
        switch days {
        case 0: return "No check-ins this week yet"
        case 1: return "1 day with a check-in this week"
        default: return "\(days) days with a check-in this week"
        }
    }
}

struct CategoryProgressScreen: View {
    @EnvironmentObject private var session: AppSession
    @Environment(\.calendar) private var calendar
    let categoryID: UUID
    @State private var visibleMonth = Date()

    private var category: FocusCategory? {
        session.snapshot.categories.first { $0.id == categoryID }
    }

    private var todayKey: String { CheckInLogic.dayKey(for: Date(), calendar: calendar) }

    var body: some View {
        Group {
            if let category {
                content(category)
            } else {
                Text("Category missing")
                    .foregroundStyle(Color.pbTextSecondary)
            }
        }
        .background(Color.pbBackground)
        .navigationTitle(category?.name ?? "Progress")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(_ category: FocusCategory) -> some View {
        let streak = CheckInLogic.streak(
            categoryID: category.id,
            checkIns: session.snapshot.checkIns,
            endingOn: todayKey,
            calendar: calendar
        )
        return ScrollView {
            ReadableColumn {
                VStack(alignment: .leading, spacing: Spacing.l) {
                    Card {
                        VStack(alignment: .leading, spacing: Spacing.s) {
                            Text("\(streak)")
                                .font(.system(.largeTitle, design: .rounded).weight(.bold).monospacedDigit())
                                .foregroundStyle(Color.pbBrand)
                            Text(streak == 1 ? "day" : "days")
                                .font(.headline)
                                .foregroundStyle(Color.pbTextPrimary)
                            Text("One miss pauses; two in a row ends the streak.")
                                .font(.footnote)
                                .foregroundStyle(Color.pbTextSecondary)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("\(streak) \(streak == 1 ? "day" : "days") streak")
                    }
                    Card {
                        VStack(alignment: .leading, spacing: Spacing.m) {
                            monthHeader
                            MonthCalendar(month: visibleMonth) { day in
                                CheckInLogic.dayMark(
                                    dayKey: CheckInLogic.dayKey(for: day, calendar: calendar),
                                    checkIns: session.snapshot.checkIns,
                                    categoryID: category.id
                                )
                            }
                        }
                    }
                }
                .padding(.vertical, Spacing.l)
            }
        }
        .tabBarScrollClearance()
    }

    private var monthHeader: some View {
        let thisMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: Date())) ?? Date()
        let visible = calendar.date(from: calendar.dateComponents([.year, .month], from: visibleMonth)) ?? visibleMonth
        let canGoForward = visible < thisMonth
        return HStack {
            Button {
                shiftMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Previous month")
            Spacer()
            Text(visibleMonth.formatted(.dateTime.month(.wide).year()))
                .font(.headline)
            Spacer()
            Button {
                shiftMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .frame(width: 44, height: 44)
                    .foregroundStyle(canGoForward ? Color.pbTextPrimary : Color.pbTextSecondary)
            }
            .disabled(!canGoForward)
            .accessibilityLabel("Next month")
        }
    }

    private func shiftMonth(by value: Int) {
        guard let next = calendar.date(byAdding: .month, value: value, to: visibleMonth) else { return }
        let thisMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: Date())) ?? Date()
        let candidate = calendar.date(from: calendar.dateComponents([.year, .month], from: next)) ?? next
        if candidate > thisMonth { return }
        visibleMonth = candidate
    }
}
