import SwiftUI
import UIKit

/// Stored category accents: a palette name or a custom `#RRGGBB`. Anything else resolves to blue.
enum CategoryAccentSwatch {
    static let names: [String] = CategoryAccent.allCases.map(\.rawValue)

    static func color(named name: String) -> Color {
        let hexes = CategoryColor.hexes(storedName: name)
        return ThemeColor(light: hexes.light, dark: hexes.dark).color
    }

    static func storedName(for color: Color) -> String {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        func byte(_ value: CGFloat) -> UInt32 { UInt32((min(max(value, 0), 1) * 255).rounded()) }
        return CategoryColor.storedName(hex: byte(red) << 16 | byte(green) << 8 | byte(blue))
    }
}

/// `GroupBox` as a Surface card with a quiet uppercase label.
struct CardGroupBoxStyle: GroupBoxStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            configuration.label
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.pbTextSecondary)
                .textCase(.uppercase)
                .accessibilityAddTraits(.isHeader)
            configuration.content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.l)
        .background(Color.pbSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
}

struct CategoryPreset: Identifiable, Hashable {
    var name: String
    var emoji: String
    var accentColorName: String
    var id: String { name }

    static let suggestions: [CategoryPreset] = [
        CategoryPreset(name: "Games", emoji: "🎮", accentColorName: "purple"),
        CategoryPreset(name: "Books", emoji: "📖", accentColorName: "teal"),
        CategoryPreset(name: "Learning", emoji: "✏️", accentColorName: "blue"),
        CategoryPreset(name: "Exercise", emoji: "🏃", accentColorName: "orange"),
    ]
}

/// Preview + name, Color, and Icon cards. Spec: ScreensAndFlows §2.3.1.
struct CategoryEditor: View {
    @Binding var name: String
    @Binding var emoji: String
    @Binding var accentColorName: String

