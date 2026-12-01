# Focus list behavior

Authoritative rules for active slots, backlog, and tags. UI: [`../ScreensAndFlows.md`](../ScreensAndFlows.md).

## Slot count

- Global preference `FocusSlotCount`: 3 (default) or 5.
- Active items per category ≤ slot count.
- Adding to active when full fails with `categoryFull`; UI offers backlog or swap.

## Shrink 5 → 3

Keep the first N active items by `sortIndex`; demote the rest to backlog. Confirm in Settings before applying.

## Tags

- Presets: productive, fun, quick, long, learning, health.
- Custom tags allowed; normalization lowercases presets and dedupes case-insensitively.
- Productive filter on Today shows items tagged productive only.

## Reorder and delete

- Drag or Move up / Move down rewrites `sortIndex` on the active shortlist. Shrink 5 → 3 keeps the first N by that order.
- Delete removes the item from the category. It is available on the shortlist, the backlog, completed items, and the edit sheet. Confirm before it goes.

## Swap / promote

Same semantics as Name10Things backlog swap: active ↔ backlog exchange, or promote into free slot.

## Stuck-item nudge

Honesty signal (Priority-inspired) without guilt copy.

| Rule | Detail |
|------|--------|
| Threshold **N** | `FocusListLogic.stuckDidSomethingThreshold` = **5** (named constant; do not magic-number) |
| Signal | Active item never appears in `touchedItemIDs` across the last **N** `didSomething` check-ins for that category, counting only check-ins on/after the item’s created day |
| Insufficient history | Fewer than N qualifying `didSomething` check-ins → not stuck |
| Ignored outcomes | `skipped` and `notToday` do not count toward the window |
| Domain | `FocusListLogic.stuckActiveItems(in:checkIns:)` — pure; unit-tested |
| UX | Soft banner on Category detail and Today: “Still focused on X?” · **Swap** (backlog pick, or Move to backlog if empty) · **Keep** (dismiss for session). Brand/muted tokens only — never red, never “failed” |
| Out of scope | Scores, grades, postpone half-points, evening contracts |
