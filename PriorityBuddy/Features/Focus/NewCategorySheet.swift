import SwiftUI

struct NewCategorySheet: View {
    @EnvironmentObject private var session: AppSession
    @Environment(\.dismiss) private var dismiss

    var existing: FocusCategory? = nil

    @State private var name = ""
    @State private var symbolName = "gamecontroller"

    init(existing: FocusCategory? = nil) {
        self.existing = existing
        _name = State(initialValue: existing?.name ?? "")
        _symbolName = State(initialValue: existing?.symbolName ?? "gamecontroller")
    }

    private let presets: [(name: String, symbol: String)] = [
        ("Games", "gamecontroller"),
        ("Books", "book"),
        ("Learning", "graduationcap"),
        ("Exercise", "figure.run"),
        ("Custom", "target"),
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                    Picker("Icon", selection: $symbolName) {
                        ForEach(iconChoices, id: \.symbol) { preset in
                            Label(preset.name, systemImage: preset.symbol).tag(preset.symbol)
                        }
                    }
                } header: {
                    Text("Category")
                } footer: {
                    Text("Pick a place you get stuck choosing — not a chore list.")
                }
            }
            .navigationTitle(existing == nil ? "New category" : "Edit category")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(existing == nil ? "Create" : "Save") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private var iconChoices: [(name: String, symbol: String)] {
        if presets.contains(where: { $0.symbol == symbolName }) { return presets }
        return presets + [(name: "Current", symbol: symbolName)]
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if var category = existing {
            category.name = trimmed
            category.symbolName = symbolName
            session.upsertCategory(category)
        } else {
            let category = FocusCategory(
                name: trimmed,
                symbolName: symbolName,
                sortIndex: session.snapshot.categories.count
            )
            session.upsertCategory(category)
        }
        dismiss()
    }
}
