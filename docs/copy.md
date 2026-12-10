# Copy & Notification Text — v1.0

Every word the user reads: notifications, onboarding, capture hints, empty states, dialogs, settings. For a reminder app, **notification wording is the product** — it's what people see most.

Related: [`behavior-spec.md`](behavior-spec.md) (`NTF-*` rules) · [`screens.md`](screens.md) (screen IDs) · [`design-direction.md`](design-direction.md) (bell mascot)

**String keys** (e.g. `notif.task.due`) are the IDs used in code. All strings go through the translation layer (D3) — no hard-coded text. `{placeholders}` are filled at runtime.

---

## 1. Voice & tone

| Principle | Do | Don't |
|---|---|---|
| **Brief** | "Pay rent · Today" | "This is a reminder that you need to pay rent today." |
| **Calm, never guilt-tripping** | "Still to do" | "You forgot!", "Overdue again!" |
| **Plain words** | "Done", "Snooze", "Skip" | "Complete", "Defer", "Dismiss occurrence" |
| **Specific** | "Mon, Oct 12" | "Soon" |
| **Playful only where the bell appears** | Onboarding, empty states, celebrations | Notifications, errors, settings |

**Word list** — use consistently:
- **reminder** (not item, entry, task — unless it's specifically a Task)
- **Done** · **Snooze** · **Skip** · **Reschedule** · **I'm prepared**
- **Overdue** (in the app) · **Still to do** (in notifications)
- **alerts** (the notifications a reminder sends) — not "pings" or "triggers"
- **Personal** / **Work**

**Bell mascot voice:** short, warm, a little cheeky — speaks only in onboarding, empty states, and celebrations. Never sarcastic about missed things.

### Date & time formatting
- 12h/24h follows the device; date order follows the locale (D3).
- **Relative first, absolute second:** "Tomorrow · 6:00 PM", "In 1 week · Mon, Oct 12".
- Relative labels: **Now** · **In {n} min** · **In {n} h** · **Today** · **Tomorrow** · **In {n} days** (2–6) · **In 1 week** · **In {n} weeks** · **In 1 month** / **In {n} months**.
- Absolute: same week → "Thu 3:00 PM" · this year → "Mon, Oct 12" · other year → "Mon, Oct 12, 2027".
- Different time zone (`TIM-6`): "6:00 PM (3:00 PM London)".

---

## 2. Notifications (S-60)

### Android notification channels
Users see these names in Android's notification settings.

| Channel | Name | Description | Importance |
|---|---|---|---|
| `reminders` | Reminders | Alerts for your reminders | High (sound + heads-up) |
| `nag` | Nagging reminders | Repeat alerts until you mark something done | High |
| `digest` | Daily digest | Your morning summary of overdue and upcoming items | Default |
| `system` | App status | Late alerts, time zone changes, reliability tips | Low |

### Alert notifications
Title is always the reminder title. Body = **stage label · when**. Buttons per `NTF-2`.

| Key | Situation | Body | Buttons |
|---|---|---|---|
| `notif.atTime` | Task / reminder at its time | Now · {time} *(date-only: "Today")* | Snooze 1h · Tomorrow · Done |
| `notif.before` | Any stage before the time | In {relative} · {absolute} — e.g. "In 1 week · Mon, Oct 12" | per type |
| `notif.meeting` | Meeting / Event before start | In {n} min · {time} — e.g. "In 10 min · 10:00 AM" | Snooze 5m · Open |
| `notif.startBy` | "Start by" stage (`ALR-5`) | Start today · due {absolute} | Snooze 1h · Tomorrow · Done |
| `notif.occasion.prep` | Occasion prep stage | In {relative} · {absolute} | Tomorrow · I'm prepared · Done |
| `notif.occasion.today` | Occasion day-of | Today | Snooze 1h · Done |
| `notif.nag` | Nag repeat (`ALR-9`) | Still to do · due {time or "since {day}"} | Snooze 1h · Tomorrow · Done |
| `notif.late` | Late alert (`SCH-7`) | {normal body} · was {time} | as normal |
| `notif.doneUndo` | 5 s after Done (`NTF-9`) | Title: "Done" · Body: {title} | Undo |
| `notif.preparedUndo` | 5 s after I'm prepared | Title: "Prepared" · Body: {title} | Undo |

**Examples**
> **Mom's birthday**
> In 1 week · Mon, Oct 12
> [Tomorrow] [I'm prepared] [Done]

> **Pay rent**
> Still to do · due today
> [Snooze 1h] [Tomorrow] [Done]

> **Client call**
> In 10 min · 10:00 AM
> [Snooze 5m] [Open]

**Bills (BIL-4):** payment "{amount} · due {when}" (no amount: "Due {when}") — buttons Tomorrow · **Paid** · subscription "Renews {when} · {amount}" — buttons **Got it** · Open · free trial "Trial ends {when} · then {amount}" (no amount: "Trial ends {when} · keep it or cancel?") — buttons Tomorrow · **Decide** (opens the reminder).

### Summary & system notifications
| Key | Title | Body | Buttons |
|---|---|---|---|
| `notif.group` | {n} reminders | {title1}, {title2}, and {n-2} more | — |
| `notif.lateGroup` (G5) | {n} reminders while your phone was off | Tap to see them | — |
| `notif.digest` (`DIG-3`) | Your day | {n} overdue · {n} missed · {n} coming up *(empty parts omitted)* | Open |
| `notif.travel` (`TIM-8`) | You're in {city} | Switch your default time zone? | Switch · Keep {old city} |

**Place reminders (`LOC-9`):** `notif.place.arrived` "Arrived at {place}" · `notif.place.left` "Left {place}" · late: "{normal body} · {time}" with "(late)" — buttons **In 1 hour** · **Next time** · **Done**.
> **Buy milk**
> Arrived at Trader Joe's
> [In 1 hour] [Next time] [Done]

**Button labels:** Done · Snooze 1h · Snooze 5m · Tomorrow · I'm prepared · Open · Undo · Switch · Keep {city} · In 1 hour · Next time

---

## 3. Onboarding (S-01 – S-07)

| Screen | Copy |
|---|---|
| **S-01 Welcome** | Title: **Never forget the things that matter.** · Sub: Birthdays, bills, meetings, errands — one place, gentle nudges. · Button: **Get started** |
| **S-01a Just type it** | Title: **Just type it.** · Sub: Write it like you'd say it. We'll handle the rest. · Demo text: *Mom's birthday Oct 12* · After demo: **Try your own** · Placeholder: *e.g. Pay rent on the 1st every month* · Buttons: **Save this** / **Next** · Bell (thinking): "Ooh, a birthday. Got it." |
| **S-01a illustration** | Floating example cards (mockup 01): *Mom's birthday* · In 1 week — *Pay rent* · Still to do — *Client call* · In 10 min — *Buy milk* · Tomorrow. Alerts chip under the input: *1 week · 1 day · on the day*. |
| **S-01b Nudges demo** | Title: **Nudged before it matters.** · Sub: Drag through the week. For big days, you get a heads-up early — not just on the day. · Hint under slider: *Drag me →* · After tapping I'm prepared in the mockup: "Prepared? We'll stop the early nudges." · Button: **Next** |
| **S-02 Your schedule** | Title: **Your schedule** · Sub: We picked sensible defaults. Change anything you like. · Rows: **Time zone** · **Date-only reminders at** — *For things without a time, like "pay rent on the 1st"* · **Repeat reminders between** — *We only nag you during these hours* · **"Tomorrow" means** — *Tomorrow at 9:00 AM / Same time tomorrow* · Buttons: **Looks good** / **Skip** |
| **S-03 Connect calendar** | Title: **See your calendar here too** · Sub: Your events show up next to your reminders. Read-only — we'll never change your calendar, and events won't ring unless you ask. · Buttons: **Connect calendar** / **Not now** |
| **S-04 Pick calendars** | Title: **Which calendars?** · Sub: You can change this anytime in Settings. · Button: **Done** |
| **S-08 Contact birthdays** | Title: **Never miss a birthday** · Sub: Add birthdays and anniversaries from your contacts. Only the dates are used — nothing leaves your phone. · Buttons: **Add birthdays** / **Not now** · Review: {n} birthdays, {n} anniversaries found · Button: **Import** · Bell (happy): "Party planning starts now." |
| **Test reminder** (`PRM-7`) | Prompt: **Want to make sure it works?** · Sub: We'll send a test reminder in 15 seconds. Lock your phone to try it for real. · Buttons: **Send test reminder** / **Skip** · Notification: *Test reminder* — *It works! 🔔* · Results: ✅ **Reminders are working** · ⚠️ **Arrived {n} seconds late** — {fix} · ❌ **The test didn't arrive** — Let's fix it: {steps} |
| **S-05 Notifications** | Title: **Let us ring the bell** · Sub: Allow notifications so your reminders reach you on time. · Button: **Continue** · Bell: rings |
| **S-06 Precise timing** | Title: **Right on time** · Sub: Allow "Alarms & reminders" so alerts arrive on the minute, not up to 10 minutes late. · Buttons: **Open settings** / **Not now** |
| **S-07 Reliability tip** | Title: **Keep reminders reliable** · Sub: Your {brand} phone may pause apps to save battery. One quick setting keeps your reminders on time. · Buttons: **Show me how** / **Later** |

---

## 4. Capture (S-20 – S-23)

**Input placeholder** — rotates through examples each time the sheet opens:
- *Call mom Sunday 6pm*
- *Pay rent on the 1st every month*
- *Mom's birthday Oct 12*
- *Dentist Friday 2:30pm*
- *Change AC filter every 3 months after done*

**Chip labels:** {title} · {date} · {time} · {zone} · Task / Meeting / Event / Occasion · Personal / Work · {repeat summary} · Alerts: {summary} · Nag every {interval}

**Repeat summaries:** Every day · Every weekday · Every {weekday} · Every 2 weeks · Every month on the {nth} · Last business day of the month · Every year · Every 3 months after done

**Alert summaries:** At time · {n} min before · 1 week, 1 day, on the day · No alerts

**Warning hints** (shown under a highlighted chip):
| Flag | Hint |
|---|---|
| `ambiguous_time` | Did you mean {time}? Tap to change. |
| `ambiguous_date` | That's {absolute}. Tap to change. |
| `past_date_rolled` | Moved to next year ({absolute}). |
| `time_in_past` | This time has already passed. |
| `title_missing` | Add a title |
| `date_missing` | When is it? |

**Templates** (`TPL-3`): Birthday · Bill due · Renewal · Free trial · Night out · Appointment
Placeholders: *Whose birthday? When?* · *Which bill? Due on the…* · *What renews? When?* · *Which trial?* · *Where and when?* · *What and when?*

**Buttons:** Save · More options · 🎤 (label: "Speak")
**Saved snackbar:** Saved · {when} — **Undo**
**Share sheet saved toast:** Reminder saved

---

**Capture sheet (mockup 03):** captions *Details* · *Type* · template tag "{name} template" + "Understood from your text" · line under the rows "First alert {when}" · Nag subtitle "Every 2 hours, 8 AM – 10 PM".

**Shared text (CAP-12):** under the input when links or long text went to notes — "Shared text and links saved in notes"

**Notes, links & files (ATT, S-20 / S-22 / S-30):** caption *Notes, links & files* · rows **Add note** · **Add link** · **Add file** · remove button "Remove".

**Bills (BIL, S-20 / S-22 / S-30):** type label *Bill* · kinds *Payment · Subscription · Free trial* · row *Amount* (empty: *Add*) · amount dialog *Amount* with *Currency* · actions **Paid** (payment), **Got it** / **I cancelled it** (subscription), **Keep it** / **I cancelled** (free trial; Keep it asks *How often will it charge?* → Every month / Every year).
Free trial detail line: "Your trial ends {when}, then it's {amount}. Keep it, or cancel before then." (without amount: "Your trial ends {when}. Keep it, or cancel before then.") · snackbars "Kept · now a subscription" · "Trial cancelled" · "Subscription ended".
Bills filter chip *Bills*; summary card *Due this month* {total} · "{n} unpaid" / "All paid" · empty: "Nothing due this month".
Template *Subscription* — placeholder *Which subscription? Renews on the…*; Free trial placeholder becomes *Which trial? Ends when?*

**Subtypes (SUB-1, S-20 / S-22):** Occasion *Birthday · Anniversary · Holiday · Memorial · Other* · Meeting *Video call · In person · Phone call · Other* · Event *Appointment · Travel · Social · Other*. Home meeting card (VW-15): label *Up next* / *Now*, pill *in 45 min* / *Now* / *Tomorrow* / weekday, button **Join** (video call with a link); footer = subtype name.
Add link dialog: title *Add link* · fields *Link* (hint *example.com*) and *Title (optional)* · buttons Cancel / Add. A link without a title shows its site ("example.com").
Files show their name and size ("240 KB", "1.2 MB"). Tapping a link opens the browser; tapping a file opens it in another app.

## 5. Home, views & lists (S-10 – S-18)

**Group headers:** Overdue · Today · Tomorrow · This week · Later · {Month Year}
**Day view:** All day · Overdue ({n})
**Month view:** +{n} more
**Drawer:** Schedule · Day · Month · Places · Types · Context · Calendars · Completed · Settings · Help & feedback

Calendars section is collapsed by default; when some are filtered out it shows "{count} hidden". Same-named calendars show their account underneath.
**Top bar:** Today · Search

**Schedule home (mockup 02):** filter chips *All · Personal · Work · Occasions · Events · Meetings* · ring "{done}/{total}" + "done" · card label "Up next" + pill "in 45 min" · occasion card "In 6 days" · section header extras "Nagging" (Overdue) and "{n} done" (Today) · row subline "Due yesterday" / "Due Sat" for overdue, nag chip "Every 2h", context chip "Work".

**Day view (mockup 06):** header stat pills *{n} items* and *{4h} busy* · all-day row label *All day* · chip *Overdue ({n})*.

**Month view (mockup 08):** summary chips *{n} occasions · {n} bills due · {n} meetings* · selected day panel: heading *Mon, Oct 12* + *{n} items*, type chip (*Bill* for bills), empty *Nothing on this day*.

### Empty states (with bell)
| ID | Where | Title | Sub | Button |
|---|---|---|---|---|
| G1 | No reminders yet | **Nothing to remember… yet** | What's on your mind? | Tap an example chip |
| G6 | Nothing today | **Nothing due today** | Enjoy the quiet. | — |
| G7 | No search results | **No matches for "{query}"** | — | Create "{query}" |
| G8 | Filter shows nothing | **No {filter} reminders** | — | Clear filters |
| — | Completed is empty | **Nothing done yet** | Finished reminders will show up here. | — |

### Banners
| ID | Text | Button |
|---|---|---|
| G2 | Notifications are off — you won't be reminded. | Turn on |
| G3 | Reminders may arrive up to 10 minutes late. | Fix |
| G4 | Calendar access was turned off. | Reconnect |
| G10 | Your phone may be delaying reminders. | Show me how |
| G11 | A new version is available. | Update · ✕ (`UPD-2`) |
| G12 | Update downloaded — restart to finish. | Restart (`UPD-3`) |

### Digest card (S-41)
- Title: **Your day** · Dismiss: **Dismiss**
- Sections: **Overdue** (only items overdue for a month, `OVD-3`) · **Missed while you were away** · **Removed from your calendar** · **New birthdays in your contacts**
- Old overdue (`OVD-3`): "Overdue for a month. Still relevant?" — **Keep** / **Skip**

---

## 5b. Places (S-19, S-24, S-25, S-09 — `LOC-*`)

**Entry points:** drawer item *Places* (count of waiting reminders) · view menu *Places*.

**Places screen (S-19):** search placeholder *Search places* (no results and offline reuse the S-24 and §9 texts) · filter chips *All · Active now · Paused* · sheet title *Nearby* + "{n} reminders" · place header distance "{distance}" (e.g. *0.2 mi*) · row subline "{Arrive · Leave · Arrive or leave} · {active}, {hours}" ("Arrive · Tue, 6 – 10 PM"; any day is left out: "Leave · Any time") · pill *Active* — active: *Any day* · *{date}* · {repeat summary}; hours: *Any time* · "{from} – {to}" · status *Active now* (green dot) · *Paused* · *Waiting for location access* · place menu *Edit place* · *Delete place* · count "{n} reminders".
Empty state (bell + pin): **No places yet** · Pin a place and get reminded when you arrive or leave. · **Add a place**
Banners: `PRM-10` *Place reminders need location set to "Allow all the time".* — **Fix** · *Turn on Precise location so arrivals are noticed.* — **Fix** · *Location is off — place reminders are paused.* — **Turn on** · `LOC-14` *Only the 100 nearest places are being watched.*
Delete dialog: **Delete {place}?** · "Its {n} reminders will be deleted too." · **Delete** / **Cancel** · snackbar "Deleted {place} — Undo".

**Place picker (S-24):** search placeholder *Search a place or address* · no results *No places found for "{query}"* · captions *Name* · *Icon* · *Color* · *Within* · default names *Pinned place* · buttons **Use this place** / **Save place** · chip *My location*.
Icon names (TalkBack): Home · Work · Store · Gym · School · Food · Health · Parking · Travel · Worship · Heart · Pin. Color names: Blue · Indigo · Teal · Green · Orange · Pink · Red · Grey.

**Place reminder form (S-25):** bar *New Place Reminder* / *Edit Place Reminder* · placeholder rotates *Buy milk* · *Take out the bins* · *Keys, wallet, phone?* (from an event: *What do you need there?*) · group captions *Place* · *Remind me when I* · *When* · rows **Arrive** · **Leave** · **Active** (*Any day · On a date · Repeats*) · **Date** · **Repeat** · **Ends** · **Hours** (*Any time* · *Between*) · **Remind me** (*First time · Every time*, hint under Every time: "At most once an hour") · **Paused** · link row "For: {event} · {when}" · empty place row *Choose a place*.
Summary line: "Rings when you {arrive at / leave / arrive at or leave} {place}{, active}{, hours}." — e.g. "Rings when you arrive at Trader Joe's, weekdays, 9 AM – 5 PM."
Validation: both switches off → "Turn on Arrive, Leave, or both." · no place → *Choose a place*.
Saved snackbar: "Saved · rings at {place}" — **Undo**

**Background location (S-09):** Title **Ring when you get there** · Sub: To notice when you arrive or leave, the app needs your location even when it's closed. Choose **Allow all the time** on the next screen. · Footnote: Your location stays on this phone. It's never stored or shared. · Buttons **Open settings** / **Not now**

**Capture suggestion (`LOC-16`):** card "📍 Make this a place reminder at {place}?" · button **Make it a place reminder** · dismiss ✕.

**Event shortcut (`LOC-11`):** row **Remind me when I get there**.

**Schedule (VW-17):** subline "Arrived at {place} · {time}" / "Left {place} · {time}".

**Reliability (S-57):** Location — *Always* / *Only while using the app* / *Off* · Precise location — On / Off — each with **Fix**.

## 6. Details, actions & dialogs

**Reminder detail buttons:** Done · I'm prepared · Reschedule · Skip · Edit · Delete
**Detail status card:** Pending · Overdue · Done · Skipped · Prepared · Passed · "Snoozed until {time}" (while a snooze is pending, even if the item is past due)

**Stat cards (detail, place detail, All clear):** a short value with a lowercase label right under it. Values are only numbers, times, amounts or distances; a state is shown as a symbol with its word as the label (✓ *done* · ⚠ *overdue* · 🕒 *open* · 💤 *snoozed* · 🎁 *prepared* · ⏭ *skipped* · ⌛ *over*), so nothing truncates. Amounts drop whole cents and go compact from 10,000 (*$1,200* · *₱12K*); times draw AM/PM smaller.
- Detail card 1: *{n} days to go* · *{n} days late* (overdue) · *{n} days ago* (past, not overdue) · today: the time + *today*, or **Today** + *all day*.
- Detail card 2: *{x}/{n} nudges sent* · bills: amount + *amount* · no alerts: 🔕 *no nudges*.
- Place detail card 1: ✓ *done* · {time} *rang* · ⏸ *paused* · ⚠ *no access* · ● **Active** *watching* · ⌛ *waiting*. Card 3: {distance} *from you*, or when the phone's location is unknown the trigger: *on arrival* · *on leaving* · *arrive or leave*.
**Calendar event detail:** "From {calendar name}" · **Remind me**
**Remind me picker:** 10 min before · 1 hour before · 1 day before · Custom…

**Detail (mockup 04):** back link = current view name · stat cards *{n} days to go* / *{n} days late* · *{x}/{n} nudges sent* · *{n} years done* (yearly) or *{n} times done* (DS13 — never "in a row") · card **Nudges** with **Change**, badges *Sent · Next · Day-of*, day-of note *rings even if prepared*, nag line *Then every 2 hours until done* · source card **From Contacts** + *Done in 2025, 2024* · buttons **I'm prepared** / **Done**, **Reschedule**, **Skip** or **Skip this year** (yearly).

**Reschedule sheet:** Later today · This evening · Tomorrow · Next week · Pick date & time

**Scope dialogs (S-34):**
| Situation | Title | Options |
|---|---|---|
| Edit recurring | Change which reminders? | This one · This and future |
| Delete recurring | Delete which reminders? | This one · All |
| Remind me on recurring event | Apply to which events? | This event · All events in series |

**Snackbars:** Done — Undo · Skipped — Undo · Deleted — Undo · Rescheduled to {when} — Undo

**Duplicate banner (`CAL-9`):** This looks like it's on your calendar. — **Merge** / **Keep both**

**Time zone dialogs (FL-16):**
- Title: **Change default time zone?** — Options: **Only new reminders** / **Also move upcoming reminders**
- Confirm: {n} upcoming reminders will keep their clock time in {zone}. — **Confirm** / **Cancel**

**Backup (FL-17):**
- Import summary: {n} reminders found · {n} newer than yours · {n} already here — **Import**
- Error: This file isn't a Reminder App backup.
- Success: Imported {n} reminders.

---

## 7. Completion & celebrations

| Moment | Copy |
|---|---|
| Standard completion | *(no text — animation, sound, and Undo snackbar "Done")* |
| Repeat after completion (FL-14) | Done · Next: {date} |
| Skip on repeat after completion | Skipped · Next: {date} |
| **All clear** (last of Today done) | **All clear!** · Nothing left for today. |
| Occasion done | Hope it's a great one! |
| First reminder ever completed | **Your first one!** · That's how it's done. |

**All clear screen (mockup 10, DS12):** back link *Today* · **All clear!** · *You finished everything for {weekday}.* · stat cards *completed* · *on time* · *missed alerts* · card **Today in review** + *{n} done*, late rows *{n} day(s) late* · card **Coming up**: *Tomorrow · {n} reminders* + first names/times, *{occasion} · in {n} days* + *Next nudge {date} · not prepared yet* + chip **Prepared** · button **Plan tomorrow** · share text *All clear — I finished {n} things today.*

---

## 8. Settings (S-50 – S-58)

| Setting | Label | Description |
|---|---|---|
| PRF-1 | Default time zone | New reminders use this time zone. |
| PRF-2 | Ask when I travel | Offer to switch time zones when you're somewhere new. |
| PRF-3 | Date-only reminders at | Alert time for reminders without a time. |
| PRF-4 | Nag hours | Repeat alerts only between these times. |
| PRF-5 | "Tomorrow" means | When "Tomorrow" on a notification brings it back. |
| PRF-6 | Late alerts | If your phone was off, still show alerts up to this late. |
| PRF-7 | Digest time | When your daily summary arrives. |
| PRF-8 | Digest notification | Get a notification when your digest is ready. |
| PRF-9 | Default alerts | Alerts new reminders start with, by type. |
| PRF-12 | Completion sounds | Play a sound when you complete a reminder. |
| VW-1 | Start in | Last used · Schedule · Day · Month |
| VW-6 | Show completed in calendar views | — |
| — | Theme | System · Light · Dark |

**Reliability screen (S-57):** Notifications — On / Off · Precise timing — On / Off · Battery optimization — Off / On (may delay reminders) — each with **Fix**.

**Page headers (DS15):** each settings page opens with its icon and one line —
Settings: "Private by design. Everything stays on this phone." · Your schedule: "When your day starts, when nagging stops, and what “tomorrow” means." · Time zone: "Reminders keep their local time, wherever you are." · Default alerts: "Alerts new reminders start with, by type." · Notifications: "Your daily summary, and alerts that arrive while the phone was off." · Calendars & contacts: "See calendar events next to your reminders, and never miss a birthday." · Views: "Choose how the app looks and where it opens." · Reliability: "Make sure reminders ring on time, even when the phone sleeps." · Backup: "Save your reminders to a file, or bring them back." · Completed: "{n} done" + "Everything you've finished, newest first." · Search (before typing): "Find any reminder by its name or notes."

**Backup & about (S-58)** also lists **Replay intro** (shows the onboarding again; settings and reminders are kept) and **Open-source licences** (standard licences page; required for Inter's OFL).

**Send feedback (S-58):** opens an email to aimteralabs@gmail.com. Subject: "Reminder App feedback ({version})" · Body: "Tell us what happened or what you'd like to see:" + blank lines + footer "App {version} · {device}". Never includes reminder content. No mail app: "No email app found. Write to us at {email}."

---

## 8b. Pro & themes (S-59, S-70 – S-73 — `PRO-*`, `THM-*`)

Pro copy is warm and plain. No urgency words (*hurry*, *last chance*, *only today*), no guilt, no fake numbers (PRO-6, PRO-9).

| Where | Text |
|---|---|
| Top-bar button (tooltip) | Themes |
| All clear link | **Try a theme** |
| Themes after onboarding (PRO-9) | **Make it yours** · Pick a look. You can change it anytime in Settings. · **Done** |
| Settings row (not Pro) | **Reminder App Pro** · Themes, icons and every future Pro feature |
| Settings row (Pro) | **Supporter since {month year}** |
| Themes title | **Themes** |
| Season card | THEME OF THE SEASON · **{Theme} is here** · button **Preview for 30 seconds** (Pro theme, no Pro) / **Use it** / **In use** |
| Grid | ALL THEMES · *Free* · chip **PRO** · dashed card *More themes every season* |
| Themes note | Ocean and Autumn are free. Pro themes are yours forever, including every new theme we add. Light and dark follow your phone. |
| Falling effects | **Falling effects** · Snow, petals, leaves, bubbles and stars behind your views. |
| Preview bar | **Previewing {theme}** · *Back to Classic in {n} s* · **Get Pro** |
| Preview ended | **That was {theme}** · Keep it with Pro, along with every other theme. One payment, yours forever. · **Get Pro · {price}** · **Back to Classic** |
| Pro screen | **Restore purchase** · **Make it yours** · Pay once. Pro is yours forever. |
| Benefits | **Pro themes** · Christmas, Sakura, Medieval, Night Sky… · **Matching app icons** · Your home screen dresses up too · **Every future Pro feature** · Included. No subscription, no ads, ever · **Support a small team** · And get a supporter badge in Settings |
| Early-bird card | **Early-bird price** · It goes up a little as more people join. You keep Pro forever at the price you paid. |
| Button | **Get Pro · ~~{regular}~~ {price}** · second line *{n} of 25 spots left at this price* (one spot: *1 of 25 spots left at this price*) · without prices **Get Pro** · pending **Payment pending** |
| Under the button | One-time purchase through Google Play |
| Thank you | **You're Pro. Thank you!** · Every theme is yours, today and every one we add. Pick one to start. · badge *Supporter since {month year}* · **Choose a theme** |
| Restore | Found → thank-you sheet · *No Pro purchase on this Google account.* |
| Errors | *Couldn't reach Google Play. Try again.* · *Google Play isn't available on this phone.* |
| App icon page | **App icon** · Pick the icon on your home screen. Each theme has a matching icon. · *More soon* · **Match my theme** · The icon changes when you change themes. On some phones the home screen shortcut moves to the app drawer when the icon changes. |
| Theme names | Classic · Ocean · Autumn · Christmas · Sakura · Medieval · Night Sky |

## 9. Errors

| Situation | Message |
|---|---|
| Voice not available | Voice input isn't available on this phone. |
| Didn't catch speech | Didn't catch that. Try again? |
| Save failed (storage) | Couldn't save. Please try again. |
| Calendar read failed | Couldn't load your calendar. Pull to retry. |
| Link not valid (ATT-2) | That doesn't look like a link. Check it and try again. |
| Link won't open (ATT-4) | Couldn't open this link. |
| No app for a file (ATT-4) | No app on this phone can open this file. |
| File too big (ATT-3) | Files can be up to 50 MB. |
| File copy failed (ATT-3) | Couldn't add this file. Please try again. |
| Place search offline (S-24) | Can't search without a connection. Drag the map to place the pin. |
| Event location not found (LOC-11) | Couldn't find "{location}". Search or drag the map. |
| Generic | Something went wrong. Please try again. |

Error messages never blame the user, never show codes, and always say what to do next.
