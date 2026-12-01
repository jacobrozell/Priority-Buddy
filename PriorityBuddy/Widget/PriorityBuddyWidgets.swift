import WidgetKit
import SwiftUI
import UIKit
import AppIntents

// MARK: - Deep links

enum WidgetDeepLink {
    static func today() -> URL {
        URL(string: "prioritybuddy://today")!
    }

    static func category(_ id: UUID) -> URL {
        URL(string: "prioritybuddy://category/\(id.uuidString)")!
    }
}

// MARK: - Focus Glance

struct FocusTitleLine: Hashable {
    let title: String
    let isProductive: Bool
}

struct FocusGlanceEntry: TimelineEntry {
    let date: Date
    let categoryID: UUID?
    let categoryName: String
    let symbolName: String
    let emoji: String?
    let accentColorName: String
    let titles: [FocusTitleLine]
    let filled: Int
    let total: Int
    let checkedIn: Bool

    var deepLinkURL: URL {
        if let categoryID {
            return WidgetDeepLink.category(categoryID)
        }
        return WidgetDeepLink.today()
    }
}

struct FocusGlanceProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> FocusGlanceEntry {
        FocusGlanceEntry(
            date: Date(),
            categoryID: nil,
            categoryName: "Games",
            symbolName: "gamecontroller",
            emoji: "🎮",
            accentColorName: "blue",
            titles: [
                FocusTitleLine(title: "Hades II", isProductive: false),
                FocusTitleLine(title: "Balatro", isProductive: false),
                FocusTitleLine(title: "Celeste", isProductive: true),
            ],
            filled: 3,
            total: 3,
            checkedIn: false
        )
    }

    func snapshot(
        for configuration: FocusGlanceConfigurationIntent,
        in context: Context
    ) async -> FocusGlanceEntry {
        makeEntry(configuration: configuration)
    }

    func timeline(
        for configuration: FocusGlanceConfigurationIntent,
        in context: Context
    ) async -> Timeline<FocusGlanceEntry> {
        let entry = makeEntry(configuration: configuration)
        let midnight = Calendar.current.nextDate(
            after: Date(),
            matching: DateComponents(hour: 0, minute: 0),
            matchingPolicy: .nextTime
        ) ?? Date().addingTimeInterval(3600)
        return Timeline(entries: [entry], policy: .after(midnight))
    }

    private func makeEntry(configuration: FocusGlanceConfigurationIntent) -> FocusGlanceEntry {
        let selected = configuration.category.flatMap { entity -> UUID? in
            entity.isTodaysTop ? nil : entity.categoryUUID
        }
        let glance = WidgetContent.glance(
            snapshot: UserDefaultsSnapshotStore().load(),
            selectedCategoryID: selected
        )
        return FocusGlanceEntry(
            date: Date(),
            categoryID: glance.categoryID,
            categoryName: glance.categoryName,
            symbolName: glance.symbolName,
            emoji: glance.emoji,
            accentColorName: glance.accentColorName,
            titles: glance.titles.map { FocusTitleLine(title: $0.title, isProductive: $0.isProductive) },
            filled: glance.filled,
            total: glance.total,
            checkedIn: glance.checkedIn
        )
    }
}

struct WidgetSlotDots: View {
    let filled: Int
    let total: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<max(total, 0), id: \.self) { index in
                Circle()
                    .fill(index < filled ? Color.accentColor : Color.secondary.opacity(0.35))
                    .frame(width: 7, height: 7)
            }
        }
        .accessibilityLabel("\(filled) of \(total) focus slots filled")
    }
}

