import SwiftUI

struct MonthCalendar: View {
    var month: Date
    var markFor: (Date) -> CheckInDayMark
    var onSelect: ((Date) -> Void)? = nil

    @Environment(\.calendar) private var calendar

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            LazyVGrid(columns: columns, spacing: Spacing.xs) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.caption)
                        .foregroundStyle(Color.pbTextSecondary)
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
                ForEach(Array(cells.enumerated()), id: \.offset) { _, day in
                    if let day {
                        dayCell(day)
                    } else {
                        Color.clear
                            .frame(minHeight: 44)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: Spacing.xs), count: 7)
    }

    private var weekdaySymbols: [String] {
        let symbols = calendar.veryShortWeekdaySymbols
        let start = calendar.firstWeekday - 1
        return Array(symbols[start...] + symbols[..<start])
    }

    private var cells: [Date?] {
        guard let start = calendar.date(from: calendar.dateComponents([.year, .month], from: month)),
              let range = calendar.range(of: .day, in: .month, for: start) else { return [] }
        let weekday = calendar.component(.weekday, from: start)
        let leading = (weekday - calendar.firstWeekday + 7) % 7
        var result = Array<Date?>(repeating: nil, count: leading)
        for offset in range {
            result.append(calendar.date(byAdding: .day, value: offset - 1, to: start))
        }
        return result
    }

    @ViewBuilder
    private func dayCell(_ day: Date) -> some View {
        let mark = markFor(day)
        let number = calendar.component(.day, from: day)
        let isFuture = day > calendar.startOfDay(for: Date())
        let dateLabel = day.formatted(date: .abbreviated, time: .omitted)
        let spoken = isFuture ? dateLabel : "\(dateLabel), \(mark.accessibilityName)"

        let content = VStack(spacing: Spacing.xs) {
            Text("\(number)")
                .font(.caption)
                .foregroundStyle(isFuture ? Color.pbTextSecondary : Color.pbTextPrimary)
            if isFuture {
                Color.clear.frame(width: 12, height: 12)
            } else {
                CheckInDayMarkView(mark: mark, size: 12)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 44)

        if let onSelect, !isFuture {
            Button {
                onSelect(day)
            } label: {
                content
            }
            .buttonStyle(.plain)
            .accessibilityLabel(spoken)
        } else {
            content
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken)
        }
    }
}

struct CheckInDayMarkView: View {
    var mark: CheckInDayMark
    var size: CGFloat = 12

    var body: some View {
        Group {
            switch mark {
            case .present:
                Circle().fill(Color.pbBrand)
            case .softMiss:
                Circle().stroke(Color.pbBrand, lineWidth: 2)
            case .empty:
                Circle().stroke(Color.pbSurfaceMuted, lineWidth: 2)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

extension CheckInDayMark {
    var accessibilityName: String {
        switch self {
        case .present: "checked in"
        case .softMiss: "not today"
        case .empty: "no check-in"
        }
    }
}

#Preview("Light") { MonthCalendarPreview() }
#Preview("Dark") { MonthCalendarPreview().preferredColorScheme(.dark) }
#Preview("AX3") { MonthCalendarPreview().dynamicTypeSize(.accessibility3) }

private struct MonthCalendarPreview: View {
    var body: some View {
        ReadableColumn {
            Card {
                MonthCalendar(month: Date(timeIntervalSince1970: 1_760_000_000), markFor: { date in
                    let day = Calendar.current.component(.day, from: date)
                    switch day % 5 {
                    case 0: return .present
                    case 1: return .softMiss
                    default: return .empty
                    }
                })
            }
        }
        .padding()
        .background(Color.pbBackground)
    }
}
