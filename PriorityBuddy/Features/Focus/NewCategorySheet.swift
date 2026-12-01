import SwiftUI

struct NewCategorySheet: View {
    @EnvironmentObject private var session: AppSession
    @Environment(\.dismiss) private var dismiss

    var existing: FocusCategory? = nil

    @State private var name = ""
    @State private var symbolName = "target"
    @State private var emoji = ""
    @State private var accentColorName = "blue"

    init(existing: FocusCategory? = nil) {
        self.existing = existing
        _name = State(initialValue: existing?.name ?? "")
        _symbolName = State(initialValue: existing?.symbolName ?? "target")
        _emoji = State(initialValue: existing?.emoji ?? "")
        _accentColorName = State(initialValue: existing?.accentColorName ?? "blue")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.m) {
                    CategoryEditor(name: $name, emoji: $emoji, accentColorName: $accentColorName)
                    Text("Pick a place you get stuck choosing — not a chore list.")
                        .font(.footnote)
                        .foregroundStyle(Color.pbTextSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, Spacing.s)
                }
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .padding(Spacing.l)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.pbBackground.ignoresSafeArea())
            .navigationTitle(existing == nil ? "New category" : "Edit category")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(existing == nil ? "Create" : "Save") { save() }
                        .disabled(trimmedName.isEmpty)
                }
            }
        }
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var storedEmoji: String? {
        let trimmed = emoji.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private func save() {
        guard !trimmedName.isEmpty else { return }
        if var category = existing {
            category.name = trimmedName
            category.symbolName = symbolName
            category.emoji = storedEmoji
            category.accentColorName = accentColorName
            session.upsertCategory(category)
        } else {
            let category = FocusCategory(
                name: trimmedName,
                symbolName: symbolName,
                accentColorName: accentColorName,
                emoji: storedEmoji,
                sortIndex: session.snapshot.categories.count
            )
            session.upsertCategory(category)
        }
        dismiss()
    }
}
