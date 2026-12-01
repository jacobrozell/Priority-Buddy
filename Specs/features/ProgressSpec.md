# Progress behavior

Authoritative rules for streaks, the check-in calendar, and completion counts. UI: [`../ScreensAndFlows.md`](../ScreensAndFlows.md).

## Streak (per category)

- **Never miss twice:** one miss pauses; two consecutive misses end the run.
- Present days: `didSomething` or `skipped`.
- Misses: `notToday` or no check-in for that local day.
- Today with no check-in yet is **not** a miss — the streak still reflects the run through yesterday.
- Display: integer + “day” / “days”; caption explains the pause rule. No guilt / “failed” copy.

## Streak (per item)

- Off unless the person turns it on for that item (the toggle is on the add/edit sheet).
- Same never-miss-twice rule. A day counts only when that item is in `touchedItemIDs`.
- The card shows “N-day streak” only while it is on and N is at least 1.
- The item sheet shows a month calendar: solid = touched, ring = category checked in without this item, hollow = no check-in.

## Calendar heatmap

- Month grid; chevrons change month (cannot page past the current month).
- Week starts on `Calendar.current.firstWeekday`.
- Marks: solid brand = present; brand ring = only `notToday`; muted hollow = empty. Future days show the date only.
- Filter chips: **All** (any category) or one category. Filter changes marks only; streaks stay per-category rows above.

## Summary & completions

- Summary: categories checked in today + distinct present days this week (locale week).
- Completions: lifetime count of completed focus items, plus how many of those finished this calendar year.
