# Behavior Spec — v1.0

The exact rules for how reminders behave. Every rule has an ID (e.g. `ALR-4`) so tests and code can reference it. If code and this spec disagree, **the spec wins** — fix the code or change the spec on purpose.

Related: [`reminder-app-concept.md`](../reminder-app-concept.md) (concepts, data model) · [`ROADMAP.md`](../ROADMAP.md) (phasing) · [`product-decisions.md`](product-decisions.md)

**Scope:** v1.0 (Android, local-only, no account). Rules marked *(v1.1+)* are listed only so the v1.0 design doesn't block them.

---

## 0. Terms

| Term | Meaning |
|---|---|
| **Reminder** | The thing the user created or imported ("Mom's birthday", yearly) |
| **Occurrence** | One instance of a reminder ("Mom's birthday 2026") |
| **Anchor** | The moment alert offsets are measured from (see `TIM-10`) |
| **Alert stage** | One entry in an alert plan: an offset + channels |
| **Fire time** | Anchor + offset = when a stage's notification should appear |
| **Day time** | User's default time for date-only items. Default **09:00** (`PRF-3`) |
| **Resolved** | Occurrence in a terminal state: `done`, `skipped`, or `passed` |
| **Completable** | Types that can be marked done: **Task** always; **Occasion** per occurrence; **Bill**; **place reminders** (`LOC-3`) |
| **Place** | A saved location with a radius that place reminders ring at (`LOC-1`) |

---

## 1. Timing (`TIM`)

- **TIM-1** A reminder's timing is one of:
  - `datetime` — a specific time, e.g. "6:00 PM Sun Oct 5"
  - `date` — a whole day, no time, e.g. "Oct 12"
- **TIM-2** **Every `datetime` reminder has a time zone** (IANA, e.g. `America/New_York`), like Google Calendar. The time means that wall-clock time *in that zone*.
- **TIM-3** New reminders get the user's **default time zone** (`PRF-1`). The user can change the time zone on any individual reminder (time zone picker next to the time).
- **TIM-4** **`date` reminders have no time zone** (like all-day events in Google Calendar): "Oct 12" is Oct 12 wherever the user is, and the anchor uses day time in the device's current zone.
- **TIM-5** Calendar-imported events keep the source event's time zone.
- **TIM-6** **Display:** times are shown converted to the device's current zone. If a reminder's zone differs from the device zone, its original time is shown too: "6:00 PM (3:00 PM London)".
- **TIM-7** Changing the default time zone (`PRF-1`) asks: **"Only new reminders"** or **"Also move upcoming reminders"**. The second option changes the time zone of every unresolved reminder still in the old default zone, keeping the same wall-clock time (6:00 PM stays 6:00 PM, in the new zone). Reminders the user set to a specific zone by hand are not changed.
- **TIM-8** **Travel:** when the device zone changes and differs from the default zone, show a one-time prompt: "Switch your default time zone to [new zone]?" (setting `PRF-2`, default **on**). Until the user accepts, reminders keep their own zones; times are displayed converted (`TIM-6`).
- **TIM-9** The parser recognizes explicit zones in input ("3pm EST", "15:00 London") and sets that reminder's zone (`CAP-9`).
- **TIM-10** Anchor:
  - `datetime` → the start time
  - `date` → that date at **day time** (`PRF-3`)
- **TIM-11** End time is **optional on every type**. Defaults when none is given: Meeting = start + 30 min · Event = start + 1 h · Task = **no end** (just a due time) · `date` = end of that day (23:59:59). The user can add an end time to a task (e.g. "Work on report 2–4 PM").
- **TIM-12** **Due time** (used for overdue, `OVD-1`):
  - `datetime` task → its end time if it has one, otherwise its start time
  - `date` task or occasion → **end of that day** (a task due "Oct 15" is not overdue at 9:01 AM on Oct 15)
  - Alerts still use the anchor (`TIM-10`), not the due time.
- **TIM-13** DST gap (time doesn't exist, e.g. 02:30 on spring-forward day): shift **forward by the length of the gap** (02:30 → 03:30).
- **TIM-14** DST overlap (time happens twice, e.g. 01:30 on fall-back day): use the **first** occurrence.
- **TIM-15** On device time-zone change: recompute fire times for `date` reminders (which follow the device zone) and reschedule (`SCH-5`). `datetime` reminders keep their absolute moment in time.

## 2. Recurrence (`REC`)

- **REC-1** Recurrence is stored as an RFC 5545 RRULE plus `repeat_mode`: `fixed` or `after_completion`.
- **REC-2** `fixed` occurrences are generated from the RRULE starting at the reminder's original start.
- **REC-3** **Month-end clamp:** a monthly rule on day 29–31 falls on the **last day of the month** in shorter months (rent "on the 31st" → Feb 28/29, Apr 30). *Note: plain RRULE skips these months; the engine must clamp.*
- **REC-4** **Feb 29 yearly:** falls on **Feb 28** in non-leap years.
- **REC-5** "Last business day" = last Mon–Fri of the month. Public holidays are ignored (D3).
- **REC-6** `after_completion`: only **one** unresolved occurrence exists at a time. When it's resolved as `done`, the next occurrence = **completion date + interval**, at the original time of day.
  - Example: "Change AC filter every 3 months", due Oct 1, done Oct 10 → next due Jan 10.
  - Done early (Sep 25) → next due Dec 25.
- **REC-7** `after_completion` + `skipped`: next occurrence = **the skipped occurrence's due date + interval** (skipping doesn't reset the clock to today).
- **REC-8** `after_completion` while unresolved: no new occurrences are created; the current one stays overdue (`OVD-1`).
- **REC-9** Recurrence end: RRULE `UNTIL` or `COUNT`. When the last occurrence is resolved, the reminder is archived (`DAT-3`).
- **REC-10** `after_completion` is only allowed on completable types (Task, Occasion). Meetings/Events use `fixed`.

### Editing recurring reminders

- **REC-11** Editing a recurring reminder asks: **"This one"** or **"This and future"**.
- **REC-12** "This one" → stores an override on that Occurrence only (time, alert plan). The series is unchanged.
- **REC-13** "This and future" → splits the series: the original ends before this occurrence (RRULE `UNTIL`), and a new reminder starts at this occurrence with the edits. Past occurrences keep their history.
- **REC-14** Past (resolved) occurrences cannot be edited, only viewed.
- **REC-15** Deleting a recurring reminder asks: **"This one"** (occurrence → `skipped`) or **"All"** (delete reminder, `DAT-1`).

## 3. Occurrence lifecycle (`OCC`)

### States

| State | Meaning | Terminal? |
|---|---|---|
| `pending` | Waiting; alerts scheduled | no |
| `snoozed` | User delayed the alert; re-fires at `snoozed_until` | no |
| `prepared` | Occasion only: user tapped "I'm prepared"; prep alerts stopped | no |
| `done` | Completed by user | yes |
| `skipped` | User chose to skip this occurrence | yes |
| `passed` | Time is over, no action needed (non-completable types, and occasions after their day) | yes |

"Overdue" is **not a state**: it's derived (`OVD-1`).

### Transitions

| From | Trigger | To | Rule |
|---|---|---|---|
| `pending` | Snooze action | `snoozed` | `NTF-4` |
| `snoozed` | `snoozed_until` reached (alert re-fires) | `pending` | |
| `pending` / `snoozed` | Done (Task, Occasion) | `done` | |
| `pending` / `snoozed` / `prepared` | Skip | `skipped` | |
| `pending` / `snoozed` | "I'm prepared" (Occasion) | `prepared` | `OCC-3` |
| `pending` / `snoozed` | End time passes (Meeting, Event) | `passed` | `OCC-2` |
| `pending` / `snoozed` / `prepared` | Day ends (Occasion) | `passed` | `OCC-2` |
| `done` / `skipped` | Undo | previous state | `OCC-5` |

