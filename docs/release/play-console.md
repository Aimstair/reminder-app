# Play Console — closed test (v1.0.0)

Everything needed to publish the 14-day closed test. Work through it top to bottom.

## 0. Before uploading

- [ ] **Back up the upload key** — `C:\Users\Eric\.keys\reminder-app-upload.jks` + `reminder-app-upload.properties` (passwords). Put both in a password manager or encrypted drive. If they're lost, Play support can reset the upload key, but it takes days.
- [ ] **Privacy policy page** — upload `docs/release/privacy-policy.html` to https://aimstair.app/reminderapp/privacy

## 1. Build

```
flutter build appbundle --release --dart-define-from-file=config/release.json
```
Output: `build/app/outputs/bundle/release/app-release.aab`. `config/release.json` turns on crash reporting (Sentry).
**Every new bundle:** raise only the build number in `pubspec.yaml` first (`1.0.0+3` → `1.0.0+4`); Play rejects a repeated build number. The version name stays 1.0.0 until release.

## 2. Create the app

Play Console → *Create app*: name **Reminder App** · App · Free · accept declarations.

## 3. Store listing (*Grow users → Store presence → Main store listing*)

- **App icon (512×512):** `docs/release/play-icon-512.png`
- **Feature graphic (1024×500):** `docs/release/store-graphics/<lang>/feature-graphic.png` — one folder per listing language (`en-US`, `es-419`, … `tr-TR`). Source: `store-graphics/src/feature-graphic.html?lang=<code>`, copy in `src/i18n.js`
- **Phone screenshots:** upload `docs/release/store-graphics/<lang>/screenshots/01…06-screenshot.png` **in order** for each language; they form one continuous strip (see `<lang>/preview-all.png`). Source: `store-graphics/src/screenshots.html`, render commands at the top.
- **Short description (≤ 80):**
  > Reminder app & to-do list with alarms for bills, birthdays and places.
- **Full description:** (ASO: main keywords in the first lines, each feature says what it is in plain words)
  > Reminder App is a simple reminder app and to-do list with alarms that actually ring on time — for tasks, bills, birthdays and places. No account, no ads, and your reminders stay on your phone.
  >
  > ADD A REMINDER BY TYPING OR VOICE
  > Type a reminder the way you'd say it and the app sets the date, time and repeat for you:
  > • "Pay rent on the 1st every month"
  > • "Mom's birthday Oct 12"
  > • "Call the dentist tomorrow 9am"
  > • "Water the plants every other Saturday"
  > Or tap the mic and say it.
  >
  > ALARM REMINDERS THAT RING ON TIME
  > Reminders use exact alarms, so they ring at the right minute — even when your phone is asleep or has restarted. Mark done, snooze or reschedule right from the notification.
  >
  > RECURRING REMINDERS
  > Daily, weekly, monthly and yearly reminders, every other week, the last day of the month, or repeat after you complete a task.
  >
  > BIRTHDAY REMINDERS
  > Import birthdays and anniversaries from your contacts. Get a reminder a week before, the day before and on the day.
  >
  > BILL REMINDERS
  > Track bills and payment due dates with the amount. The notification shows what's due, with Paid and Snooze buttons.
  >
  > LOCATION REMINDERS
  > Location-based reminders ring when you arrive at or leave a place: "Buy milk when I get to the supermarket." They work even when the app is closed.
  >
  > CALENDAR AND PLANNER VIEWS
  > See your calendar events next to your reminders in Schedule, Day and Month views. Search all reminders and see what you've completed.
  >
  > WIDGET AND QUICK ADD
  > • Home screen widget with your next reminders
  > • Quick Settings tile to add a reminder in one tap
  > • Share text from any app to turn it into a reminder
  > • Light and dark mode
  >
  > PRIVATE REMINDER APP
  > No sign-up and no ads. Your reminders, places and contacts are stored only on your phone and never uploaded. Back up and restore with a file you keep.
  >
  > Reminder App works offline and is free. Use it as a daily planner, task reminder, to-do list, bill tracker, birthday reminder or location reminder — all in one app.

## 4. App content (*Policy and programs → App content*)

| Section | Answer |
|---|---|
| Privacy policy | `https://aimstair.app/reminderapp/privacy` |
| Ads | **No, my app does not contain ads** (no ad SDK in the build) |
| Advertising ID | **No** (the merged manifest has no `AD_ID` permission) |
| App access | All functionality available without special access (no login) |
| Content rating | Category *Utility, Productivity, Communication, or Other*; answer **No** to every content question (no user interaction, no sharing location with other users, no purchases, no web browsing) → Everyone / PEGI 3 / IARC 3+ |
| Target audience | Age groups **18 and over** only (or 13–15 + 16–17 + 18+). Never tick an under-13 group: that triggers the Families policy. *Could it unintentionally appeal to children?* **No** |
| News app | No |
| Government app | No |
| Financial features | **My app doesn't provide any financial features** (bills are reminders only; no payments) |
| Health | **My app does not have any health features** |
| Foreground service permissions | Not asked: the app declares no `FOREGROUND_SERVICE` permission |

