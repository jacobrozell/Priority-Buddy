import SwiftUI

struct ItemEditTarget: Identifiable {
    let categoryID: UUID
    let item: FocusItem
    var id: UUID { item.id }
}

struct AddItemSheet: View {
    @EnvironmentObject private var session: AppSession
    @Environment(\.dismiss) private var dismiss
    let categoryID: UUID
    let item: FocusItem?

    @State private var title = ""
    @State private var notes = ""
    @State private var selectedTags: Set<String> = []
    @State private var customTag = ""
    @State private var deadlineOn = false
    @State private var deadline = Date()
    @State private var reminderOn = false
    @State private var reminderAt = Date()
    @State private var streaksOn = false
    @State private var visibleMonth = Date()
    @State private var notificationsDenied = false
    @State private var confirmDelete = false
    @State private var errorMessage: String?

    init(categoryID: UUID, item: FocusItem? = nil) {
        self.categoryID = categoryID
        self.item = item
        _title = State(initialValue: item?.title ?? "")
        _notes = State(initialValue: item?.notes ?? "")
        _selectedTags = State(initialValue: Set(item?.tags ?? []))
        let calendar = Calendar.current
        let defaultDay = calendar.date(byAdding: .day, value: 7, to: calendar.startOfDay(for: Date())) ?? Date()
        _deadlineOn = State(initialValue: item?.deadline != nil)
        _deadline = State(initialValue: item?.deadline ?? defaultDay)
        let defaultReminder = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: defaultDay) ?? defaultDay
        _reminderOn = State(initialValue: item?.reminderAt != nil)
        _reminderAt = State(initialValue: item?.reminderAt ?? defaultReminder)
        _streaksOn = State(initialValue: item?.streaksEnabled ?? false)
    }

    private var category: FocusCategory? {
        session.snapshot.categories.first { $0.id == categoryID }
    }

    private var liveItem: FocusItem? {
        guard let item else { return nil }
        return category?.items.first { $0.id == item.id } ?? item
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title", text: $title)
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                } header: {
                    Text("Focus item")
                } footer: {
                    if item == nil {
                        Text(category?.isFull(slotCount: session.slotCount) == true
                              ? "Shortlist is full — this goes to backlog unless you free a slot."
                              : "Lands on your shortlist when there’s room; otherwise backlog.")
                    }
                }
                Section("Tags") {
                    ChipWrap(tags: tagChoices, selected: $selectedTags)
                    HStack {
                        TextField("Add tag", text: $customTag)
                        Button("Add") { addCustomTag() }
                            .disabled(customTag.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                Section {
                    Toggle("Deadline", isOn: $deadlineOn)
                    if deadlineOn {
                        DatePicker("Date", selection: $deadline, displayedComponents: .date)
                    }
                    Toggle("Reminder", isOn: $reminderOn)
                    if reminderOn {
                        DatePicker("When", selection: $reminderAt)
                    }
                    Toggle("Streak", isOn: $streaksOn)
                    if let liveItem {
                        Text(FocusItemDetail.statsLine(for: liveItem, checkIns: session.snapshot.checkIns))
                            .font(.subheadline)
                            .foregroundStyle(Color.pbTextSecondary)
                    }
                } header: {
                    Text("Optional")
                } footer: {
                    Text(optionalFooter)
                }
                if let liveItem {
                    Section {
                        itemMonthHeader
                        MonthCalendar(month: visibleMonth) { day in
                            CheckInLogic.itemDayMark(
                                itemID: liveItem.id,
                                categoryID: categoryID,
                                dayKey: CheckInLogic.dayKey(for: day),
                                checkIns: session.snapshot.checkIns
                            )
                        }
                        if streaksOn {
                            Text(streakCaption(liveItem))
                                .font(.subheadline)
                                .foregroundStyle(Color.pbTextSecondary)
                        }
                    } header: {
                        Text("Calendar")
                    }
                }
                if item != nil {
                    Section {
                        Button("Delete", role: .destructive) { confirmDelete = true }
                    }
                }
                if let errorMessage {
                    Text(errorMessage).foregroundStyle(.orange)
                }
            }
            .confirmationDialog(
                "Delete this focus item?",
                isPresented: $confirmDelete,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) { deleteItem() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("It leaves this shortlist.")
            }
            .navigationTitle(item == nil ? "Add focus item" : "Edit focus item")
            .onChange(of: reminderOn) { _, on in
                guard on else {
                    notificationsDenied = false
                    return
                }
                Task {
                    let allowed = await ItemReminderScheduler.requestPermissionIfNeeded()
                    notificationsDenied = !allowed
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private var optionalFooter: String {
        if notificationsDenied && reminderOn {
            return "Nothing here is required. Reminders stay quiet until notifications are allowed in Settings."
        }
        return "Nothing here is required. A deadline, reminder, or streak only shows up if you set it. The streak count shows on the card."
    }

    private var itemMonthHeader: some View {
        let calendar = Calendar.current
        let thisMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: Date())) ?? Date()
        let shown = calendar.date(from: calendar.dateComponents([.year, .month], from: visibleMonth)) ?? visibleMonth
        let canGoForward = shown < thisMonth
        return HStack {
            Button {
                shiftItemMonth(by: -1)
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
                shiftItemMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .frame(width: 44, height: 44)
            }
            .disabled(!canGoForward)
            .accessibilityLabel("Next month")
        }
    }

    private func shiftItemMonth(by delta: Int) {
        if let next = Calendar.current.date(byAdding: .month, value: delta, to: visibleMonth) {
            visibleMonth = next
        }
    }

    private func streakCaption(_ item: FocusItem) -> String {
        let count = CheckInLogic.itemStreak(
            itemID: item.id,
            categoryID: categoryID,
            checkIns: session.snapshot.checkIns,
            endingOn: CheckInLogic.dayKey(for: Date())
        )
        let days = count == 1 ? "1 day" : "\(count) days"
        return "\(days). One miss pauses."
    }

    private var tagChoices: [String] {
        var tags = PresetTag.allCases.map(\.rawValue)
        for tag in selectedTags where !tags.contains(where: { $0.caseInsensitiveCompare(tag) == .orderedSame }) {
            tags.append(tag)
        }
        return tags
    }

    private func addCustomTag() {
        let trimmed = customTag.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        selectedTags.insert(trimmed.lowercased())
        customTag = ""
    }

    private var chosenDeadline: Date? {
        deadlineOn ? Calendar.current.startOfDay(for: deadline) : nil
    }

    private var chosenReminder: Date? {
        reminderOn ? reminderAt : nil
    }

    private func deleteItem() {
        guard let item, let category else { return }
        if case .success(let updated) = FocusListLogic.removeItem(id: item.id, in: category) {
            session.upsertCategory(updated)
            dismiss()
        }
    }

    private func save() {
        guard let category else { return }
        if let item {
            let result = FocusListLogic.updateItem(
                id: item.id,
                title: title,
                notes: notes,
                tags: Array(selectedTags),
                deadline: chosenDeadline,
                reminderAt: chosenReminder,
                streaksEnabled: streaksOn,
                in: category
            )
            switch result {
            case .success(let updated):
                session.upsertCategory(updated)
                dismiss()
            case .failure(let error):
                errorMessage = error.message
            }
            return
        }
        let preferActive = !category.isFull(slotCount: session.slotCount)
        let result = FocusListLogic.addItem(
            title: title,
            tags: Array(selectedTags),
            notes: notes,
            deadline: chosenDeadline,
            reminderAt: chosenReminder,
            streaksEnabled: streaksOn,
            to: category,
            placement: preferActive ? .active : .backlog,
            slotCount: session.slotCount
        )
        switch result {
        case .success(let updated):
            session.upsertCategory(updated)
            dismiss()
        case .failure(let error):
            errorMessage = error.message
        }
    }
}

struct ChipWrap: View {
    let tags: [String]
    @Binding var selected: Set<String>

    var body: some View {
        FlexibleTagLayout {
            ForEach(tags, id: \.self) { tag in
                let on = selected.contains(tag)
                Button {
                    if on { selected.remove(tag) } else { selected.insert(tag) }
                } label: {
                    Text(PresetTag(rawValue: tag)?.displayName ?? tag)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, Spacing.m)
                        .padding(.vertical, Spacing.s)
                        .foregroundStyle(on ? Color.pbOnBrand : Color.pbTextPrimary)
                        .background(on ? Color.pbBrand : Color.pbSurfaceMuted, in: Capsule())
                }
                .buttonStyle(.pressable)
            }
        }
    }
}

/// Simple wrapping layout for tag chips.
struct FlexibleTagLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        let height = rows.reduce(CGFloat.zero) { $0 + $1.height + Spacing.s } - Spacing.s
        return CGSize(width: proposal.width ?? 0, height: max(height, 0))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        var y = bounds.minY
        var index = 0
        for row in rows {
            var x = bounds.minX
            for _ in 0..<row.count {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + Spacing.s
                index += 1
            }
            y += row.height + Spacing.s
        }
    }

    private func computeRows(proposal: ProposedViewSize, subviews: Subviews) -> [(count: Int, height: CGFloat)] {
        let maxWidth = proposal.width ?? .infinity
        var rows: [(count: Int, height: CGFloat)] = []
        var count = 0
        var width: CGFloat = 0
        var height: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if count > 0 && width + Spacing.s + size.width > maxWidth {
                rows.append((count, height))
                count = 0
                width = 0
                height = 0
            }
            width += (count == 0 ? 0 : Spacing.s) + size.width
            height = max(height, size.height)
            count += 1
        }
        if count > 0 { rows.append((count, height)) }
        return rows
    }
}
