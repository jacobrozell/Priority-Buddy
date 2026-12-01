# Priority Buddy

Focus on a few things.

ADHD-friendly lists: **3 or 5** active focus items per category, daily check-ins, and tags (including **Productive**) so when the urge hits you can see what you actually meant to do.

Inspired by Paul Baribeau’s *Name 10 Things*. Replaces the Name10Things prototype (`apps/name10things`) with a tighter product.

**Agents:** start at [`AGENTS.md`](AGENTS.md) and [`Specs/VisionAndPositioning.md`](Specs/VisionAndPositioning.md).

**Status:** 1.0.0 (1) in progress · pre-TestFlight · Branch: `main` · Store name provisional

## Tabs

| Tab | Purpose |
|-----|---------|
| **Today** | Glance + check-in |
| **Focus** | Categories, active slots, backlog |
| **Progress** | Streaks and calendar |
| Settings (gear) | Slot size 3/5, appearance, reminder, widgets help |

## Build

```bash
cd apps/PriorityBuddy
xcodegen generate
open PriorityBuddy.xcodeproj
```

| | |
|--|--|
| **Bundle ID** | `com.jacobrozell.PriorityBuddy` |
| **App Group** | `group.com.jacobrozell.PriorityBuddy` |
| **Version** | 1.0.0 (1) |
| **Min iOS** | 17.0 |
| **Team** | `7JT2JB89AV` |

## Docs

| Doc | Purpose |
|-----|---------|
| [`Specs/ProductSpec.md`](Specs/ProductSpec.md) | Product contract |
| [`Specs/ScreensAndFlows.md`](Specs/ScreensAndFlows.md) | Screens + flows |
| [`Specs/DesignSystemSpec.md`](Specs/DesignSystemSpec.md) | Buddy-native UI |
| [`Specs/WidgetSpec.md`](Specs/WidgetSpec.md) | 1.0 widgets |
| [`docs/release/todo.md`](docs/release/todo.md) | Ship checklist |
| [`ongoing/README.md`](ongoing/README.md) | Active implementation |

## Layout

```
PriorityBuddy/
├── PriorityBuddy/     App, Domain, Data, DesignSystem, Features, Widget, Tests
├── Specs/
├── docs/release/
└── project.yml
```
