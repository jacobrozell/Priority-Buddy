# Priority Buddy 1.0.0 — release todo

Ship gate for first App Store / TestFlight build.

## Product / docs

- [x] ProductSpec, ScreensAndFlows, DesignSystemSpec, WidgetSpec
- [x] Vision + AGENTS lock ([`AGENTS.md`](../../AGENTS.md), [`VisionAndPositioning.md`](../../Specs/VisionAndPositioning.md))
- [x] Competitive alignment Phases 0–4 — copy, glance, stuck-item (N=5), store draft · [`ongoing/competitive-alignment-plan.md`](../../ongoing/competitive-alignment-plan.md)
- [x] Feature specs under `Specs/features/` (focus list, progress) match the current screens
- [x] Privacy + Support HTML drafts in `docs/legal/` — GitHub Pages hosting still open
- [x] App Store copy draft — [`app-store-copy.md`](app-store-copy.md) (Vision §2 / plan Phase 4); **name still open** (owner locks Shortlist/Name/Pick/Glance Buddy or keeps Priority Buddy)
- [x] 1024 app icon (placeholder cobalt) — marketing screenshots still open

## Engineering

- [x] Domain + unit tests (slots, swap, check-in, shrink, streaks, stuck-item, snapshot, WCAG, item detail, reorder, reminders)
- [x] Today / Focus / Progress / Settings / Onboarding — heatmap, category calendar, item edit, reorder, delete
- [x] Widget extension + App Group + Focus Glance config (“Today’s top” / category) + deep links
- [x] Daily reminder (Settings, off by default) and per-item reminders
- [x] URL scheme routing (`prioritybuddy://today`, `://category/{id}`)
- [ ] Accessibility smoke (VoiceOver Today + Category, Dynamic Type AX3)
- [ ] Adaptive 1.0 (landscape short-height, iPad resize, iPhone Duo, widget gallery) — light/dark Today and the daily reminder are in · [`ongoing/1.0.0-adaptive-plan.md`](../../ongoing/1.0.0-adaptive-plan.md)
- [ ] Device QA: iPhone portrait+landscape, iPad resize, Duo, Edit Widget on device

## Store

- [ ] App Store Connect record + bundle `com.jacobrozell.PriorityBuddy`
- [ ] Xcode Cloud / archive via personal team `7JT2JB89AV`
- [ ] TestFlight internal
- [ ] App Review submit

## Explicit non-goals for 1.0

Photos, iCloud, ratings, Name10Things data import.