- **OCC-1** Tasks never become `passed` — an unresolved task stays unresolved (and overdue) until done or skipped.
- **OCC-2** Meetings and Events become `passed` automatically at their end time. Occasions become `passed` at the end of their day if not done/skipped.
- **OCC-3** "I'm prepared" cancels the remaining alert stages with **offset < 0** (prep nudges) but **keeps** stages with offset ≥ 0 (the day-of reminder still fires: "Today is Mom's birthday").
- **OCC-4** Resolving an occurrence (`done`/`skipped`/`passed`) cancels all its pending alarms and removes its notifications from the notification shade.
- **OCC-5** Undo: a 5-second "Undo" snackbar after any done/skip in the app; from the occurrence detail screen, "Mark as not done" is available while the occurrence is the latest one of its series. Undo restores alarms whose fire time is still in the future.
- **OCC-6** Occurrences are created on demand (`SCH-2`). Future occurrences shown in "Later" can be computed on the fly and only need to be saved when their state changes.

## 4. Alert plans (`ALR`)

- **ALR-1** An alert plan is a list of stages: `{ offset, channels }`. Offsets can be negative (before), zero (at), using units of minutes, hours, days, weeks, or months.
- **ALR-2** Fire time = anchor (`TIM-10`) + offset. Day/week/month offsets on a `date` reminder keep the day time (e.g. `−7d` on Oct 12 → Oct 5, 09:00).
- **ALR-3** Month offsets use calendar math with month-end clamp (`−1 month` from Mar 31 → Feb 28/29).
- **ALR-4** **Any type can have any number of stages** (max 10). Type only sets the defaults:

| Type | Default alert plan |
|---|---|
| Meeting | `−10m` |
| Task (datetime) | `0` |
| Task (date) | `0` (= day time) |
| Event | `−1h` |
| Occasion | `−7d`, `−1d`, `0` (= day time on the day) |
| Bill · payment | `−2d`, `0` · nag until done **on** (2h) |
| Bill · subscription | `−1d` |
| Bill · free trial | `−3d`, `−1d` |

- **ALR-5** "Start by" preset (Tasks with a due date): adds one stage at a user-chosen lead time (e.g. `−2d`) labelled "Start by" in the notification.
- **ALR-6** **Past stages at save time:** stages whose fire time is already past when a reminder is created or edited are dropped for that occurrence. If that leaves no stages and the anchor is still in the future, one alert is scheduled at the anchor.
- **ALR-7** A reminder can have **no alerts** (empty plan). It still appears in the list.
- **ALR-8** Channel in v1.0 is always `push` (local notification). `email` stages are stored but ignored until v1.1 *(v1.1+)*.

### Nag until done

- **ALR-9** Opt-in per reminder, completable types only. Intervals offered: 30 min, 1 h, 2 h (default), 4 h.
- **ALR-10** Starts after the **last** stage of an occurrence has fired, if the occurrence is still unresolved.
- **ALR-11** Nags only inside the user's **nag hours** (`PRF-4`, default **08:00–22:00**, device local time); a nag that would fall outside them moves to the start of the next window.
- **ALR-12** Stops when the occurrence is resolved. Snooze pauses nagging until `snoozed_until`, then nagging resumes.
- **ALR-13** Stops after **3 days** of nagging; the occurrence then only appears in the digest and Overdue group.

## 5. Scheduling (`SCH`)

- **SCH-1** The device schedules all alerts (exact alarms). Nothing depends on a server.
- **SCH-2** **Rolling window:** only fire times within the next **14 days** are registered with the OS. Occurrences in that window are saved to the database.
- **SCH-3** **Cap:** at most **400** registered alarms (Android allows ~500 per app). If over the cap, register the earliest 400; the rest are picked up by the next top-up.
- **SCH-4** Every alarm has a stable key: `(occurrence_id, stage_index, nag_seq)`. Registering the same key twice replaces, never duplicates.
- **SCH-5** **Top-up/rebuild** runs on: app open · daily background job · device reboot · app update · time change · time-zone change · any reminder create/edit/delete · permission granted.
- **SCH-6** **Never fire twice:** before showing a notification, check `alerts_sent` for the key; record it immediately after showing.
- **SCH-7** **Late alarms** (device off, Doze delay, rebuild after reboot), using the user's **late-alert cutoff** (`PRF-6`, default **2 hours**):
  - Fire time passed **within the cutoff** → show now, marked "(late)" in the notification time. If several are late at once, show them grouped.
  - **Beyond the cutoff** → don't notify; record as **missed** for the digest (`DIG-2`).
  - Cutoff "Always" → every late alert is shown, however late.
- **SCH-8** **Editing timing** cancels the occurrence's future alarms and recomputes from the new anchor. `alerts_sent` entries are cleared for stages whose new fire time is in the future (they can fire again).
- **SCH-9** **Exact alarm permission denied** (`PRM-2`): schedule inexact alarms with a 10-minute window instead and show a warning.
- **SCH-10** Notifications in the same minute are each shown separately; with 4 or more visible at once, Android groups them under a summary ("4 reminders").

## 6. Notifications & actions (`NTF`)

- **NTF-1** Notification title = reminder title. Body = when + stage label (e.g. "In 1 week · Oct 12", "Start by · due Friday", "Today", "Overdue since 9:00 AM"). Exact wording lives in `copy.md`.
- **NTF-2** Action buttons (max 3):

| Situation | Buttons |
|---|---|
| Task (any stage, incl. nag) | **Snooze 1h** · **Tomorrow** · **Done** |
| Occasion — prep stage (offset < 0) | **Tomorrow** · **I'm prepared** · **Done** |
| Occasion — day-of stage | **Snooze 1h** · **Done** |
| Meeting / Event | **Snooze 5m** · **Open** |
| Place reminder (`LOC-9`) | **In 1 hour** · **Next time** · **Done** |
| Digest | **Open** |

- **NTF-3** Tapping the notification body opens that occurrence's detail screen.
- **NTF-4** **Snooze only delays the alert, never the due date.** "Snooze 1h" / "Snooze 5m" re-fire that stage after the delay; "Tomorrow" re-fires tomorrow at the time set by `PRF-5` (default **day time**, 09:00; alternative: same time as now). The occurrence keeps its due date (so a snoozed overdue task stays overdue). Moving the due date is a **reschedule** (`NTF-7`).
- **NTF-5** While snoozed, other future stages still fire on schedule. If one fires before the snooze ends, the snooze is cleared (the newer alert replaces it).
- **NTF-6** Swiping a notification away changes nothing: no state change, and nagging continues.
- **NTF-7** Reschedule (in-app half-sheet only, not a notification button): changes the occurrence's time for this occurrence (`REC-12`), and recomputes alerts (`SCH-8`).
- **NTF-8** Notification actions work **without opening the app** and complete within 1 s.
- **NTF-9** After **Done** or **I'm prepared** from a notification, the notification is replaced for 5 s by a confirmation ("Done · Pay rent") with **Undo**, then disappears. Undo restores the previous state (`OCC-5`).

## 7. Overdue & digest (`OVD`, `DIG`)

