# Widgets — Priority Buddy 1.0

Widgets ship in **1.0.0** (not post-launch). Shared data via App Group `group.com.jacobrozell.PriorityBuddy`.

## 1. Families

| Widget | Families | Job |
|--------|----------|-----|
| **Focus Glance** | systemSmall, systemMedium | Show active focus titles for a chosen category, or “Today’s top” |
| **Check-in** | systemSmall | Pending check-ins today vs done |

## 2. Focus Glance

### Small (title-first)
- Quiet category caption
- Up to **3** title lines at subheadline weight (titles dominate)
- Tiny `filled/total` footer only — no “Checked in” chrome on small

### Medium
- Category name + SlotDots
- Up to 5 active titles
- Productive items show a small leaf SF Symbol
- Footer: Checked in / Check in today
- Tap → `prioritybuddy://category/{id}`

### Configuration
Intent/config: pick Category, or “Today’s top” (first category with pending check-in, else first by sort).

## 3. Check-in widget

- Ring or fraction: `checkedInCategories / totalCategories`
- Caption: “2 left today” / “You’re set”
- Tap → `prioritybuddy://today`

## 4. Timeline

- Reload on app save (check-in, edit items, settings slot change)
- Policy: `.atEnd` next midnight local for day rollover
- Placeholder / snapshot for gallery

## 5. Privacy

No location. Titles are user content — treat as sensitive on Lock Screen: use `privacySensitive()` where appropriate on Lock Screen / notification contexts if iOS requires.

## 6. Out of 1.0

Interactive widget buttons that mutate data (read-only glance + deep link is enough). Live Activities. Watch complications.
