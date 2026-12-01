# Priority Buddy — agent guide

**Read this file first** when working in this repo. Then the linked vision and product specs before adding features or rewriting copy.

**Last updated:** 2026-12-01  
**Name status:** Store title is **provisional** (“Priority Buddy”). Folder/bundle may lag a rename — ask before App Store Connect or public marketing copy.

---

## Product snapshot

| Topic | Reality |
|-------|---------|
| **One job** | When the urge hits (game, book, workout…), show the **short list you already chose** for that context |
| **Not** | A general to-do list, Eisenhower matrix, Pomodoro timer, AI coach, or pet/XP gamification app |
| **Core mechanic** | **3 (recommended) or 5** active focus items per category; everything else in backlog |
| **Bundle ID** | `com.jacobrozell.PriorityBuddy` (rename only with owner approval) |
| **Min iOS** | 17.0 |
| **Apple team** | `7JT2JB89AV` (personal) |
| **Monetization / telemetry** | Free, no IAP, no analytics in 1.0 |
| **Supersedes** | `apps/name10things` — reference only; do not ship that name |

---

## Vision lock (non-negotiable)

Full write-up: [`Specs/VisionAndPositioning.md`](Specs/VisionAndPositioning.md).

1. **Wedge:** category-bound capped shortlists for leisure/learning *urges* — not “manage my day.”
2. **Glance &lt; 2 seconds:** Today + widgets must answer “what did I mean to do?” without setup friction.
3. **Honesty without guilt:** Skipped / Not today / never-miss-twice streaks. No red fail, no streak paywalls.
4. **Do not drift** into timers, AI chat, pets/XP rooms, quadrants, or infinite lists.
5. **Privacy + free** are differentiators — keep saying them; don’t add accounts for 1.0.

If a feature request doesn’t strengthen the wedge, put it in `FutureIdeas/` or refuse it for the current version.

---

## Read order

| Task | Start here |
|------|------------|
| **Any feature / copy / IA change** | [Specs/VisionAndPositioning.md](Specs/VisionAndPositioning.md) → [Specs/ProductSpec.md](Specs/ProductSpec.md) |
| Screens / flows | [Specs/ScreensAndFlows.md](Specs/ScreensAndFlows.md) |
| UI tokens | [Specs/DesignSystemSpec.md](Specs/DesignSystemSpec.md) |
| Widgets | [Specs/WidgetSpec.md](Specs/WidgetSpec.md) |
| Progress / streaks | [Specs/features/ProgressSpec.md](Specs/features/ProgressSpec.md) |
| Focus slots / tags | [Specs/features/FocusListSpec.md](Specs/features/FocusListSpec.md) |
| Competitive follow-ups | [ongoing/competitive-alignment-plan.md](ongoing/competitive-alignment-plan.md) |
| Ship gate | [docs/release/todo.md](docs/release/todo.md) |
| Post-1.0 ideas | [FutureIdeas/backlog.md](FutureIdeas/backlog.md) |

**Spec governance:** user-visible behavior changes update the matching spec in the same change set.

---

## Hard “do not build” (1.0 and default later)

| Temptation | Why not |
|------------|---------|
| Pomodoro / focus timer / Live Activity session | Saturated “Focus Buddy” market; wrong job |
| AI coach / chat / body-double companion | Crowded ADHD suite lane |
| Pets, coins, XP rooms, leaderboards | Shame-adjacent gamification we explicitly avoid |
| Eisenhower / priority quadrants | Adds decisions; our product *removes* them |
| Unlimited active items or per-category slot overrides | Cap *is* the product |
| Guilt copy, red “failed,” streak freezes for sale | Breaks self-compassion rules |
| Accounts / server sync for 1.0 | Spec iCloud later if needed |

---

## Repository layout

```
PriorityBuddy/
├── AGENTS.md                 ← you are here
├── Specs/                    ← product + vision + feature contracts
├── ongoing/                  ← in-flight plans
├── FutureIdeas/              ← not committed for current version
├── docs/release/             ← ship checklist
├── PriorityBuddy/            ← app + widget + tests sources
└── project.yml               ← XcodeGen; regenerate .xcodeproj
```

```bash
cd apps/PriorityBuddy
xcodegen generate
```

Do not hand-edit `PriorityBuddy.xcodeproj` as the source of truth.

---

## Architecture notes

- Domain is Foundation-only (`Domain/`). Features never put business rules only in views.
- Persistence: App Group JSON snapshot for app + widgets (`Data/`). Saving reloads widgets and reconciles the daily reminder plus item reminders.
- Design tokens: `Color.pb*`, `Spacing`, `Radius` — no raw hex in views.
- Personal git: `jacobrozell` via `github.com-personal`. Never `jrozellOCV` / iosbuild / myocv.

---

## When unsure

Prefer: smaller surface, clearer glance, backlog/swap, compassionate check-in.  
Defer: anything that makes the home screen look like a productivity dashboard.