struct FocusGlanceWidgetView: View {
    var entry: FocusGlanceEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // Titles first on small; category is a quiet caption.
            if family == .systemSmall {
                HStack(spacing: 4) {
                    categoryMark
                    Text(entry.categoryName)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            } else {
                HStack(spacing: 6) {
                    categoryMark
                    Text(entry.categoryName)
                        .fontWeight(.semibold)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    WidgetSlotDots(filled: entry.filled, total: entry.total)
                }
            }

            if entry.titles.isEmpty {
                Text("No shortlist yet")
                    .font(family == .systemSmall ? .subheadline.weight(.semibold) : .caption)
                    .foregroundStyle(.secondary)
            } else {
                let limit = family == .systemSmall ? 3 : 5
                ForEach(Array(entry.titles.prefix(limit).enumerated()), id: \.offset) { _, line in
                    HStack(spacing: 4) {
                        Text(line.title)
                            .font(family == .systemSmall ? .subheadline.weight(.semibold) : .caption)
                            .lineLimit(1)
                            .privacySensitive()
                        if family == .systemMedium, line.isProductive {
                            Image(systemName: "leaf.fill")
                                .font(.caption2)
                                .foregroundStyle(.green)
                                .accessibilityLabel("Productive")
                        }
                    }
                }
            }

            Spacer(minLength: 0)

            if family == .systemMedium {
                Text(entry.checkedIn ? "Checked in" : "Check in today")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                Text("\(entry.filled)/\(entry.total)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("\(entry.filled) of \(entry.total) on shortlist")
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
        .widgetURL(entry.deepLinkURL)
    }

    private var categoryMark: some View {
        let trimmed = entry.emoji?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let accent = WidgetAccent.color(named: entry.accentColorName)
        return HStack(spacing: 4) {
            Circle()
                .fill(accent)
                .frame(width: 8, height: 8)
            Group {
                if trimmed.isEmpty {
                    Image(systemName: entry.symbolName)
                } else {
                    Text(trimmed)
                }
            }
            .foregroundStyle(accent)
        }
        .accessibilityHidden(true)
    }
}

/// Reads the same hex values as the in-app swatches. The widget target does not compile the design system.
private enum WidgetAccent {
    static func color(named name: String) -> Color {
        let hexes = CategoryColor.hexes(storedName: name)
        return Color(UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? hexes.dark : hexes.light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}

struct FocusGlanceWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "FocusGlanceWidget",
            intent: FocusGlanceConfigurationIntent.self,
            provider: FocusGlanceProvider()
        ) { entry in
            FocusGlanceWidgetView(entry: entry)
        }
        .configurationDisplayName("Focus Glance")
        .description("See your active focus items at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Check-in

struct CheckInEntry: TimelineEntry {
    let date: Date
    let done: Int
    let total: Int
    let caption: String
}

struct CheckInProvider: TimelineProvider {
    func placeholder(in context: Context) -> CheckInEntry {
        CheckInEntry(date: Date(), done: 1, total: 3, caption: "2 left today")
    }

    func getSnapshot(in context: Context, completion: @escaping (CheckInEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CheckInEntry>) -> Void) {
        let entry = makeEntry()
        let midnight = Calendar.current.nextDate(
            after: Date(),
            matching: DateComponents(hour: 0, minute: 0),
            matchingPolicy: .nextTime
        ) ?? Date().addingTimeInterval(3600)
        completion(Timeline(entries: [entry], policy: .after(midnight)))
    }

    private func makeEntry() -> CheckInEntry {
        let status = WidgetContent.checkIn(snapshot: UserDefaultsSnapshotStore().load())
        return CheckInEntry(date: Date(), done: status.done, total: status.total, caption: status.caption)
    }
}

struct CheckInWidgetView: View {
    var entry: CheckInEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Check-in")
                .font(.headline)
            Text(entry.total == 0 ? "—" : "\(entry.done)/\(entry.total)")
                .font(.system(.largeTitle, design: .rounded).weight(.bold).monospacedDigit())
            Text(entry.caption)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        .containerBackground(.fill.tertiary, for: .widget)
        .widgetURL(WidgetDeepLink.today())
    }
}

struct CheckInWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "CheckInWidget", provider: CheckInProvider()) { entry in
            CheckInWidgetView(entry: entry)
        }
        .configurationDisplayName("Check-in")
        .description("How many categories you’ve checked in today.")
        .supportedFamilies([.systemSmall])
    }
}

@main
struct PriorityBuddyWidgetBundle: WidgetBundle {
    var body: some Widget {
        FocusGlanceWidget()
        CheckInWidget()
    }
}
