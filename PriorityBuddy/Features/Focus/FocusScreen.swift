import SwiftUI

struct FocusScreen: View {
    @EnvironmentObject private var session: AppSession
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Binding var path: NavigationPath
    @State private var showNewCategory = false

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
                        VStack(alignment: .leading, spacing: Spacing.m) {
                            SectionHeader(title: "Categories", addLabel: "New category") {
                                showNewCategory = true
                            }
                            categoryList(columns: columns)
                        }
                        .padding(.vertical, columns ? Spacing.s : Spacing.l)
                    }
                }
            }
            .tabBarScrollClearance()
            .background(Color.pbBackground)
            .navigationTitle("Focus")
            .shortHeightNavigationTitle()
            .navigationDestination(for: UUID.self) { id in
                if let category = session.snapshot.categories.first(where: { $0.id == id }) {
                    CategoryDetailScreen(categoryID: category.id)
                }
            }
            .sheet(isPresented: $showNewCategory) {
                NewCategorySheet()
            }
        }
    }

    @ViewBuilder
    private func categoryList(columns: Bool) -> some View {
        if session.snapshot.categories.isEmpty {
            EmptyState(
                systemImage: "square.stack.3d.up",
                title: "Where do you get stuck choosing?",
                message: "Add a category for that urge — games, books, learning, exercise — then keep a shortlist of 3 or 5.",
                actionTitle: "New category",
                action: { showNewCategory = true }
            )
        } else if columns {
            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: Spacing.m), GridItem(.flexible(), spacing: Spacing.m)],
                alignment: .leading,
                spacing: Spacing.m
            ) {
                categoryLinks
            }
        } else {
            VStack(alignment: .leading, spacing: Spacing.m) {
                categoryLinks
            }
        }
    }

    private var categoryLinks: some View {
        ForEach(session.snapshot.categories.sorted { $0.sortIndex < $1.sortIndex }) { category in
            NavigationLink(value: category.id) {
                CategoryCard(
                    category: category,
                    slotCount: session.slotCount,
                    checkedInToday: CheckInLogic.checkIn(
                        for: category.id,
                        dayKey: CheckInLogic.dayKey(for: Date()),
                        in: session.snapshot.checkIns
                    ) != nil
                )
            }
            .buttonStyle(.plain)
        }
    }
}

struct CategoryCard: View {
    let category: FocusCategory
    let slotCount: FocusSlotCount
    let checkedInToday: Bool

    var body: some View {
        Card {
            HStack(spacing: Spacing.m) {
                CategoryMark(
                    emoji: category.emoji,
                    symbolName: category.symbolName,
                    accentColorName: category.accentColorName,
                    font: .title2,
                    badge: true
                )
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(category.name)
                        .font(.headline)
                        .foregroundStyle(Color.pbTextPrimary)
                    Text("\(category.activeItems.count)/\(slotCount.rawValue) on shortlist · \(checkedInToday ? "Checked in" : "Not today yet")")
                        .font(.subheadline)
                        .foregroundStyle(Color.pbTextSecondary)
                }
                Spacer()
                SlotDots(filled: category.activeItems.count, total: slotCount.rawValue)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