- **OVD-1** An occurrence is **overdue** when: type is completable · state is `pending` or `snoozed` · due time (`TIM-12`) has passed.
- **OVD-2** Overdue occurrences appear in the **Overdue** group at the top of the list, oldest first, until resolved.
- **OVD-3** After **30 days** overdue, the digest asks "Still relevant?" with **Keep** / **Skip** for that occurrence.
- **DIG-1** The digest is generated daily at the **digest time** (`PRF-7`, default **08:00** local). The in-app card shows only what the list can't: **old overdue items asking "Still relevant?"** (`OVD-3`), **missed alerts**, **events removed from the calendar** and new contact birthdays (`CON-6`). Overdue items and upcoming occasions are already in the list, so they alone don't bring the card up. It stays at the top of the list until dismissed or the day ends.
- **DIG-2** Contents (empty sections hidden):
  1. Overdue tasks and occasions (`OVD-1`)
  2. Missed alerts (`SCH-7`, or alerts not shown because notifications were off)
  3. Occasions in the next 7 days not yet `prepared` or `done`
  4. Calendar events with alerts that were removed from the calendar (`CAL-8`)
- **DIG-3** If the digest has content (any of `DIG-2` §1–4, even when the card isn't shown), one notification is posted ("3 overdue · 1 missed") — setting, default **on**. If empty, no notification and no card.

## 8. Quick-capture defaults (`CAP`)

Detailed parser rules and examples live in `parser-test-set.md`. These are the defaults the rest of the app relies on:

- **CAP-1** No date and no time → **tomorrow at day time**.
- **CAP-2** Date but no time → `date` timing on that date (anchor = day time).
- **CAP-3** Time but no date → **today** if that time is still ahead, otherwise **tomorrow**.
- **CAP-4** Weekday name ("Friday") → the next such day; **today** if today is that day and the time (if given) is still ahead.
- **CAP-5** Hour without am/pm: **1–6 → PM**, **7–11 → AM**, **12 → PM** — and the time chip is highlighted so the user can check it.
- **CAP-6** Type guess from keywords; default **Task**. Context guess from keywords; otherwise the type's default context.
- **CAP-7** The user always sees the parse preview before saving; nothing is saved from voice or share-sheet input without it.
- **CAP-8** The original text is saved as `raw_input`.
- **CAP-9** An explicit time zone in the input ("3pm EST", "10am Tokyo time") sets the reminder's zone; otherwise the default zone is used (`TIM-3`). The zone chip is shown only when it differs from the default.
- **CAP-10** A time range ("2–4pm", "from 2 to 4") sets start and end time (`TIM-11`).
- **CAP-11** Editing a preview chip by hand **locks** that field: further typing no longer changes it.
- **CAP-12** Shared text (share sheet): links never become the title — they are removed from the input and go into notes. Text longer than 120 characters: the first sentence is parsed as the input; the full text goes into notes. A link-only share opens with an empty input (the user types what it's about) and the link in notes.
- **CAP-13** Timed reminders show **Time** (start) and **Ends** as separate rows on the capture sheet. Ends is empty unless the text gave a range or the type has a default end (`TIM-11`); the user can set it (an end at or before the start means the next day) or clear it. A hand-set end locks like other fields (`CAP-11`).

## 8b. Templates (`TPL`)

- **TPL-1** The capture sheet shows template chips when the input is empty: **Birthday · Bill due · Subscription · Free trial · Renewal · Night out · Appointment**.
- **TPL-2** Tapping a template sets and **locks** (`CAP-11`) its type, repeat, and alert fields, then focuses the input with a template-specific placeholder. The user types the rest (who/what/when); the parser fills only unlocked fields.
- **TPL-3** Template definitions (v1.0, fixed set):

| Template | Type | Repeat | Alerts | Extras | Placeholder |
|---|---|---|---|---|---|
| Birthday | Occasion | Yearly | −7d, −1d, 0 | Title gets "'s birthday" appended if the user types only a name | *Whose birthday? When?* |
| Bill due | Bill · payment | Monthly | −2d, 0 | Nag until done **on** (2h) | *Which bill? Due on the…* |
| Renewal | Task | Yearly | −1 month, −1 week, 0 | — | *What renews? When?* |
| Free trial | Bill · free trial | None | −3d, −1d | Date (the day it ends) defaults to **in 7 days**; title gets "… free trial" | *Which trial? Ends when?* |
| Subscription | Bill · subscription | Monthly | −1d | — | *Which subscription? Renews on the…* |
| Night out | Event | None | −1d, −1h | Time defaults to 19:00 | *Where and when?* |
| Appointment | Event | None | −1d (20:00 the evening before), −1h | — | *What and when?* |

- **TPL-4** Tapping a different template replaces the locked fields; clearing the input removes the template.
- **TPL-5** *(v1.2)* User-defined custom templates.

## 9. Calendar import (`CAL`)

- **CAL-1** Only calendars the user selected are imported. Nothing is imported until the user grants calendar permission and picks calendars.
- **CAL-2** Import window: **1 day ago → 60 days ahead**. Refreshed on app open, every 6 hours (background), and when Android reports a calendar change.
- **CAL-3** Imported events are read-only, never completable, and become `passed` at their end time.
- **CAL-4** Auto-tag rules, first match wins:
  1. From the device "Birthdays"/contacts calendar → **Occasion** · Personal
  2. All-day **and** repeats yearly → **Occasion** · Personal
  3. Has at least one attendee other than the user → **Meeting** · Work
  4. Everything else → **Event** · Personal
- **CAL-5** User corrections of type/context apply to the whole recurring series and are remembered (`kind_override`, `context_override`).
- **CAL-6** Imported events have **no alerts by default**. "Remind me" adds an alert plan as an **overlay** (applies to this event, or the whole series if the user picks "All").
- **CAL-7** If an event with an overlay **moves**, its alerts move with it (anchor = new start).
- **CAL-8** If an event with an overlay is **deleted** from the calendar, its alarms are cancelled, the digest notes it once (`DIG-2`), and the overlay is purged after 30 days (kept in case the event comes back).
- **CAL-9** **Duplicate suggestion:** when a manual reminder has a similar title (similarity ≥ 0.8) **and** a start time within ±30 min of an imported event, show a "This looks like it's on your calendar" banner on the manual reminder with **Merge** / **Keep both**. Merge = move the manual reminder's alert plan onto the event as an overlay, then delete the manual reminder. Never merge automatically.
- **CAL-10** Revoking calendar permission hides imported events; overlays are kept so they return if permission is granted again.

## 9b. Contacts birthdays & anniversaries (`CON`)

- **CON-1** Optional, off until the user opts in (onboarding calendar step or Settings → Calendars & contacts). Requires the contacts permission; all processing stays on the device.
- **CON-2** Reads only **birthday** and **anniversary** dates from contacts — no phone numbers, emails, or other fields are stored.
- **CON-3** Before importing, the user sees a review list ("12 birthdays, 2 anniversaries found"), all selected, with toggles per contact. **[Import]** creates reminders.
- **CON-4** Each import becomes a **real Occasion reminder** (unlike calendar events): title "{Name}'s birthday" / "{Name}'s anniversary", `date` timing, yearly, default Occasion alerts — fully editable and completable. Source stored as `contact { contact_id, field }`.
- **CON-5** Dates without a year (common in contacts) are fine — the occasion repeats yearly from the next occurrence. Feb 29 follows `REC-4`.
- **CON-6** **Re-scan** daily and on app open (when permission is granted):
  - New contact with a birthday → added only if "Auto-add new birthdays" is on (setting, default **on**); otherwise shown as a suggestion in the digest
  - Date changed in contacts → reminder updated, **unless the user edited that reminder's date**
  - Contact deleted → reminder kept; marked "Contact removed" on its detail screen
- **CON-7** **No duplicates with the calendar:** while contacts import is on, the device "Birthdays"/contacts calendar is excluded from calendar import (`CAL-4` rule 1 no longer applies to it).
- **CON-8** Revoking the permission stops re-scans; existing occasion reminders stay.

## 9c. Place reminders (`LOC`)

Reminders that ring when you **arrive at** or **leave** a place instead of at a time. They live on their own **Places** screen (S-19) and are created only there — the capture sheet's type control doesn't offer them (a parsed place phrase hands off to the Places form, `LOC-16`).

### Places
- **LOC-1** A **place** is a saved location: name, icon, color, latitude/longitude, address (as found by search, may be empty), and **radius**. Every place the user picks is saved so other reminders can reuse it; one place can have any number of reminders.
  - **Radius:** 100 m – 2 km on a slider, default **200 m** (feet/miles where the locale uses them: 330 ft – 1.2 mi). Below 100 m Android can't detect arrivals reliably.
  - **Icon** (12): Home · Work · Store · Gym · School · Food · Health · Parking · Travel · Worship · Heart · Pin (default). **Color** (8): blue · indigo · teal (default) · green · orange · pink · red · grey — from the design tokens, so they follow light/dark.
  - New places are named from search ("Trader Joe's") or the address; a dropped pin with no address is named "Pinned place". Names don't have to be unique.
- **LOC-2** **Editing a place** (move, rename, icon, color, radius) applies to all its reminders. **Deleting a place** asks first when it has reminders ("Delete Home and its 2 reminders?") and soft-deletes it with them (`DAT-1`, Undo).

### Place reminders
- **LOC-3** A **place reminder** has: title, place, **Arrive** and/or **Leave** (at least one on; default Arrive), **Active**, **Hours**, **Remind me**, context, notes/links/files (`ATT-*`). It has no time, alert plan, or nag. It is completable.
- **LOC-4** **Active** — which days it can fire:
  - **Any day** (default) — no date. Fires the next time the trigger happens in its hours; one occurrence, created when it fires.
  - **On a date** — one date only (`date` timing, no zone, `TIM-4`).
  - **Repeats** — a start date plus the normal repeat options (daily, weekdays, weekly on days, monthly, custom — `REC-1`…`REC-5`, `fixed` only) with an optional end (`REC-9`). Each active day is one occurrence.
- **LOC-5** **Hours** — **Any time** (default) or **Between** {from} and {to}, local time on the device (like `date` reminders, `TIM-4`). A range that ends at or before it starts runs past midnight and belongs to the day it starts ("10 PM – 2 AM" on Tue covers Tue 22:00 → Wed 02:00).
- **LOC-6** **Remind me** — **First time** (default): fires once per occurrence. **Every time**: fires on every matching arrive/leave of that occurrence, at most **once an hour** per reminder (absorbs GPS jitter at the edge of the circle).
- **LOC-7** **Firing:** a trigger fires a reminder only when **all** hold: it is Arrive/Leave as set · today is an active day (`LOC-4`) · now is inside its hours (`LOC-5`) · its occurrence is unresolved · it hasn't fired already (First time) or not within the last hour (Every time) · it isn't paused (`LOC-12`).
  - **Outside the hours is ignored** — no catch-up: arriving at 8:45 for a 9:00–5:00 reminder does nothing, even if you're still there at 9:00. It fires on the next arrival inside the hours. (User decision 2026-10-11.)
  - **Already there when saved:** creating or editing an Arrive reminder while inside its circle doesn't fire it; you have to arrive. A Leave reminder saved while inside fires when you leave.
- **LOC-8** **Occurrences & states** (reuses `OCC-*`):
  - Firing marks the occurrence **fired**. A fired occurrence behaves like a Task's (`OCC-1`): it stays unresolved until **Done** or **Skip**, shows under **Today** on Schedule, and becomes **Overdue** the next day (`OVD-1`, due = end of the day it fired). Done on an *Every time* occurrence stops further firing for it.
  - An occurrence of **On a date / Repeats** whose day ends **without firing** becomes `passed` silently — not overdue, not missed, not in the digest.
  - **Any day** never passes: it waits until it fires, then until Done. Done resolves the reminder (archived per `DAT-3`).
- **LOC-9** **Notification** (channel `reminders`): title = reminder title; body "Arrived at {place}" / "Left {place}". Buttons **In 1 hour** · **Next time** · **Done**:
  - **In 1 hour** — re-fires the same notification in 1 hour as a normal alarm (`NTF-4`), regardless of hours.
  - **Next time** — the occurrence goes back to waiting: it fires again on the next matching trigger (`LOC-7`), even in *First time* mode.
  - **Done** — as `NTF-9` (5 s Undo).
  - Late rule: if Android delivers the trigger more than **30 min** after it happened (phone asleep, location off), show it with "(late)"; beyond the late-alert cutoff (`PRF-6`) it is recorded as missed (`DIG-2`) and not shown.
- **LOC-10** **Where they appear:** the Places screen (S-19) lists every place reminder. Schedule shows only **fired, unresolved** ones (Today / Overdue). Day/Month views and the widget don't show place reminders (they have no time). Search and Completed include them. Context filters (Personal/Work) apply to them; type filters don't.
- **LOC-11** **"Remind me when I get there"** (Meeting and Event detail, own or calendar, S-30/S-31): opens the Places form (S-25) pre-filled — title empty with placeholder *What do you need there?* · **On a date** = the event's date · Hours = 1 hour before the start → the end (date-only events: Any time) · Arrive on · place = the event's location when it has one (looked up with search; the user confirms it in the picker), otherwise the picker opens empty. The new reminder shows "For: {event title} · {when}" linking back to the event. It does **not** follow the event if it moves *(linked prep reminders are v1.2)*.
- **LOC-12** **Pause:** any place reminder can be paused from its detail page or the Places list (it keeps its settings, never fires, shows faded). Resume restores it.

### Geofences (Dart plans, Kotlin executes)
- **LOC-13** Dart computes the **geofence set**: one geofence per place that has at least one unpaused, unresolved reminder active **today or within the next 14 days** (Any day always counts), with transitions = union of its reminders' Arrive/Leave. The payload carries each reminder's active dates in the 14-day window, hours, Remind me mode, last fire time and notification text. Kotlin registers the set (Play Services geofencing, no initial trigger, `LOC-7`) and on a trigger checks `LOC-7` itself and posts the notification — no Flutter on the firing path.
- **LOC-14** **Limit:** Android allows 100 geofences per app. Over 100 places, register the 100 **closest to the last known location**; the Places screen shows "Only the 100 nearest places are being watched." The set is rebuilt on the same events as `SCH-5`, plus when location access or location services change.
- **LOC-15** Android drops geofences after a reboot, app update, Play Services data clear, or when location is turned off; Kotlin re-registers them from `native.db` on each (like `BootReceiver`, §5 architecture).

### Capture
- **LOC-16** When the parser finds a place phrase (`PRS-43`), the capture sheet shows a suggestion card **"📍 Make this a place reminder at {place}?"**. Tapping it opens the Places form (S-25) with the title (place phrase removed), the place (a saved place if the name matches, otherwise the picker opens searching that name), Arrive/Leave, and **On a date** if the text had a date. Ignoring the card saves a normal reminder with the phrase kept in the title.

## 10. Permissions & degraded modes (`PRM`)

- **PRM-1** **Notifications denied:** reminders still save and appear in the list. A persistent banner explains alerts are off with a button to fix it. Undelivered alerts count as missed (`DIG-2`).
- **PRM-2** **Exact alarms denied:** inexact scheduling (`SCH-9`) and a banner: "Reminders may arrive up to 10 minutes late."
- **PRM-3** **Calendar denied:** calendar features are hidden; Settings offers to enable them.
- **PRM-4** **Battery optimization active** (aggressive OEMs): one-time guide during onboarding, then a dismissible tip in Settings. Never blocks the app.
- **PRM-5** Permission state is checked on every app open and before every scheduling run; a newly revoked permission switches behavior immediately.
- **PRM-6** The notification permission is requested the first time the user **saves a reminder that has alerts**, not at first launch.
- **PRM-7** **Send test reminder** (onboarding after permissions, and Settings → Reliability):
  1. Schedules a real alert **15 seconds** ahead through the normal scheduling path (exact alarm → notification), and tells the user they can lock the phone or leave the app.
  2. When the alert fires, it shows "Test reminder — it works! 🔔" and records the actual delay.
  3. When the user returns to the app: ✅ "Reminders are working" (delay ≤ 60 s) · ⚠️ "Arrived {n} s late" with the matching fix (exact alarm, battery) · ❌ not received after 2 minutes → troubleshooting steps (notifications, exact alarm, battery optimization, Do Not Disturb).
  4. Test reminders are never saved as reminders and never appear in lists or the digest.
- **PRM-8** Contacts permission is requested only when the user opts in to birthday import (`CON-1`), with an explanation first.
- **PRM-9** **Location** is requested only from the Places screen: precise "while using the app" the first time the user opens the place picker (to show where they are; the picker still works without it — search and dropped pins). Saving the **first** place reminder then shows the background explainer (S-09) → **"Allow all the time"** in the system settings (Android 11+ can't grant it from a dialog).
- **PRM-10** **No background location:** place reminders still save but can't fire. The Places screen shows a banner ("Place reminders need location access set to "Allow all the time".") and each reminder shows *Waiting for location access*. Settings → Reliability lists it with **[Fix]**. Same for **approximate location only** ("Turn on Precise location so arrivals are noticed") and **location services off** ("Location is off — place reminders are paused.").
- **PRM-11** Location is used only on the phone to watch the saved places; it is never stored as a history or sent anywhere. Place search and map tiles send the search text and the map area to Google (no reminder content) — stated in the privacy policy.

## 10b. App updates (`UPD`)

- **UPD-1** On app open and whenever the user comes back to the app (after onboarding), the app asks Google Play whether a newer version is available, using Play's In-App Updates in the **flexible** style. Only copies installed from Play can ask; if Play can't be reached or the copy wasn't installed from Play, nothing is shown.
- **UPD-2** **Newer version available:** a banner on the home views (G11) *A new version is available.* — **Update** · ✕. **Update** opens Play's own confirmation; the download then runs in the background while the app stays usable. ✕ hides the banner for that version only (by version code); a later version shows it again. Never a full screen or a pop-up, and never during onboarding.
- **UPD-3** **Update downloaded:** the banner changes to (G12) *Update downloaded — restart to finish.* — **Restart**. Restart lets Play install it and reopen the app. It stays until the update is installed (Play may also install it on its own while the app is in the background).
- **UPD-4** Play learns only the installed app version — nothing about reminders. Alarms survive the update: they are registered again when Android reports the app was replaced (`MY_PACKAGE_REPLACED`), as after a reboot.

## 11. Data lifecycle (`DAT`)

- **DAT-1** **Delete** is a soft delete (`deleted_at` set): hidden immediately, 5-second Undo snackbar, purged after 30 days. (Keeps v1.1 sync simple — deletions can be synced.)
- **DAT-2** Deleting a reminder cancels all its alarms and removes its notifications.
- **DAT-3** **Archive:** non-recurring reminders are archived 7 days after being resolved; recurring reminders when their series ends (`REC-9`). Archived items are found via search and a "Completed" filter, not in the main timeline.
- **DAT-4** Every record has `id` (UUID generated on device), `created_at`, `updated_at`, `device_id` — required for v1.1 sync *(v1.1+)*.
- **DAT-5** **Local backup:** export all data to a file and import it back. Import merges by `id`; on conflict, the newer `updated_at` wins.

### Bills (`BIL`)

- **BIL-1** **Bill** is the fifth type (completable). Color green, receipt icon. A bill is one of three kinds:
  - **Payment** (default) — something you pay: rent, a credit card, a utility bill. The action is **Paid**.
  - **Subscription** — charged automatically on a schedule; the reminder is a heads-up ("Spotify renews tomorrow · $11.99"). Repeats **monthly** unless the text or the user says otherwise. The action is **Got it** (that charge is acknowledged; the series continues). **Stop** ends the series ("I cancelled it").
  - **Free trial** — ends on a date, after which it starts charging. The reminder's date is **the day the trial ends**. Before then the user decides (`BIL-5`).
- **BIL-2** **Amount (optional):** a number and a currency (ISO 4217), stored in the currency's minor units. Default currency: the phone's region (en-US → USD). Shown in rows, the detail page, notifications and the widget ("$1,200.00"). Only bills have amounts.
- **BIL-3** **Defaults per kind:** alerts per `ALR-4`; a payment nags until done (2h) unless turned off; a subscription without a repeat gets `FREQ=MONTHLY` on its date; a free trial never repeats. The Bill row in Settings → Default alerts sets the payment plan; subscription and trial plans use the fixed defaults (editable per reminder).
- **BIL-4** **Notification buttons:** payment → **Tomorrow · Paid**; subscription → **Got it** · Open; free trial → **Tomorrow** · **Decide** (opens the reminder). Body: "{amount} · due {when}" / "Renews {when} · {amount}" / "Trial ends {when} · then {amount}".
- **BIL-5** **Free trial decision** (detail page, when the trial is unresolved): **Keep it** → choose *monthly* or *yearly*; the reminder becomes a Subscription repeating from the trial's end date with the same amount, its title loses the trial wording ("Netflix free trial ends" → "Netflix"), and the trial occurrence is marked done. **I cancelled** → the occurrence is done and the reminder never repeats (archived per `DAT-3`). Snooze/Tomorrow just postpone the question.
- **BIL-6** **Bills filter** on Schedule (chip next to Occasions). With it on, a summary card shows **"Due this month: {total}"** and **"{n} unpaid"** — the sum of unresolved payment and subscription occurrences from today to the end of the month, per currency (the default currency first; other currencies listed after it). Free trials count as $0.
- **BIL-7** Reminders created with the **Bill due** or **Free trial** templates before bills existed become Bills (payment / free trial) on upgrade. Others keep their type; the user can change it in the editor.

### Notes, links & files (`ATT`)

- **ATT-1** A reminder can carry **notes** (free text) and any number of **attachments**: web links and files. Attachments are stored with the reminder (name, address or file, type, size) and shown on the capture sheet, the editor and the detail page; rows with attachments show a 📎. Search matches attachment names (S-40).
- **ATT-2** **Links:** the user types or pastes an address (pre-filled from the clipboard when it holds one) and an optional title. "example.com" becomes "https://example.com"; only web (http/https), mail and phone links are accepted. An untitled link is named after its site ("example.com").
- **ATT-3** **Files:** picked with the system file picker and **copied into the app's private storage**, so they keep opening if the original moves or is deleted. Limit 50 MB per file. Files stay on the device: they are not in backups (DAT-5) — a restored reminder keeps the file's name but it won't open.
- **ATT-4** Tapping a link opens it in the browser (or mail/phone app); tapping a file opens it read-only in an app that can show it (system chooser). If nothing can open it, say so.
- **ATT-5** Web addresses inside notes are underlined and tappable.
- **ATT-6** Files picked on a sheet or editor that is then cancelled are deleted. Files removed from a saved reminder are kept on disk (a "this and future" split may still use them).

### Subtypes (`SUB`)

- **SUB-1** Some types have **subtypes** — a finer kind that changes the icon, the label and the Schedule home card, not the behavior (alerts, repeat and completion still follow the type):
  - **Occasion:** Birthday · Anniversary · Holiday · Memorial · *Other*
  - **Meeting:** Video call · In person · Phone call · *Other*
  - **Event:** Appointment · Travel · Social · *Other*
  - **Bill** keeps its own kinds (`BIL-1`); **Task** has none.
  *Other* = no subtype. A subtype only belongs to its type: changing the type clears it. The capture sheet and the editor show the choices under **Type** in the same segmented control as the bill kinds, scrolling sideways when the names don't fit (a hand-picked subtype locks, `CAP-11`); the detail page shows the subtype's name in place of the type's.
- **SUB-2** **Guessed** from the words within the chosen type (`PRS-40`): *birthday/bday* → Birthday; *anniversary* → Anniversary; holiday names (`PRS-39`) → Holiday; *death anniversary, passed away, memorial, remembrance, in memory* → Memorial; *phone, conference call, dial-in* → Phone call; *in person, office, coffee, lunch, visit* → In person; *zoom, meet, teams, video, webex, facetime, call with* → Video call; *appointment, dentist, doctor, haircut, check-up, vet…* → Appointment; *flight, trip, train, hotel, vacation…* → Travel; *dinner, drinks, party, concert, wedding, movie…* → Social. Templates set theirs (Birthday → Birthday, Appointment → Appointment, Night out → Social); Contacts imports are Birthday or Anniversary (`CON-4`); calendar events are guessed from their title.
- **SUB-3** On upgrade, existing Occasions, Meetings and Events get a guessed subtype (`SUB-2`); the user can change it in the editor.

---

## 12. User settings (`PRF`)

Every user-adjustable default the rules above depend on. **Onboarding** settings appear in one "Your schedule" step, pre-filled with defaults so the user can accept them with one tap. All settings remain editable in Settings.

| ID | Setting | Default | Options | Where | Used by |
|---|---|---|---|---|---|
| **PRF-1** | Default time zone | Device zone at first launch | Any IANA zone | Onboarding + Settings | `TIM-3`, `TIM-7` |
| **PRF-2** | Ask to switch default zone when traveling | On | On / Off | Settings | `TIM-8` |
| **PRF-3** | Day time (time for date-only items) | 09:00 | Any time | Onboarding + Settings | `TIM-10`, `ALR-2`, `CAP-1` |
| **PRF-4** | Nag hours | 08:00–22:00 | Any start/end | Onboarding + Settings | `ALR-11` |
| **PRF-5** | "Tomorrow" snooze time | Day time (09:00) | Day time / Same time as now | Onboarding + Settings | `NTF-4` |
| **PRF-6** | Late-alert cutoff | 2 hours | 30 min / 2 hours / 6 hours / Always | Settings | `SCH-7` |
| **PRF-7** | Digest time | 08:00 | Any time | Settings | `DIG-1` |
| **PRF-8** | Digest notification | On | On / Off | Settings | `DIG-3` |
| **PRF-9** | Default alert plan per type | Per `ALR-4` table | Any plan | Settings | `ALR-4` |
| **PRF-13** | Auto-add new birthdays from contacts | On | On / Off | Settings | `CON-6` |
| **PRF-12** | Completion sounds | On | On / Off (always silent when phone is on silent/vibrate) | Settings | design-direction §6 |
| **PRF-14** | Theme | Classic | Classic · Ocean · Autumn (free) · Christmas · Sakura · Medieval · Night Sky (Pro, THM-1) | Settings → Themes | `THM-*` |
| **PRF-15** | Falling effects | On | On / Off | Settings → Themes | `THM-4` |
| **PRF-16** | App icon matches theme | On | On / Off (then pick an icon) | Settings → App icon | `THM-8` |

- **PRF-10** Changing a setting affects **future** alerts only: the scheduler rebuilds (`SCH-5`); notifications already shown are not changed.
- **PRF-11** Skipping the onboarding step applies all defaults.

---

## 13. Pro & themes (`PRO`, `THM`)

D1 (2026-12-08/09). Pro Lifetime is a one-time purchase; everything in v1.0 stays free. Designs: `docs/design/themes/` (T01–T18).

**Pro**
- **PRO-1** Pro is one Google Play one-time product, `pro_lifetime`. It unlocks the Pro themes (THM-1), matching app icons (THM-8), every future Pro feature, and the supporter badge (PRO-8). No subscription, no ads.
- **PRO-2** **Ownership comes only from the Google Play purchase**, verified through RevenueCat (`architecture.md` §3): `pro_lifetime` grants the RevenueCat entitlement `pro`. When a purchase completes, RevenueCat acknowledges it with Play and the app stores a local Pro flag with the purchase month. At every app start the app asks RevenueCat for the user's purchases: if it answers without an active `pro` entitlement, the flag is cleared (PRO-7). If it can't be reached (offline, no Play services) and has no saved answer, the flag is kept as is.
- **PRO-3** **Pending payments** (e.g. cash at a store): the button shows *Payment pending*; Pro unlocks when Play reports the purchase as completed, on any later start.
- **PRO-4** **Restore purchase** asks Play again (through RevenueCat). Found → Pro unlocks and the thank-you sheet shows. Not found → message *No Pro purchase on this Google account.*
- **PRO-5** **Prices on the Get Pro button:** the current price is the Play price of `pro_lifetime` (buyer's currency). The crossed-out regular price is the Play price of `pro_lifetime_regular`, a product that is never sold; if it can't load, or equals the current price, nothing is crossed out. If no price loads, the button reads *Get Pro* and opens Play's purchase sheet, which shows the price.
- **PRO-6** **Spots left** (second line of the button): fetched from the ladder server when the Pro screen opens (`architecture.md` §10), timeout 3 s. Shown only when the server answers, `spotsLeft` > 0 and the price isn't yet the regular price. Never cached, never estimated. Refunded purchases still count as sold.
- **PRO-7** **Losing Pro** (refund or revoked purchase found per PRO-2): the theme returns to Classic, the app icon to Classic; nothing else changes and no data is touched.
- **PRO-8** **Supporter badge:** Pro owners see *Supporter since {month year}* on Settings home and the thank-you sheet. The month is the original purchase month of the `pro` entitlement.
- **PRO-9** **Calm selling:** the Pro screen opens only from the Themes screen, a Pro chip, the preview and Settings → Pro. **Right after the last onboarding step** (FL-1) the **Themes screen** (S-59) opens once, headed *Make it yours* with a **Done** button; Done or Back goes on to Schedule. It is shown only to people who finish onboarding on a version that has this rule (Replay intro doesn't show it again). The Pro screen never opens on its own: never at a later start, never as a pop-up, never in the middle of onboarding, in notifications or the widget.
- **PRO-10** License-tester (test) purchases unlock Pro in the app like real ones; the ladder server never counts them.

**Themes**
- **THM-1** Themes: the free themes **Classic** (the default), **Ocean** and **Autumn**, and the Pro themes **Christmas, Sakura, Medieval, Night Sky**. Free themes apply at once and need no preview. A bought theme is kept all year (seasonal themes too). The theme is a setting (PRF-14).
- **THM-2** Light and dark still follow the Appearance setting (System · Light · Dark), except **Night Sky, which is always dark**.
- **THM-3** A theme changes: colors (tokens: backgrounds, cards, text, separators, accent — across every screen, including dialogs, sheets and forms), the header scene and its edge on **Schedule, Day, Month, Places, reminder and event detail (S-30, S-31) and the full editor (S-22, a slim band behind the bar, no particles)**, falling particles, the bell's costume, the All clear screen, empty states, and (with THM-8) the app icon. Artwork appears only on those headers, All clear and empty states. On Day the scene sits behind the date header and day strip, which stay put while the hour grid scrolls; on Month it sits behind the month title and summary; on Places it is a band behind the sheet's *Nearby* title — **never over the map, the hour grid or the month grid**, which stay on plain card backgrounds. It **does not change:** reminder type colors and icons, notifications, the widget, the Quick Settings tile.
- **THM-4** **Particles** (snow, petals, stars, bubbles, leaves) draw behind the content on Schedule, Day, Month, the Places sheet (not the map) and the All clear screen. Ocean's bubbles rise slowly; Autumn's leaves drift down and turn. They're off when the phone's Reduce Motion is on or the *Falling effects* setting is off (PRF-15), and they pause while the app is in the background. Medieval has none.
- **THM-5** **Preview:** any Pro theme can be tried for **30 seconds** from the Themes screen, as often as the user likes. The whole app shows the theme; a bar at the bottom shows the countdown, **Get Pro** and ✕; the + button is hidden. The preview ends at 0 s, on ✕, or when the app goes to the background, and the app returns to the theme in use. Only when the time runs out does the *That was {theme}* sheet appear. A preview never changes the app icon or any setting.
- **THM-6** **Theme of the season** (top card of the Themes screen), by the phone's date: **Christmas** Dec 1 – Jan 6 · **Sakura** Mar 15 – Apr 30 · **Ocean** May 1 – Jun 14 · **Night Sky** Jun 15 – Aug 31 · **Autumn** Sep 1 – Nov 30 · other dates (Jan 7 – Mar 14): **Medieval**. A free season theme, or any theme with Pro → *Use it* (or *In use*); a Pro theme without Pro → *Preview for 30 seconds*.
- **THM-7** Choosing a Pro theme without Pro opens the Pro screen; a free theme, or any theme with Pro, applies at once with a short cross-fade (none with Reduce Motion).
- **THM-8** **App icon:** one icon per theme. Every icon starts from the Classic icon — the plain gold bell on the accent blue — with the theme's colors and one small touch (hat, petals, crown, stars, wave, leaf). *Match my theme* (PRF-16) switches the icon with the theme; when off, the user picks one. Classic, Ocean and Autumn icons are free; Pro theme icons need Pro. Changing the icon can move the home-screen shortcut on some launchers — the setting says so.
- **THM-9** **Ways into Themes** (all open the Themes screen, S-59, never the Pro screen directly): the **paintbrush** button in the home top bar (Schedule, Day, Month); **tapping the bell** in a view header (Schedule: between the greeting and the progress ring; Day: before the stat pills; Month: before the ‹ › buttons; Places: after *Nearby* — the bell gives a small ring first); and the **Try a theme** link on the All clear screen.

## Decision log

| Date | Rule(s) | Decision |
|---|---|---|
| 2026-12-10 | `UPD-1–4` | User asked for an in-app update prompt: Play In-App Updates, **flexible** style only (banner + background download + Restart), dismissible per version. No forced full-screen update. New library `com.google.android.play:app-update` (architecture.md §3). |
| 2026-12-10 | S-10 banners | Phone check: the banner under the top bar showed a color seam between the bar and the view. Home banners (notifications off, exact alarms, calendar, update) now float as a persistent toast at the bottom instead of pushing the view down; they stay until fixed or dismissed. |
| 2026-12-09 | D1 | User follow-up: the screen shown once after onboarding is the **Themes screen** (*Make it yours*, Done), not the Pro screen (PRO-9); the theme scene also appears on **reminder/event detail and the full editor** (THM-3). Designs T32–T35. |
| 2026-12-09 | D1 | User decisions on making themes easier to find: **THM-9** ways in (top-bar paintbrush, tap the bell, *Try a theme* on All clear); **PRO-9** now allows the Pro screen **once, right after onboarding** (*One more thing: make it yours*), new installs only; **two new free themes, Ocean and Autumn** (THM-1), with free matching icons (THM-8) and seasons (THM-6: Ocean May 1 – Jun 14, Autumn Sep 1 – Nov 30); **Day, Month and Places get the header scene and particles** (THM-3, THM-4), never over the map or grids. All app icons start from the user's chosen simple gold bell (`tool/app_icon/bell_glyph.dart`), which replaces the bell-mascot launcher icon; Android 12+ splash shows that bell ringing once. |
| 2026-12-09 | D1 | Specified Pro & themes: rules `PRO-1–10`, `THM-1–8`, settings `PRF-14–16`; screens S-59, S-70–S-73 and the Settings Pro row; flow FL-20; copy §8b. Season dates (THM-6), what a theme leaves unchanged (THM-3: type colors, notifications, widget) and "no pushy selling" (PRO-9) chosen by Claude to match D1 — change on request. Designs T01–T18 approved. |
| 2026-12-09 | D1 | User decision: purchases go through **RevenueCat** (`purchases_flutter`, replaces `in_app_purchase`) for purchase analytics now and the cloud-sync subscription later. PRO-2, PRO-4, PRO-8 reworded; RevenueCat receives purchase data and an anonymous app user ID (privacy policy updated); Play notifications reach both RevenueCat and the ladder server (`architecture.md` §10). |
| 2026-12-09 | D1 | User decision: the spots-left count comes from a small server (Play notifications → Cloud Run → Firestore) that counts real `pro_lifetime` sales and raises the Play price automatically when a step of 25 fills. Refunds don't give a spot back. The regular price shown crossed out comes from a never-sold product `pro_lifetime_regular`. Design in `architecture.md` §10. |
| 2026-12-08 | D1 | User decision: all four Pro themes launch together with Pro in early January 2027. The Pro screen's Get Pro button shows the regular price crossed out and the real number of spots left at the current price; the line is hidden when the real count isn't available. Draft designs in `docs/design/themes/` (10–18). |
| 2026-12-08 | D1 | User decision: monetization changes from "free for now" to a free app plus a **one-time Pro Lifetime** purchase at launch: all v1.0 features stay free forever; Pro gives 1–2 extras on day one, every future Pro feature and a supporter badge. Early-bird ladder $2.99 for buyers 1–25, +$1 every 25 buyers, $9.99 regular from buyer 176; tiers only, no deadline; real counts only. Cloud features become a separate subscription in v1.1. Details in `product-decisions.md` D1. Day-one Pro extras: themes Christmas, Sakura, Medieval and Night Sky (colors, header art, bell costume, particles, completion moment, empty states, app icon); 30-second free preview; seasonal themes kept all year once bought. Opt-in themes are an exception to DS10's calm default, which stays the free Classic look. |
| 2026-10-24 | S-10 (mockup 02) | User request: no ⚙ settings button on the home top bar; Settings stays in the drawer (as S-10 already lists). S-19 search pin: a draggable red teardrop pin, also dropped by a tap on the map (no long-press: it fired while holding the pin to drag it); the [+] button opens the picker from it, so there is no separate *Add a place here* button. |
| 2026-10-24 | S-19 (mockups 11, 15) | User request: the Places top bar drops the *Places* title pill and the 🔍 button for a **search field** that searches the map: saved places first, then Geocoder addresses; an address result offers **Add a place here**. App-wide search (S-40) stays on the home top bar. The mockups still show the old title pill. |
| 2026-10-24 | S-19, S-24, S-30 (architecture.md §3, DS17) | User request: the map moves from **Google Maps** to **MapLibre + OpenFreeMap** (OpenStreetMap data): free with no API key, billing account or usage cap, no logo on the map (only the ⓘ OpenStreetMap credit), and fully restyleable. Same DS17 look, pins and radius circles. Place search stays on Android's Geocoder; geofencing is unchanged. |
| 2026-10-12 | `DIG-1`, `DIG-3`, S-41, FL-15 | User request: the **Your day** card repeated the Schedule (overdue items, upcoming occasions). It now appears only for things the list can't show: "Still relevant?" items (`OVD-3`), missed alerts, events removed from the calendar, new contact birthdays. Its overdue section lists only the "Still relevant?" items; the Coming up section is gone. The 08:00 digest notification is unchanged. |
| 2026-10-11 | `LOC-1`–`LOC-16`, `PRM-9`–`PRM-11`, `PRS-43`, S-09, S-19, S-24, S-25, `VW-17` | User request: **place reminders** move from the cut list into v1.0. Their own **Places** screen (map with every place's pin and radius + list), not a sixth type — created only there. A reminder can ring on **arrive, leave, or both**; **Active**: any day / on a date / repeats; optional **hours**; **first time or every time**. Outside the hours a trigger is **ignored** (no catch-up at the start of the window). Places are saved with an **icon and color**. Shortcut **"Remind me when I get there"** on meetings and events. Quick capture suggests a place reminder for "when I get home" phrases. Map: Google Maps SDK (free on Android); search: Android's built-in geocoder (free) — Places autocomplete can replace it later. |
| 2026-10-09 | `PRS-8`, `PRS-37`, `PRS-41`, `PRS-42` (parser-test-set.md) | Device testing: capture missed "100$" and "15th day of oct". Amounts now read with the symbol before or after, "k" for thousands and more currency words; many more ways to write a date, a time and a repeat (spelled-out days, "the 15th of October", "half past 3", "eod", "tmrw", "mondays and thursdays"…). 37 new acceptance rows. |
| 2026-10-09 | `SUB-1`–`SUB-3`, `PRS-39`, `PRS-40`, `VW-15`, `VW-16`, DS16 | User request: **subtypes** for Occasion (birthday, anniversary, holiday, memorial), Meeting (video, in person, phone) and Event (appointment, travel, social); holidays are occasions. Schedule home cards (`VW-15`) now show the **next meeting within 7 days** (was: any timed item within 12 hours, so a meeting tomorrow never showed) and the next occasion within 30 days, each designed per subtype. Ticking a row plays a short completion animation before it leaves (`VW-16`). Month summary chips show an icon instead of the type's name, which was cut off. |
| 2026-10-09 | `BIL-1`–`BIL-7`, `ALR-4`, `TPL-1`/`TPL-3`, `PRS-29`, `PRS-37`, `PRS-38`, `CAP-13`, S-61 | User decision: a fifth type **Bill** (payment / subscription / free trial) with an **optional amount**; subscriptions and free trials live inside Bill; a free trial asks "Keep it / I cancelled" before it ends. Capture gets a separate **Ends** row (`CAP-13`). Widget defaults to **4×2** with the tall Add button from mockup 05. |
| 2026-10-08 | `ATT-1`–`ATT-6`, `PRS-13`, DS15 | User request after device testing: **links and files on reminders** move from the cut list into v1.0 (notes already existed; links in notes become tappable). Files are copied into app storage, not backed up. Parser: ranges written with "to / until / till / through" ("9pm to 10pm") — real-world miss, cases K9–K12. Design DS15: graphics on every screen (page heroes, picture pickers, icon rows). |
| 2026-10-05 | `TIM-2`–`TIM-9` | Time zones work like Google Calendar: each timed reminder has a zone; user-set default zone; per-reminder override; option to move upcoming reminders when the default changes. Date-only reminders have no zone. |
| 2026-10-05 | `ALR-11`, `PRF-4` | Nag hours are user-adjustable in onboarding; default 08:00–22:00. |
| 2026-10-05 | `NTF-4`, `PRF-5` | "Tomorrow" snooze time is user-adjustable in onboarding; default day time (09:00). |
| 2026-10-05 | `SCH-7`, `PRF-6` | Late-alert cutoff is a user setting; default 2 hours. |
| 2026-10-05 | `TIM-11`, `TIM-12` | Tasks can optionally have an end time; due time = end if set, else start. Date-only tasks are due at end of day. |
| 2026-10-06 | `REC-4`, parser I4 | A Feb 29 yearly reminder stores `BYMONTH=2;BYMONTHDAY=29` so leap years land on Feb 29 while other years show Feb 28. Recurrence engine is our own (architecture.md §3). |
| 2026-10-06 | `PRS-2` (parser-test-set.md) | `past_date_rolled` is flagged only for one-time reminders; repeating ones roll to next year silently. Matches the acceptance table (I2–I4, F11, F13 vs N1–N2). |
| 2026-10-08 | DS14 (design-direction.md), S-61 | Device review: more iOS-like type, motion and spacing (sliding selections, press feedback, iOS transitions, fixed heights with truncation). Widget: header with a round [+] instead of the tall Add column, which covered half the 2×2 widget. Today's Day view shows the digest as one line that expands (S-41), so the hour grid keeps its height. |
| 2026-10-08 | `VW-8`, `VW-10` (screens.md), DS12–DS13 | Built to the approved mockups (`docs/design/mockups/`): Month = type dots + one short label, tapping a day lists its items under the grid; All clear is a full screen; occasion stat is factual history, not a streak. |
| 2026-10-08 | `CAP-12`, `ALR-6`, R13 | Device testing: shared links go to notes even in short text (a TikTok link had become the title). `ALR-6` fallback only for stages already past at save time (Events/Meetings were alerting twice). R13: Android shows at most ~50 notifications per app at once — accepted; all alarms still fire. |
| 2026-10-06 | Stack (architecture.md) | **Flutter** selected over React Native by the animation bake-off (`spikes/animation-bakeoff.md`). Behavior rules unchanged; parser to be written in Dart. |
| 2026-10-05 | `TPL-*`, `CON-*`, `PRM-7`, `PRM-8` | From competitive scan: templates moved to v1.0; Contacts birthday/anniversary import; "Send test reminder" reliability check. Positioning leads with occasions + bills. |
| 2026-10-05 | `VW-*` (screens.md) | Google Calendar-style views added: Schedule, Day, Month in v1.0; 3 Day, Week, Year in v1.2. Reverses the earlier "no month-grid view" cut. |
| 2026-10-05 | `NTF-9`, `CAP-11`, `CAP-12` | Added from user flows: undo from notification, chip locking, long shared text. |
| 2026-10-05 | `CAP-*`, parser | Parser rules and acceptance cases defined in `parser-test-set.md` (PRS-1 – PRS-36). |
