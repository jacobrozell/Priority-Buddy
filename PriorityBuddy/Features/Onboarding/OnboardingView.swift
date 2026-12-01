import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var session: AppSession
    @State private var step = 0
    @State private var slotCount: FocusSlotCount = .three
    @State private var categoryName = "Games"
    @State private var symbolName = "gamecontroller"
    @State private var firstTitles: [String] = ["", "", ""]

    var body: some View {
        NavigationStack {
            VStack(spacing: Spacing.l) {
                switch step {
                case 0:
                    welcome
                case 1:
                    slotPicker
                case 2:
                    categoryStep
                default:
                    itemsStep
                }
                Spacer()
                PrimaryButton(title: step >= 3 ? "Done" : "Continue") {
                    advance()
                }
            }
            .padding(Spacing.l)
            .background(Color.pbBackground.ignoresSafeArea())
            .navigationTitle("Priority Buddy")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text("Focus on a few things")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Color.pbTextPrimary)
            Text("When you get stuck choosing — a game, a book, a workout — open this and see the short list you already named. Not another endless to-do.")
                .foregroundStyle(Color.pbTextSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var slotPicker: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text("How many on your shortlist?")
                .font(.title2.weight(.bold))
            Text("3 is recommended for ADHD focus. Keep it small so the answer is obvious. Change anytime in Settings.")
                .foregroundStyle(Color.pbTextSecondary)
            Picker("Slots", selection: $slotCount) {
                ForEach(FocusSlotCount.allCases) { count in
                    Text(count.displayName).tag(count)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: slotCount) { _, newValue in
                resizeTitleFields(to: newValue.rawValue)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var categoryStep: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text("Where do you get stuck choosing?")
                .font(.title2.weight(.bold))
            Text("A category is a context — Games, Books, Learning — not a project folder.")
                .foregroundStyle(Color.pbTextSecondary)
            TextField("Category name", text: $categoryName)
                .textFieldStyle(.roundedBorder)
            Picker("Icon", selection: $symbolName) {
                Label("Games", systemImage: "gamecontroller").tag("gamecontroller")
                Label("Books", systemImage: "book").tag("book")
                Label("Learning", systemImage: "graduationcap").tag("graduationcap")
                Label("Exercise", systemImage: "figure.run").tag("figure.run")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var itemsStep: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Text("Name what you’re focused on")
                .font(.title2.weight(.bold))
            Text("Up to \(slotCount.rawValue). These are the titles you’ll see when the urge hits. Skip and add later if you want.")
                .foregroundStyle(Color.pbTextSecondary)
            ForEach(firstTitles.indices, id: \.self) { index in
                TextField("Focus \(index + 1)", text: $firstTitles[index])
                    .textFieldStyle(.roundedBorder)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func resizeTitleFields(to count: Int) {
        if firstTitles.count < count {
            firstTitles.append(contentsOf: Array(repeating: "", count: count - firstTitles.count))
        } else if firstTitles.count > count {
            firstTitles = Array(firstTitles.prefix(count))
        }
    }

    private func advance() {
        if step < 3 {
            if step == 1 { resizeTitleFields(to: slotCount.rawValue) }
            step += 1
            return
        }
        finish()
    }

    private func finish() {
        var category = FocusCategory(
            name: categoryName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? "Focus"
                : categoryName.trimmingCharacters(in: .whitespacesAndNewlines),
            symbolName: symbolName,
            sortIndex: 0
        )
        for title in firstTitles {
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            if case .success(let updated) = FocusListLogic.addItem(
                title: trimmed,
                to: category,
                placement: .active,
                slotCount: slotCount
            ) {
                category = updated
            }
        }
        var next = AppSnapshot(
            preferences: AppPreferences(slotCount: slotCount, hasCompletedOnboarding: true),
            categories: categoryName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && category.items.isEmpty
                ? []
                : [category],
            checkIns: []
        )
        // Always mark onboarding done even if user left category empty.
        next.preferences.hasCompletedOnboarding = true
        next.preferences.slotCount = slotCount
        session.save(next)
    }
}
