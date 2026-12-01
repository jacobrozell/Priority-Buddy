import SwiftUI

struct FocusScreen: View {
    @EnvironmentObject private var session: AppSession
    @Binding var path: NavigationPath
    @State private var showNewCategory = false

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                ReadableColumn {
                    VStack(alignment: .leading, spacing: Spacing.m) {
                        SectionHeader(title: "Categories", addLabel: "New category") {
                            showNewCategory = true
                        }

                        if session.snapshot.categories.isEmpty {
                            EmptyState(
                                systemImage: "square.stack.3d.up",
                                title: "Where do you get stuck choosing?",
                                message: "Add a category for that urge — games, books, learning, exercise — then keep a shortlist of 3 or 5.",
                                actionTitle: "New category",
                                action: { showNewCategory = true }
                            )
                        } else {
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
                    .padding(.vertical, Spacing.l)
                }
            }
            .contentMargins(.bottom, 112, for: .scrollContent)
            .background(Color.pbBackground)
            .navigationTitle("Focus")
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
}

struct CategoryCard: View {
    let category: FocusCategory
    let slotCount: FocusSlotCount
    let checkedInToday: Bool

    var body: some View {
        Card {
            HStack(spacing: Spacing.m) {
                Image(systemName: category.symbolName)
                    .font(.title2)
                    .foregroundStyle(Color.pbBrand)
                    .frame(width: 44, height: 44)
                    .background(Color.pbBrandSoft, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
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
