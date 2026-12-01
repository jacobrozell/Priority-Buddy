# Competitive alignment plan

Turn vision takeaways into shipped behavior and agent-safe defaults.  
**Status:** Approved — in progress · **Spec:** [`../Specs/VisionAndPositioning.md`](../Specs/VisionAndPositioning.md) · **Started:** 2026-11-30

## Goals

1. Keep every agent/session aligned with the shortlist wedge (docs first).  
2. Update **copy and glance UX** so the app doesn’t read as a generic Priority/Focus to-do.  
3. Spec and optionally ship a **stuck-item honesty nudge** (Priority-inspired) without becoming a slip-ledger to-do app.

## Phase 0 — Agent alignment (docs) ✅

| Deliverable | Location |
|-------------|----------|
| Agent entrypoint | [`../AGENTS.md`](../AGENTS.md) |
| Vision + positioning | [`../Specs/VisionAndPositioning.md`](../Specs/VisionAndPositioning.md) |
| This plan | here |
| Cursor rule (repo path) | `personal/.cursor/rules/priority-buddy.mdc` |

**Done when:** new sessions read AGENTS → Vision before feature work.

## Phase 1 — Copy and onboarding (1.0) ✅

Align UI strings with the job, not with “productivity suite.”

| Change | Where | Guidance |
|--------|-------|----------|
| Welcome headline | `OnboardingView` | “Focus on a few things” / urge-to-choose framing |
| Empty states | Today / Focus / Category | “When you get stuck choosing…” / shortlist language |
| Check-in labels | `CheckInSheet` | Did something / Skipped / Not today + no-shame footer |
| Settings footer | Slot size | *recommended 3 for ADHD focus* |
| Widgets help | Settings | Open instead of scrolling your library |
| About / privacy blurb | Settings + legal HTML | Free · on device · no account |

**Done when:** grep for task/todo/fail/P1 language is clean (except FutureIdeas/competitive docs); onboarding matches Vision §2.  
**Shipped:** 2026-11-30 — ScreensAndFlows §4 locked; UI strings updated.

## Phase 2 — Glance hardness (1.0 polish) ✅

| Change | Notes |
|--------|-------|
| Today title-first | Shortlist titles first; category caption quiet; check-in below |
| Widget small | Titles dominate; quiet category + `n/total` footer |
| Pending check-in strip | Secondary under glance; muted chips |
| Productive filter | Optional chip under glance — never forced |

**Done when:** cold open Today answers “what now?” without scrolling past a dashboard of stats.  
**Shipped:** 2026-11-30

## Phase 3 — Stuck-item nudge (1.0) ✅

Inspired by Priority’s slip honesty; shaped for **our** backlog model. Shipped in 1.0 (not gated).

| Piece | Spec |
|-------|------|
| Signal | Active item has no `touchedItemIDs` appearance across last **N=5** `didSomething` check-ins for that category (on/after item created day). Constant: `FocusListLogic.stuckDidSomethingThreshold` |
| UX | Category detail + Today: soft banner “Still focused on X?” · Swap (backlog pick) / Move to backlog · Keep (session dismiss) · never red |
| Domain | `FocusListLogic.stuckActiveItems(...)` + unit tests |
| Out of scope | Scores, A–F grades, postpone half-points, evening “contract” rituals |

**Done when:** FocusListSpec + ScreensAndFlows updated; tests green; banner ships in 1.0.

## Phase 4 — Store positioning (before Connect)

| Change | Notes |
|--------|-------|
| Final Buddy name | Owner pick; avoid Focus Buddy / bare Priority collision |
| Subtitle | Job-shaped, ≤30 chars (e.g. “Short lists for stuck moments”) |
| Description | Lead with urge + categories + 3/5; mention free/private; **do not** lead with streaks/timer |
| Keywords | shortlist, ADHD, focus list — not pomodoro/eisenhower |

**Doc portion:** ✅ paste-ready draft in [`../docs/release/app-store-copy.md`](../docs/release/app-store-copy.md) (2026-11-30).  
**Still open:** final display name is an **owner decision**; bundle ID / Xcode project stay `PriorityBuddy` until then.  
**Done when:** `docs/release/` has paste-ready copy; bundle/display name match owner decision.

## Explicit non-goals (this plan)

Timers, Live Activities, AI, pets/XP, quadrants, accounts, Name10Things photo memory.

## Progress log

| Date | Note |
|------|------|
| 2026-11-30 | Phase 0 docs + plan created from competitive review |
| 2026-11-30 | Phase 1 copy pass (onboarding, empties, check-in, settings, legal) |
| 2026-11-30 | Phase 3 stuck-item nudge (domain + banner + specs) shipped for 1.0 |
| 2026-11-30 | Phase 4 doc draft: `docs/release/app-store-copy.md` (subtitle/keywords/description/What’s New + name alts). Final store name still owner decision. |
| 2026-11-30 | Phase 2 glance (Today title-first + widget small) |
