# Product Decisions

Decisions that shape scope, design, and specs. Change them deliberately — each lists what it affects.

| # | Decision | Value | Decided |
|---|---|---|---|
| D1 | Monetization | **Free app + lifetime Pro with early-bird price ladder** (was "Free for now", 2026-10-05) | 2026-12-08 |
| D2 | App name | **"Reminder App"** (working name) | 2026-10-05 |
| D3 | Launch market & language | **English, global** | 2026-10-05 |
| D4 | v1.0 success focus | **Reliability & retention** | 2026-10-05 |
| D5 | Market strategy | **Consumer launch first, enterprise later** | 2026-10-06 |

---

## D1 — Monetization: free app + lifetime Pro (early-bird ladder)

**Decided 2026-12-08** (replaces "free for now" from 2026-10-05).

**The offer at launch**
- **Every v1.0 feature stays free, forever.** Nothing that runs on the device for free today is ever moved behind Pro.
- **Pro Lifetime**: one-time in-app purchase (Google Play Billing, one product). Buyers get:
  - **Pro themes** on day one (decided 2026-12-08): **Christmas, Sakura, Medieval, Night Sky**. A theme is colors (light + dark), header art, a bell costume, gentle falling particles (off with Reduce Motion or a switch), a themed completion moment, themed empty states and a matching app icon. The reminder list stays on plain cards with the standard type colors. The default look (Classic) stays free and calm.
  - **Launch (decided 2026-12-08):** all four themes ship together with Pro in early January 2027 (Christmas is then the first theme of next December's season spotlight).
  - **Pro screen price display (decided 2026-12-08):** the Get Pro button shows the regular price crossed out next to the current price and the real number of spots left at the current price (e.g. *7 of 25 spots left at this price*). Never a made-up count: if the real count can't be loaded, the spots line is hidden. The count comes from a small server that counts real Play sales and raises the Play price automatically when a step of 25 fills; refunds don't give a spot back (decided 2026-12-09, `architecture.md` §10).
  - Free users can **preview a theme for 30 seconds** on their own reminders before buying.
  - Seasonal themes are **kept all year once bought**; the app spotlights the theme of the season. New themes ship through the year (Lunar New Year, Valentine's, Summer, Autumn, Halloween…) as Pro updates.
  - **every future Pro feature** as it ships (candidates from v1.2: 3-day/Week views, Year view, custom templates, more widget styles, statistics)
  - a supporter badge.
- **Not in Lifetime:** cloud features that cost money to run (sync, cloud backup, email, LLM parsing) — a separate subscription later (v1.1), with an early-subscriber locked-in price (Play keeps existing subscribers on their price).
- **No ads**, ever (store listing and privacy policy promise it).

**Early-bird price ladder** (US price; Play sets local prices)
- Buyers 1–25: **$2.99**, then **+$1 every 25 buyers**: 26–50 $3.99 · 51–75 $4.99 · 76–100 $5.99 · 101–125 $6.99 · 126–150 $7.99 · 151–175 $8.99 · **176+ $9.99 regular**.
- Tiers only, no deadline: the price rises when a tier sells out.
- The price is changed by hand in Play Console from the order count; the app shows Play's live price, so no app update is needed per tier.
- **Never fake scarcity:** the app and listing show a remaining count only when it is real (needs a server — not in v1.0). Tiers are announced on the website and social media.
- Every buyer keeps Pro at whatever price they paid.

**Implications**
- A Pro screen, purchase, restore and an on-device entitlement check come into v1.0; specs and mockups needed (screens, copy).
- **Keep the option open:** every cloud feature (sync, backup, email, LLM parsing) sits behind one `isFeatureEnabled(feature)` check so it can be gated later without refactoring.
- **Avoid future backlash:** if paid tiers are likely, label cloud features "Free during early access" from v1.1 onward. Never take away a feature that already runs on-device for free.
- **Control server costs** (from v1.1) without revenue: hard caps per user — LLM parses/day, emails/day — and an overall monthly budget alert.

**Revisit when:** the ladder reaches the regular price, before v1.1 ships (subscription for cloud costs), or at 1,000 active users.

## D2 — App name: "Reminder App" (working name)

**Implications**
- Used in specs, code, and internal builds.
- **A final name is needed before the Play Store listing (end of v1.0).** "Reminder App" is generic: hard to find in search, impossible to trademark, and likely to collide with existing listings.
- Code identifiers use a neutral package ID that won't need renaming. Play application ID: **`com.aimteralabs.reminderapp`** (2026-10-12, permanent); the Kotlin namespace stays `app.aimstair.reminder_app` (internal only).

**Revisit when:** before the closed beta (v1.0).

## D3 — English, global

**Implications**
- Parser supports English only, with both date orders:
  - Day/month order follows the device locale (`5/10` = 5 Oct in en-GB, May 10 in en-US)
  - Unambiguous forms always work regardless of locale: "Oct 5", "5 Oct", "October 5th", "2026-10-05"
- 12h vs 24h display follows the device setting; parser accepts both ("6pm", "18:00").
- Week start (Mon/Sun) follows the device locale.
- Business-day rules use Mon–Fri; **public holidays are not considered** in v1.
- All UI strings go through a translation layer from day one (no hard-coded strings), so adding languages later is cheap.

## D4 — Success focus: reliability & retention

**v1.0 metrics and targets**

| Metric | Target | How measured |
|---|---|---|
| Alert delivery (fired within 1 min of scheduled time) | ≥ 99.5% | On-device log of scheduled vs. fired time, reported in aggregate |
| Crash-free sessions | ≥ 99.5% | Crash reporting |
| Day-30 retention | Baseline in beta, then set target | Analytics |
| Reminders created per active user per week | Baseline in beta | Analytics |
| Median capture time (open capture → saved) | < 3 s | Analytics |
| Notification action rate (Done/Snooze from notification vs. ignored) | Baseline in beta | Analytics |

**Implications**
- Privacy-respecting analytics from v1.0: event counts and timings only, **never reminder content**.
- Reliability work (alarm spike, device matrix) takes priority over feature breadth when they conflict.

## D5 — Consumer launch first, enterprise later

The long-term goal is an enterprise-grade product, but v1–v3 launch to consumers (personal + professional individuals). Enterprise features come after the consumer product is proven (ROADMAP "v4 — Enterprise").

**Implications now (cheap to do early, expensive to retrofit):**
- **Design stays professional:** calm Things 3 style; the gamified direction (XP, streaks, levels) was explored and rejected because it doesn't fit enterprise buyers (`design-direction.md` DS10).
- **Data model is workspace-ready:** every synced record can later carry a `workspace_id` (personal workspace by default) — v1.1 sync design must not assume one user = one data set forever.
- **Backend choice (v1.1)** must support later: SSO (SAML/OIDC), organizations/teams, role-based access, audit logs, and regional data hosting. Pick a provider that offers these or can add them.
- **No content leaves the device in v1.0** — keeps the privacy story clean for future security reviews.
- **Web matters more for enterprise** (admin console, desktop use) — keep the v3 Flutter Web decision under review with that in mind.
- **Pricing (D1):** free for consumers for now; enterprise will be per-seat — keep `isFeatureEnabled()` gating so plans can be added without refactoring.

**Revisit when:** v2 ships, or earlier if a company asks to use it for a team.
