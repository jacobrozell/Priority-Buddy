# Priority Buddy — Product Spec

> Spec governance: behavior changes update the matching spec in the same commit.  
> **Version:** 1.0.0 · **Status:** Specced · **Supersedes:** Name10Things (`apps/name10things`)  
> **Vision lock:** [`VisionAndPositioning.md`](VisionAndPositioning.md) · **Agents:** [`../AGENTS.md`](../AGENTS.md)

## 1. One-sentence product

> **Priority Buddy helps ADHD brains pick what to do next: a short list of 3 or 5 focus items per category, a daily check-in, and tags so productive goals stay visible when the urge hits.**

Positioning: *"Focus on a few things."* Inspired by Paul Baribeau’s *Name 10 Things* — the spirit is naming what you care about — but the product is a **tight active set** (3 recommended, 5 optional), not a long bucket list.

**Not competing as:** general to-do, Eisenhower matrix, Pomodoro/Focus Buddy timer, or AI ADHD coach. See Vision §3.

## 2. Who it’s for

People who open a games library, a book shelf, or a streaming app and freeze — or spiral into novelty — because nothing is marked as *the* thing they meant to do. Categories (Games, Books, Learning, Exercise, …) each hold a small active focus set. When the urge hits, glance at the list: “Oh yeah — I really wanted to…”

## 3. Psychology (keep features tied to these)

| Principle | Product consequence |
|-----------|---------------------|
| **Working memory is scarce** | Cap active slots at 3 or 5. Everything else waits in a backlog. |
| **Decision fatigue** | Home/Today answers “what now?” without opening five other apps. |
| **Implementation intentions** | Categories are contexts (“when I want to play a game…”) with a ready answer. |
| **Tiny habits / daily prompt** | One optional daily check-in per category — confirm you touched a focus item or mark a skip without shame. |
| **Self-compassion** | Missed check-ins pause streaks; no red “failed,” no guilt copy. |
| **Values over volume** | Tags (including **Productive**) surface learning/exercise next to leisure without moralizing. |

## 4. Core loop

```
PROMPT   Urge to pick something in a category  OR  optional daily reminder
   ↓
GLANCE   Today / Focus shows the 3 or 5 active items (+ productive filter)
   ↓
ACT      Start / check in on an item  OR  swap from backlog when focus shifts
   ↓
REWARD   Soft confirmation, streak/progress update, widget stays honest
```

## 5. Locked decisions (1.0.0)

| # | Decision | Value |
|---|----------|-------|
| D1 | App name | **Priority Buddy** · bundle `com.jacobrozell.PriorityBuddy` |
| D2 | Active slot count | Setting: **3 (recommended)** or **5**. Applies to all categories. Changing 5→3 demotes overflow actives into backlog (newest first kept active). |
| D3 | Backlog | Unlimited candidates; promote/swap into an active slot. |
| D4 | Tags | Free-form + presets. Preset includes **Productive**. Multiple tags per item. |
| D5 | Daily check-in | Per category, once per local calendar day: Did something / Skipped / Not today. Optional one-line note. |
| D6 | Progress | Check-in calendar, per-category streak (never miss twice), counts of completed items. |
| D7 | Persistence | JSON in App Group UserDefaults (shared with widgets). Fresh schema — no Name10Things import required for 1.0. |
| D8 | Monetization | Free, no IAP. |
| D9 | Telemetry | None for 1.0. |
| D10 | Platforms | **iPhone and iPad, portrait and landscape, iPhone Duo-ready**, light/dark. Widgets in 1.0. Plan: [`../ongoing/1.0.0-adaptive-plan.md`](../ongoing/1.0.0-adaptive-plan.md). |
| D11 | Min iOS | 17.0 |
| D12 | Name10Things | Archive / reference only. Do not ship under that name. |
| D13 | Per item, optional | Deadline, one reminder, stats (check-ins, last check-in, days on the list), and a streak chosen per item. The item sheet has that item’s calendar. A streak count shows on the card only when it is on. None of this turns the shortlist into a to-do list. |

## 6. Information architecture

Three tabs + Settings gear.

| Tab | SF Symbol | Purpose |
|-----|-----------|---------|
| **Today** | `sun.max` | Cross-category glance + daily check-in entry |
| **Focus** | `target` | Categories → active slots, backlog, item detail |
| **Progress** | `chart.bar` | Streaks, calendar, completion counts |
| **Settings** | (gear on Today) | Slot count, appearance, reminder, legal, widgets help |

## 7. What 1.0 ships

- Onboarding (pick slot count, create first category, add first items)
- Categories with icon + accent
- Active slots (3/5) + backlog + swap/promote
- Item tags (presets + custom), including Productive
- Daily check-in flow
- Progress: calendar + streaks + completed count
- Home screen widgets (see [`WidgetSpec.md`](WidgetSpec.md))
- Settings: slot count, appearance, optional reminder, privacy/support links
- Accessibility: Dynamic Type, VoiceOver labels, 44pt targets, Reduce Motion

## 8. Explicitly not in 1.0

| Cut | Why |
|-----|-----|
| Photos / star ratings on completions | Name10Things memory journal; defer |
| iCloud sync | Spec later |
| Social / sharing cards | Defer |
| Multiple slot sizes per category | One global setting keeps ADHD UX simple |
| “Productive-only” enforced mode | Filter chip is enough; no moral gate |
| Watch / Live Activities | Post-1.0 |
| Timers, AI coach, pets/XP, quadrants | Wrong lane — Vision §3 / AGENTS hard bans |

## 9. Vocabulary

| Use | Avoid |
|-----|-------|
| Focus items / active | Goals you’ve failed |
| Backlog | Rejected / failed ideas |
| Check-in / Skipped / Not today | Failed day |
| Productive (tag) | Good vs bad categories |
| Swap / promote | Force complete |

## 10. Migration note from Name10Things

Reusable *ideas*: capped active set, backlog swap, preferences store, category theming.  
**Not** reused as product: “10 things,” memory-log Timehop, rating scales as core, Goals-as-completion-targets UI.  
Domain code in this repo is rewritten for 3/5 + tags + check-ins; Name10Things stays at `apps/name10things` as reference.
