import SwiftUI

struct SettingsScreen: View {
    var onReplayOnboarding: () -> Void = {}

    @EnvironmentObject private var session: AppSession
    @Environment(\.dismiss) private var dismiss
    @State private var pendingSlot: FocusSlotCount?
    @State private var confirmShrink = false
    @State private var reminderDenied = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Shortlist size", selection: Binding(
                        get: { session.slotCount },
                        set: { proposeSlotCount($0) }
                    )) {
                        ForEach(FocusSlotCount.allCases) { count in
                            Text(count.displayName).tag(count)
                        }
                    }
                    Picker("Appearance", selection: Binding(
                        get: { session.snapshot.preferences.appearance },
                        set: { appearance in
                            session.updatePreferences { $0.appearance = appearance }
                        }
                    )) {
                        ForEach(Appearance.allCases) { appearance in
                            Text(appearance.displayName).tag(appearance)
                        }
                    }
                } footer: {
                    Text("3 is recommended for ADHD focus — small enough that the answer is obvious. Shrinking from 5 moves extras to backlog.")
                }

                Section {
                    Button("Show intro again") {
                        onReplayOnboarding()
                        dismiss()
                    }
                } footer: {
                    Text("Your shortlist stays. This only walks through the intro again.")
                }

                Section {
                    Toggle("Daily reminder", isOn: reminderEnabled)
                    if session.snapshot.preferences.reminderEnabled {
                        DatePicker("Time", selection: reminderTime, displayedComponents: .hourAndMinute)
                    }
                } footer: {
                    Text(reminderDenied
                         ? "Reminders stay off until notifications are allowed in Settings."
                         : "One notification a day. It opens Today. Off unless you turn it on.")
                }

                Section {
                    Text("Add Focus Glance or Check-in from the home-screen widget gallery. Open the widget instead of scrolling your library when the urge hits. Widgets update when you check in or edit your shortlist.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Widgets")
                }

                Section {
                    Text("Free. On your device. No account.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    LabeledContent("Version", value: "1.0.0 (1)")
                    Link("Privacy", destination: AppLinks.privacy)
                    Link("Support", destination: AppLinks.support)
                } header: {
                    Text("About")
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog(
                "Shrink shortlist to 3?",
                isPresented: $confirmShrink,
                titleVisibility: .visible
            ) {
                Button("Keep first 3, move extras to backlog", role: .destructive) {
                    if let pendingSlot {
                        session.updatePreferences { $0.slotCount = pendingSlot }
                    }
                    pendingSlot = nil
                }
                Button("Cancel", role: .cancel) {
                    pendingSlot = nil
                }
            } message: {
                Text("Each category keeps its first 3 shortlist items by order. The rest move to backlog — nothing is deleted.")
            }
        }
    }

    private var reminderEnabled: Binding<Bool> {
        Binding(
            get: { session.snapshot.preferences.reminderEnabled },
            set: { enabled in
                if enabled {
                    Task { await enableReminder() }
                } else {
                    reminderDenied = false
                    session.updatePreferences { $0.reminderEnabled = false }
                }
            }
        )
    }

    private var reminderTime: Binding<Date> {
        Binding(
            get: {
                let minutes = session.snapshot.preferences.reminderMinuteOfDay
                return Calendar.current.date(
                    bySettingHour: minutes / 60,
                    minute: minutes % 60,
                    second: 0,
                    of: Date()
                ) ?? Date()
            },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                let minutes = (parts.hour ?? 9) * 60 + (parts.minute ?? 0)
                session.updatePreferences { $0.reminderMinuteOfDay = minutes }
            }
        )
    }

    private func enableReminder() async {
        let allowed = await ItemReminderScheduler.requestPermissionIfNeeded()
        reminderDenied = !allowed
        guard allowed else { return }
        session.updatePreferences { $0.reminderEnabled = true }
    }

    private func proposeSlotCount(_ newValue: FocusSlotCount) {
        if newValue.rawValue < session.slotCount.rawValue {
            pendingSlot = newValue
            confirmShrink = true
        } else {
            session.updatePreferences { $0.slotCount = newValue }
        }
    }
}
