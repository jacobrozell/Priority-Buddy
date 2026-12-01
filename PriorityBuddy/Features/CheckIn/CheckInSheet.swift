import SwiftUI

struct CheckInSheet: View {
    @EnvironmentObject private var session: AppSession
    @Environment(\.dismiss) private var dismiss
    let category: FocusCategory

    @State private var outcome: CheckInOutcome = .didSomething
    @State private var touched: Set<UUID> = []
    @State private var note = ""
    @State private var savedTrigger = false

    private var dayKey: String { CheckInLogic.dayKey(for: Date()) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Today", selection: $outcome) {
                        Text("Did something").tag(CheckInOutcome.didSomething)
                        Text("Skipped").tag(CheckInOutcome.skipped)
                        Text("Not today").tag(CheckInOutcome.notToday)
                    }
                    .pickerStyle(.inline)
                } header: {
                    Text(category.name)
                } footer: {
                    Text("Any answer is fine. Skipped and Not today don’t mean you failed — they keep the day honest.")
                }
                if outcome == .didSomething {
                    Section("Which shortlist items?") {
                        ForEach(category.activeItems) { item in
                            Toggle(item.title, isOn: Binding(
                                get: { touched.contains(item.id) },
                                set: { on in
                                    if on { touched.insert(item.id) } else { touched.remove(item.id) }
                                }
                            ))
                        }
                    }
                }
                Section("Note") {
                    TextField("Optional", text: $note, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("Check in")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
            .sensoryFeedback(.success, trigger: savedTrigger)
            .onAppear {
                if let existing = CheckInLogic.checkIn(
                    for: category.id,
                    dayKey: dayKey,
                    in: session.snapshot.checkIns
                ) {
                    outcome = existing.outcome
                    touched = Set(existing.touchedItemIDs)
                    note = existing.note ?? ""
                }
            }
        }
    }

    private func save() {
        let next = CheckInLogic.upsert(
            categoryID: category.id,
            dayKey: dayKey,
            outcome: outcome,
            touchedItemIDs: Array(touched),
            note: note,
            into: session.snapshot.checkIns
        )
        session.saveCheckIns(next)
        savedTrigger.toggle()
        dismiss()
    }
}
