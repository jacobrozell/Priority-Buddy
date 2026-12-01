# Priority Buddy — Design System Spec

Buddy-family native SwiftUI. Closest cousins: **Urge Buddy** (structure, calm check-in) and **Puzzle Buddy** (collection glance + widgets). Not a clone of either palette.

## 1. Visual direction

Calm focus — cool slate-blue brand (not purple, not Urge teal). Surfaces follow system light/dark. One accent family. Productive tag uses a green neighbor of brand (same pattern as Urge’s Habit vs Brand).

## 2. Palette

Neutrals in asset catalog (Any + Dark). Accents in `DesignSystem/Theme.swift`.

| Token | Light | Dark | Use |
|-------|-------|------|-----|
| Background | `#F4F6F8` | `#0B0E12` | Screen |
| Surface | `#FFFFFF` | `#151A21` | Cards |
| SurfaceMuted | `#E8EEF4` | `#1E2530` | Chips, inactive |
| TextPrimary | `#0F172A` | `#F1F5F9` | Body |
| TextSecondary | `#475569` | `#94A3B8` | Captions |
| Brand | `#1D4ED8` | `#60A5FA` | Primary CTA, active dots |
| BrandSoft | `#DBEAFE` | `#1E3A5F` | Soft fills |
| OnBrand | `#FFFFFF` | `#0B1220` | Text on Brand |
| Productive | `#047857` | `#34D399` | Productive tag |
| ProductiveSoft | `#D1FAE5` | `#064E3B` | Tag soft fill |
| Warning | `#B45309` | `#FBBF24` | Confirm shrink slots (never “fail”) |

`AccentColor` asset = Brand light. Expose as `Color.pb…` in `Palette.swift`. No raw hex in views.

## 3. Spacing and radius

`Spacing.xs 4 · s 8 · m 12 · l 16 · xl 24 · xxl 32`  
`Radius.card 20 · control 14 · chip = Capsule`  
Screen padding `Spacing.l`. Card gap `Spacing.m`.

## 4. Type

System Dynamic Type only. Big numbers: `.system(.largeTitle, design: .rounded).weight(.bold).monospacedDigit()`. Section headers: `.footnote.weight(.semibold)`, uppercase, TextSecondary. No custom fonts.

## 5. Components (each needs `#Preview` light/dark/AX)

| Component | Notes |
|-----------|-------|
| `PrimaryButton` / `SecondaryButton` | Min height 52; pressable style |
| `ChoiceButton` | Check-in answers |
| `Card` | Surface, Radius.card, padding L |
| `Chip` / `ChipGrid` | Tags; selected = Brand or Productive fill |
| `SlotDots` | N dots (3 or 5) filled by active count |
| `CategoryCard` | Icon badge, name, slot caption, check-in state |
| `CardGroupBoxStyle` | `GroupBox` as a Surface card, Radius.card, padding L, footnote uppercase label |
| `CategoryEditor` | Preview + name, Color, and Icon cards — see ScreensAndFlows §2.3.1 |
| `CategoryColorPicker` | 10 Nord swatches + system `ColorPicker` well, 6 columns, ring on selection |
| `CategoryEmojiPicker` | Segmented groups, 6-column emoji grid, type-any-emoji field |
| `FocusItemRow` | Title, then only the lines the user earned: note, due, remind, check-in date, streak, tags. 44pt |
| `EmptyState` | Icon, title, message, optional CTA |
| `SectionHeader` | Optional trailing + |
| `ReadableColumn` | Max width 640 in portrait. Landscape uses the window, capped at 1040 |
| `MonthCalendar` | Check-in heatmap; `firstWeekday` from `Calendar`; cells ≥44pt; present / softMiss / empty marks |

## 6. Motion and haptics

- Check-in saved: `.sensoryFeedback(.success)` + checkmark bounce (Reduce Motion → fade only)
- Slot reorder: spring; disabled under Reduce Motion
- No confetti

## 7. Landscape

Compact height (iPhone landscape) uses an inline navigation title. Today, Focus, and Progress sit in two columns when the window is at least 700pt and Dynamic Type is below an accessibility size. Portrait and iPad stay one column. Scroll views keep 112pt under a bottom tab bar so the last card can clear it. Onboarding scrolls, with the continue button pinned.

## 8. Accessibility gates

- 44×44 min targets  
- VoiceOver: “Games, 3 of 3 focus, not checked in today”  
- Contrast: WCAG 2.1 AA on brand/productive pairs (unit test)  
- Dynamic Type to AX3 without truncation of primary titles (truncate notes only)
