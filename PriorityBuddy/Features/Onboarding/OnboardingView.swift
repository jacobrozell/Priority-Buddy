import SwiftUI

struct OnboardingView: View {
    var replay = false

    @EnvironmentObject private var session: AppSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismiss) private var dismiss
    @State private var step = 0
    @State private var slotCount: FocusSlotCount = .three
    @State private var categoryName = ""
    @State private var emoji = ""
    @State private var accentColorName = "blue"
    @State private var firstTitles: [String] = ["", "", ""]

    private let stepCount = 4

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    stepContent
                        .frame(maxWidth: 560)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, Spacing.l)
                        .padding(.top, Spacing.xl)
                        .padding(.bottom, Spacing.l)
                        .id(step)
                }
                .scrollDismissesKeyboard(.interactively)

                PrimaryButton(title: step >= 3 ? "Done" : "Continue") {
                    advance()
                }
                .disabled(!canAdvance)
                .opacity(canAdvance ? 1 : 0.45)
                .padding(.horizontal, Spacing.l)
                .padding(.top, Spacing.m)
                .padding(.bottom, Spacing.xl)
            }
            .background(Color.pbBackground.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: step)
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            Text("\(step + 1) of \(stepCount)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.pbTextSecondary)
                .accessibilityLabel("Step \(step + 1) of \(stepCount)")
        }
        if step > 0 {
            ToolbarItem(placement: .topBarLeading) {
                Button(action: { step -= 1 }) {
                    Image(systemName: "chevron.left")
                        .font(.body.weight(.semibold))
                }
                .accessibilityLabel("Back")
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button("Skip", action: skip)
                .font(.body.weight(.semibold))
        }
    }

    @ViewBuilder
    private var stepContent: some View {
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
    }

    private var welcome: some View {
        VStack(spacing: Spacing.l) {
            Image(systemName: "target")
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(Color.pbBrand)
                .frame(width: 96, height: 96)
                .background(Color.pbBrandSoft, in: Circle())
                .accessibilityHidden(true)
            VStack(spacing: Spacing.m) {
                Text("Focus on a few things")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(Color.pbTextPrimary)
                    .multilineTextAlignment(.center)
                Text("When you get stuck choosing — a game, a book, a workout — open this and see the short list you already named. Not another endless to-do.")
                    .foregroundStyle(Color.pbTextSecondary)
                    .multilineTextAlignment(.center)
            }
            VStack(alignment: .leading, spacing: Spacing.m) {
                featureRow("3 or 5 on the shortlist", systemImage: "list.number")
                featureRow("The rest wait in the backlog", systemImage: "arrow.left.arrow.right")
                featureRow("Check in without shame", systemImage: "checkmark.circle")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, Spacing.s)
        }
    }

    private func featureRow(_ title: String, systemImage: String) -> some View {
        HStack(spacing: Spacing.m) {
            Image(systemName: systemImage)
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.pbBrand)
                .frame(width: 28)
                .accessibilityHidden(true)
            Text(title)
                .foregroundStyle(Color.pbTextPrimary)
        }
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
                firstTitles = OnboardingLogic.titleFields(firstTitles, count: newValue.rawValue)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var categoryStep: some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            VStack(alignment: .leading, spacing: Spacing.s) {
                Text("Where do you get stuck choosing?")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.pbTextPrimary)
                Text("A category is a context — games, books, learning — not a project folder. Start from a suggestion, or name your own.")
                    .foregroundStyle(Color.pbTextSecondary)
            }
            CategoryEditor(name: $categoryName, emoji: $emoji, accentColorName: $accentColorName)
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

    private func advance() {
        if step == 2, trimmedCategoryName.isEmpty { return }
        if step < 3 {
            if step == 1 {
                firstTitles = OnboardingLogic.titleFields(firstTitles, count: slotCount.rawValue)
            }
            step += 1
            return
        }
        complete(.finished(
            slotCount: slotCount,
            categoryName: categoryName,
            symbolName: "target",
            emoji: storedEmoji,
            accentColorName: accentColorName,
            titles: firstTitles
        ))
    }

    private var trimmedCategoryName: String {
        categoryName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var storedEmoji: String? {
        let trimmed = emoji.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private var canAdvance: Bool {
        step != 2 || !trimmedCategoryName.isEmpty
    }

    private func skip() {
        complete(.skipped(slotCount: slotCount))
    }

    private func complete(_ completion: OnboardingCompletion) {
        let next = OnboardingLogic.apply(
            existing: session.snapshot,
            completion: completion,
            replay: replay
        )
        session.save(next)
        if replay {
            dismiss()
        }
    }
}
