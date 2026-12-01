# Screens and user flows — Priority Buddy 1.0

Authoritative UI map. Component tokens live in [`DesignSystemSpec.md`](DesignSystemSpec.md).

## 1. Navigation map

```mermaid
flowchart TB
  subgraph tabs [Tab bar]
    Today[Today]
    Focus[Focus]
    Progress[Progress]
  end
  Settings[Settings]
  Today -->|gear| Settings
  Onboarding[Onboarding]
  Onboarding --> Today
  Today --> CheckIn[Check-in sheet]
  Today --> CatDetail[Category detail]
  Focus --> CatDetail
  Focus --> NewCat[New category sheet]
  CatDetail --> ItemDetail[Item detail]
  CatDetail --> Swap[Swap / promote sheet]
  CatDetail --> AddItem[Add item sheet]
  Progress --> CatProgress[Category progress]
```

## 2. Screen inventory

### 2.1 Onboarding (first launch)

| Step | Content | Primary CTA |
|------|---------|-------------|
| 1 Welcome | “Focus on a few things” + urge-to-choose / not endless to-do | Continue |
| 2 Slot size | “How many on your shortlist?” · **3 · Recommended** / 5 | Continue |
| 3 First category | “Where do you get stuck choosing?” + icon presets | Continue |
| 4 First items | “Name what you’re focused on” · up to N · skip OK | Done → Today |

Skippable after step 2 if user wants empty home (empty states guide next action). Copy locked to Vision — see §4.

### 2.2 Today

**Job:** Answer “what should I do?” in under two seconds; check-in is secondary.

| Block | Behavior |
|-------|----------|
| Header | “Today”; gear → Settings |
| **Focus glance (first)** | Category name opens that category. Per category: quiet caption + each shortlist item as its own row: **title**, the user’s note only when they wrote one (2 lines), a due line only when a deadline is set, a remind line only when a reminder is set, a date only after a check-in (Today, or the last day), a streak count only when that item’s streak is on and the run is at least 1 day, tags. No filler line on an untouched item. A chevron marks each row; tap it, or Edit in the category menu, to change title, notes, tags, deadline, reminder, and streak. “Check in” sits in the category header when that category is still pending |
| Filter | Below glance: All / Productive — optional, never forced |
| Check-in strip | Below filter: muted chips for remaining pending categories, or “You’re set for today.” |
| Stuck nudge | Below check-in: soft “Still focused on X?” when an active item is stuck (FocusListSpec). Swap · Keep (session). Never red; one item at a time |
| Empty | CTA copy → Focus tab |

Do not put a check-in dashboard above the shortlist titles.

### 2.3 Focus

**Job:** Manage categories and the capped active set.

| Element | Behavior |
|---------|----------|
| List | Category cards: name, icon, `activeCount / slotCount`, last check-in caption |
| + | New category sheet |
| Row tap | Category detail |

### 2.4 Category detail

| Section | Behavior |
|---------|----------|
| Header | Name, icon, accent; pencil edits the name and icon; Check in today |
| Stuck nudge | Soft banner when an active item has no `touchedItemIDs` in the last N=`5` `didSomething` check-ins: “Still focused on X?” · **Swap** opens backlog pick (replaces that active) or Move to backlog if empty · **Keep** dismisses for the session. Brand/muted only — never red / never “failed” |
| Active | Exactly the active items (≤ slot count). Drag the handle or Move up / Move down. Menu: Edit, Complete, Move to backlog, Delete |
| Backlog | Candidates. Promote into a free slot or Swap when full. Menu: Delete |
| Completed | Collapsed by default. Menu: Delete |
| Tags legend | Optional filter chips for tags present in this category |

### 2.5 Add / edit item sheet

- Title (required)
- Notes (optional)
- Tags: preset chips (Productive, Fun, Quick, Long, Learning, Health) + Add tag for a custom word
- Placement: Active (if room) or Backlog (default when full)
- **Optional** section, off unless the user turns it on: deadline (date), reminder (date and time, one local notification), streak (chosen here, including on creation), and — when editing — stats (check-in count, last check-in, days on the list). Saving with the toggles off clears a deadline or reminder and turns the streak off. Past deadlines read “Was due …”, never “failed” or red. A streak uses the same never-miss-twice rule as a category, counting only days this item was touched. The count shows on the card only while the streak is on and greater than zero.