### Store settings (*Grow users → Store presence → Store settings*)

- **App or game:** App · **Category:** Productivity
- **Tags (up to 5):** pick the closest of *Reminders*, *To-do list*, *Task management*, *Calendar*, *Productivity*
- **Contact email:** aimteralabs@gmail.com (shown publicly) · **Website:** https://aimstair.app (optional) · **Phone:** leave blank
- **External marketing:** leave on

### Data safety

Third-party SDKs count as your app. One SDK sends data: **Sentry** (scrubbed crash reports, a random installation ID). The map (MapLibre) downloads OpenStreetMap tiles from OpenFreeMap with no identifier or account, and place search uses Android's own Geocoder; neither is an SDK collecting user data.

**Data collection and security**
- Does your app collect or share any of the required user data types? **Yes**
- Is all of the user data collected by your app encrypted in transit? **Yes**
- Which account creation methods does your app support? **My app does not allow users to create an account**
- Data deletion: Do you provide a way for users to request that their data is deleted? **Yes** (by email; the deletion URL is optional without accounts, use the privacy policy URL)

**Data types**: tick only these:
- **App info and performance → Crash logs** (Sentry)
- **App info and performance → Diagnostics** (Sentry device/app context)
- **Device or other IDs** (Sentry installation ID)

Not collected (stay on the device): location, personal info, contacts, calendar, messages, photos, audio, files, financial info, health, web history, app activity.

**Data usage and handling** (same answers for all three types)
| Question | Answer |
|---|---|
| Collected or shared? | **Collected** only (sending to a service provider that processes it for you is not "sharing") |
| Processed ephemerally? | **No** |
| Required or optional? | **Required** (users can't turn it off) |
| Why collected? | **App functionality** + **Analytics** |

**Preview** should read: *No data shared with third parties* · *Data collected: App info and performance, Device or other IDs* · *Data is encrypted in transit* · *You can request that data be deleted*.

### Sensitive permissions

**Location: ACCESS_BACKGROUND_LOCATION** (needs review; allow 1–2+ weeks):
The form (as of 2026-10-24) also covers FINE and COARSE location:
- *App purpose* (427/500): "Reminder App is a personal reminder and to-do app. People type or say reminders in plain language ("pay rent on the 1st", "dentist Friday 2:30pm") and get dependable alarms for tasks, bills, meetings, birthdays and events. It also offers place reminders: the user saves a place, such as a supermarket or home, and is reminded when they arrive or leave. Reminders and places are stored only on the device; there are no accounts."
- *Location access* (450/500): "Place reminders: the user saves a place (e.g. a supermarket) and adds a reminder like "Buy milk" that rings when they arrive at or leave it. The app registers Android geofences only around places the user saved. Arrive/leave events happen while the app is closed, so background location is needed. The app does not track the user or keep a location history, and location never leaves the device. Users can pause or delete place reminders at any time."
- *Video* (about 30 s, **unlisted** YouTube link). It must show the prominent disclosure before the system prompt. Start with location set to *Don't allow* and no saved places:
  1. **Places** → **+** → Android prompt → *While using the app*.
  2. Search or tap a spot → **Use this place** → title "Buy milk", Arrive → **Save**.
  3. Stay on **"Ring when you get there"** (S-09) for 2–3 s → **Open settings** → *Allow all the time* → back: the reminder is active.
  4. Optional: close the app, arrive at the place (or use a mock-location app) → the notification rings.

**Exact alarms (SCHEDULE_EXACT_ALARM):** no declaration needed. The app asks the user in Android settings (only `USE_EXACT_ALARM` needs Play's alarm/calendar exemption).

**Contacts / Calendar:** no Play form; covered by the privacy policy and the in-app explanation before the request.

## 5. Closed test (*Test and release → Testing → Closed testing*)

1. *Create track* (or use **Alpha**) → *Testers*: create an email list, add at least **12 testers** (new personal developer accounts must have 12 testers **opted in for 14 days in a row** before applying for production).
2. *Create new release* → upload `app-release.aab` → release name `1.0.0 (1)` → notes:
   > First test build. Please try: adding reminders by typing, birthdays from contacts, a bill, a place reminder, and the home-screen widget. Send feedback from Settings → Backup & about → Send feedback.
3. *Countries:* pick your testers' countries → *Review release* → *Start rollout*.
4. Share the **opt-in link** with testers. They must open it, tap *Become a tester*, then install from Play. The 14 days count from opt-in.
5. Keep testers installed and opted in for the whole 14 days. Push fixes as new builds (raise the build number each time).