    var body: some View {
        VStack(spacing: Spacing.l) {
            GroupBox {
                VStack(spacing: Spacing.l) {
                    CategoryPreview(emoji: emoji, accentColorName: accentColorName)
                        .frame(maxWidth: .infinity)
                        .padding(.top, Spacing.s)
                    TextField("Category name", text: $name)
                        .font(.title3.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .submitLabel(.done)
                        .padding(.vertical, Spacing.m)
                        .padding(.horizontal, Spacing.l)
                        .background(
                            Color.pbSurfaceMuted,
                            in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                        )
                    suggestions
                }
            }
            GroupBox("Color") {
                CategoryColorPicker(selection: $accentColorName)
            }
            GroupBox("Icon") {
                CategoryEmojiPicker(emoji: $emoji)
            }
        }
        .groupBoxStyle(CardGroupBoxStyle())
    }

    private var suggestions: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text("Suggestions")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.pbTextSecondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.s) {
                    ForEach(CategoryPreset.suggestions) { preset in
                        presetChip(preset)
                    }
                }
            }
            .clipShape(Capsule())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func presetChip(_ preset: CategoryPreset) -> some View {
        let selected = name.trimmingCharacters(in: .whitespacesAndNewlines)
            .caseInsensitiveCompare(preset.name) == .orderedSame
        return Button {
            name = preset.name
            emoji = preset.emoji
            accentColorName = preset.accentColorName
        } label: {
            HStack(spacing: Spacing.xs) {
                Text(preset.emoji)
                Text(preset.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.pbTextPrimary)
            }
            .padding(.horizontal, Spacing.m)
            .frame(minHeight: 44)
            .background(selected ? Color.pbBrandSoft : Color.pbSurfaceMuted, in: Capsule())
            .overlay {
                Capsule().strokeBorder(selected ? Color.pbBrand : Color.clear, lineWidth: 1.5)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(preset.name)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Large accent circle with the emoji, or the default symbol when there is none.
struct CategoryPreview: View {
    var emoji: String
    var accentColorName: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let accent = CategoryAccentSwatch.color(named: accentColorName)
        let trimmed = emoji.trimmingCharacters(in: .whitespacesAndNewlines)
        ZStack {
            Circle().fill(accent.gradient)
            if trimmed.isEmpty {
                Image(systemName: "target")
                    .font(.system(size: 40, weight: .semibold))
                    .foregroundStyle(.white)
            } else {
                Text(trimmed)
                    .font(.system(size: 48))
            }
        }
        .frame(width: 96, height: 96)
        .shadow(color: accent.opacity(0.35), radius: 12, y: 6)
        .animation(reduceMotion ? nil : .snappy, value: accentColorName)
        .animation(reduceMotion ? nil : .snappy, value: trimmed)
        .accessibilityHidden(true)
    }
}

/// Emoji when the category has one. Otherwise the stored SF Symbol.
/// Emoji glyphs keep their own colors, so the accent is also a dot or a badge stroke.
struct CategoryMark: View {
    var emoji: String?
    var symbolName: String
    var accentColorName: String
    var font: Font = .body
    var badge = false

    private var trimmedEmoji: String {
        emoji?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    var body: some View {
        let accent = CategoryAccentSwatch.color(named: accentColorName)
        HStack(spacing: badge ? 0 : Spacing.xs) {
            if !badge {
                Circle()
                    .fill(accent)
                    .frame(width: 8, height: 8)
            }
            glyph
                .font(font)
                .foregroundStyle(accent)
        }
        .frame(width: badge ? 44 : nil, height: badge ? 44 : nil)
        .background {
            if badge {
                RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                    .fill(accent.opacity(0.16))
            }
        }
        .overlay {
            if badge {
                RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                    .strokeBorder(accent, lineWidth: 2)
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var glyph: some View {
        if trimmedEmoji.isEmpty {
            Image(systemName: symbolName)
        } else {
            Text(trimmedEmoji)
        }
    }
}

/// Named swatches plus the system color picker, which stores `#RRGGBB`.
struct CategoryColorPicker: View {
    @Binding var selection: String

    var body: some View {
        EqualWrapGrid(minSide: 44, spacing: Spacing.s, columns: 6) {
            ForEach(CategoryAccentSwatch.names, id: \.self) { name in
                swatch(name)
            }
            customWell
        }
    }

    private var isCustom: Bool { CategoryColor.customHex(selection) != nil }

    private func swatch(_ name: String) -> some View {
        let selected = selection == name
        return Button {
            selection = name
        } label: {
            ZStack {
                Circle()
                    .fill(CategoryAccentSwatch.color(named: name).gradient)
                    .frame(width: 30, height: 30)
                SelectionRing(visible: selected)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name.capitalized)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var customWell: some View {
        ZStack {
            ColorPicker("Custom color", selection: customColor, supportsOpacity: false)
                .labelsHidden()
            SelectionRing(visible: isCustom)
                .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(isCustom ? .isSelected : [])
    }

    private var customColor: Binding<Color> {
        Binding {
            CategoryAccentSwatch.color(named: selection)
        } set: { newValue in
            selection = CategoryAccentSwatch.storedName(for: newValue)
        }
    }
}

private struct SelectionRing: View {
    var visible: Bool

    var body: some View {
        Circle()
            .strokeBorder(Color.pbTextSecondary.opacity(visible ? 0.55 : 0), lineWidth: 3)
            .frame(width: 42, height: 42)
            .animation(.snappy(duration: 0.2), value: visible)
            .accessibilityHidden(true)
    }
}

struct CategoryEmojiPicker: View {
    @Binding var emoji: String
    @State private var groupIndex: Int

    struct EmojiGroup: Identifiable {
        var title: String
        var symbols: [String]
        var id: String { title }
    }

    static let groups: [EmojiGroup] = [
        EmojiGroup(title: "Play", symbols: ["🎮", "🎲", "♟️", "🧩", "🕹️", "🃏", "🏀", "⚽", "🎾", "🎯", "🎳", "🛹"]),
        EmojiGroup(title: "Create", symbols: ["📖", "✏️", "📝", "🎨", "📷", "🎬", "🎵", "🎧", "🎸", "🎹", "🎤", "🧶"]),
        EmojiGroup(title: "Health", symbols: ["🏃", "🚶", "🚴", "🏊", "🏋️", "💪", "🧘", "⛰️", "🥗", "💤", "🧠", "🩺"]),
        EmojiGroup(title: "Life", symbols: ["🏠", "🍳", "☕", "🛒", "🧹", "🌱", "🐶", "🚗", "✈️", "💼", "💰", "🌙"]),
        EmojiGroup(title: "More", symbols: ["⭐", "❤️", "🔥", "💡", "✅", "📌", "🎉", "🌈", "⚡", "🍀", "🎁", "🔔"]),
    ]

    private static let maxCharacters = 4

    init(emoji: Binding<String>) {
        _emoji = emoji
        let current = emoji.wrappedValue
        _groupIndex = State(initialValue: Self.groups.firstIndex { $0.symbols.contains(current) } ?? 0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            Picker("Emoji group", selection: $groupIndex) {
                ForEach(Self.groups.indices, id: \.self) { index in
                    Text(Self.groups[index].title).tag(index)
                }
            }
            .pickerStyle(.segmented)

            EqualWrapGrid(minSide: 44, spacing: Spacing.s, columns: 6) {
                ForEach(Self.groups[groupIndex].symbols, id: \.self) { symbol in
                    emojiButton(symbol)
                }
            }

            HStack(spacing: Spacing.s) {
                Image(systemName: "face.smiling")
                    .foregroundStyle(Color.pbTextSecondary)
                    .accessibilityHidden(true)
                TextField("Type any emoji", text: cappedEmoji)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .lineLimit(1)
                if !trimmedEmoji.isEmpty {
                    Button {
                        emoji = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Color.pbTextSecondary)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear emoji")
                }
            }
            .padding(.leading, Spacing.m)
            .frame(minHeight: 44)
            .background(
                Color.pbSurfaceMuted,
                in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
            )
        }
    }

    private var trimmedEmoji: String {
        emoji.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var cappedEmoji: Binding<String> {
        Binding {
            emoji
        } set: { newValue in
            emoji = String(newValue.prefix(Self.maxCharacters))
        }
    }

    private func emojiButton(_ symbol: String) -> some View {
        let selected = emoji == symbol
        return Button {
            emoji = symbol
        } label: {
            Text(symbol)
                .font(.title2)
                .frame(width: 44, height: 44)
                .background(Circle().fill(selected ? Color.pbBrandSoft : Color.pbSurfaceMuted))
                .overlay {
                    Circle().strokeBorder(selected ? Color.pbBrand : Color.clear, lineWidth: 2)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(symbol)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Equal cells that wrap onto new rows and report their full height.
private struct EqualWrapGrid: Layout {
    var minSide: CGFloat
    var spacing: CGFloat
    var columns: Int? = nil

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? minSide
        let metrics = metrics(width: width, count: subviews.count)
        return CGSize(width: width, height: metrics.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let metrics = metrics(width: bounds.width, count: subviews.count)
        let child = ProposedViewSize(width: metrics.side, height: metrics.side)
        for (index, subview) in subviews.enumerated() {
            let column = index % metrics.columns
            let row = index / metrics.columns
            let origin = CGPoint(
                x: bounds.minX + CGFloat(column) * (metrics.side + spacing),
                y: bounds.minY + CGFloat(row) * (metrics.side + spacing)
            )
            subview.place(at: origin, anchor: .topLeading, proposal: child)
        }
    }

    private func metrics(width: CGFloat, count: Int) -> (columns: Int, side: CGFloat, height: CGFloat) {
        let fitted = max(Int((width + spacing) / (minSide + spacing)), 1)
        let columns = min(max(self.columns ?? fitted, 1), max(count, 1))
        let side = (width - spacing * CGFloat(max(columns - 1, 0))) / CGFloat(columns)
        let rows = count == 0 ? 0 : Int(ceil(Double(count) / Double(columns)))
        let height = rows == 0 ? 0 : CGFloat(rows) * side + CGFloat(max(rows - 1, 0)) * spacing
        return (columns, side, height)
    }
}

#Preview("Light") { CategoryEditorPreview() }
#Preview("Dark") { CategoryEditorPreview().preferredColorScheme(.dark) }
#Preview("AX3") { CategoryEditorPreview().dynamicTypeSize(.accessibility3) }

private struct CategoryEditorPreview: View {
    @State private var name = ""
    @State private var colorName = "teal"
    @State private var emoji = "📖"

    var body: some View {
        ScrollView {
            CategoryEditor(name: $name, emoji: $emoji, accentColorName: $colorName)
                .padding(Spacing.l)
        }
        .background(Color.pbBackground)
    }
}