### 2.6 Swap / promote sheet

When promoting into a full category: “Replace which focus item?” list of actives → confirm. Backlog item becomes active; displaced item goes to backlog.

### 2.7 Item detail

Tap a row to edit. Title, notes, tags, optional deadline, reminder, and streak, stats for that item, and a month calendar of days this item was touched. Delete removes the item from the category. Actions on the category screen: Complete, Move to backlog / Promote, reorder, Delete.

### 2.8 Check-in sheet

Per category (or multi if opened from Today strip for one category):

1. Category name + today’s date  
2. Choice buttons: **Did something** / **Skipped** / **Not today**  
3. If Did something: optional pick which active item(s) touched (multi-select, can be empty)  
4. Optional note  
5. Save → haptic + dismiss  

Idempotent: reopening today edits the existing check-in.

### 2.9 Progress

| Block | Behavior |
|-------|----------|
| Summary | Categories with current streak; check-ins this week |
| Calendar | Month heatmap of any check-in / per selected category |
| Completions | Count of completed focus items (lifetime / this year) |

Tap a streak row → that category’s calendar and streak. The rule caption is “One miss pauses; two in a row ends the streak.” Filter chips still narrow the Progress calendar without leaving the screen.

### 2.10 Settings

| Row | Behavior |
|-----|----------|
| Active list size | 3 (Recommended) / 5 — confirm dialog when shrinking |
| Appearance | System / Light / Dark |
| Daily reminder | Off / time picker (one notification) |
| Widgets | Short how-to + deep link note |
| Privacy / Support | Hosted HTML |
| Version | Marketing + build |

## 3. Critical flows

### F1 — Urge to play a game

1. Open app (or widget) → Today  
2. See Games active titles  
3. Optionally filter Productive if seeking that vibe  
4. Pick item → play in real life → later Check-in → Did something  

### F2 — Shift focus (swap)

1. Focus → category → Backlog → Promote  
2. If full → pick active to demote  
3. Today glance updates; widget reloads  

### F3 — Change 5 → 3

1. Settings → Active list size → 3  
2. Confirm: “Keep your 3 oldest focus items; extras move to backlog.” (actually: keep first N by sort order)  
3. Persist; widgets reload  

### F4 — Daily reminder

Settings: off by default. One repeating local notification at the chosen time. Title “Today”. Body is the first pending category and its first shortlist title (`Games · Hades II`), “You’re set” when every category is checked in, or “Nothing on your shortlist yet”. Tap opens Today. Item reminders are separate and open that category. Turning the daily reminder off removes only that notification.

## 4. Empty & error states (locked copy)

| State | Copy |
|-------|------|
| Today — no categories | Title: “Nothing on your shortlist yet” · Message: stuck-choosing + short list ready |
| Focus — no categories | Title: “Where do you get stuck choosing?” · Message: category = urge context + 3/5 shortlist |
| Empty shortlist (category) | “Name up to N things you’re focused on right now — what you’ll see when the urge hits.” |
| Empty backlog | “Ideas waiting for a shortlist slot. Swap anytime.” |
| All checked in | “You’re set for today.” |
| Check-in footer | Any answer is fine; Skipped / Not today ≠ failed |
| Settings shortlist footer | 3 recommended for ADHD focus; shrink moves extras to backlog |
| Widgets help | Open widget instead of scrolling your library |
| About | “Free. On your device. No account.” |
| Slot full on add | Offer Backlog or Swap · error: “This shortlist is full at N…” |
| Stuck-item nudge | “Still focused on X?” · Swap / Move to backlog · Keep · no fail/red language |

Avoid: task, to-do, fail, P1, overdue (except competitive docs).

## 5. Widget entry points

See [`WidgetSpec.md`](WidgetSpec.md). Taps open Today or a specific category via URL scheme `prioritybuddy://`.
