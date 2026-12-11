# Store listings: text to paste, and answers to the forms

Character counts were checked against each store's limit. Graphics are in
`store/` (Play icon and feature graphic) and `android/store/screenshots/`.

## Shared description (both stores, up to 4,000 characters)

```
Burnout Guard is a one-minute morning check-in for people with demanding jobs: doctors, nurses, lawyers, first responders and tech workers.

Each morning, answer five quick questions about your sleep, energy, mood, how your body feels, and whether yesterday had real downtime. Over time, Burnout Guard notices patterns in your own answers and offers one gentle nudge a day: a minute of slow breathing, a reminder to take a real lunch break, or a suggestion to plan time off.

WHAT YOU GET
• A one-minute morning check-in, with an optional reminder
• Trends across 7 and 30 days, and a calm weekly review
• A 7-day outlook from your own check-ins, with an honest range and a measure of how accurate it has been for you
• "What if" estimates: see how a real lunch break, more downtime, better sleep or a minute of breathing might shift your week, based on published research and your own days
• Short, plain-language articles on the physiology of stress, written by a physician
• Research you can check: every number links to the study it came from

PRIVATE BY DESIGN
• No account and no sign-up
• Your check-ins are stored only on your phone and left out of backups
• No ads, no analytics, no tracking
• Export or delete everything at any time

SUBSCRIPTION
Burnout Guard is $9.99 a month or $99 a year (US prices), with a 7-day free trial for new subscribers. Subscriptions renew automatically until cancelled in your App Store or Google Play account settings, at least 24 hours before the end of the current period.

Terms of Use: https://avgeropoulos.github.io/sp-ceb-llD3stroyer/terms.html
Privacy Policy: https://avgeropoulos.github.io/sp-ceb-llD3stroyer/privacy.html

Burnout Guard is not a medical device and does not diagnose, treat, cure, or prevent any medical condition. It offers general wellness education. Please consult a healthcare professional for medical advice, diagnosis, or treatment. If you are in crisis, call or text 988 in the US or your local emergency number.
```

The last paragraph contains the sentence Google Play requires for health apps
that are not medical devices. Keep it.

## Apple App Store Connect

| Field | Text |
| --- | --- |
| Name (30) | Burnout Guard |
| Subtitle (30) | Daily check-in for busy pros |
| Promotional text (170) | A one-minute morning check-in, one gentle nudge a day, and a 7-day outlook from your own answers. Private by design: your check-ins never leave your phone. |
| Keywords (100) | burnout,stress,wellness,check-in,doctor,nurse,lawyer,sleep,mood,breathing,recovery,resilience |
| Category | Health & Fitness (secondary: Lifestyle) |
| Support URL | https://avgeropoulos.github.io/sp-ceb-llD3stroyer/support.html |
| Marketing URL | https://avgeropoulos.github.io/sp-ceb-llD3stroyer/ |
| Privacy Policy URL | https://avgeropoulos.github.io/sp-ceb-llD3stroyer/privacy.html |

**App Privacy ("nutrition label"):** the app stores check-ins on the device and
sends nothing about the user to you, so the likely answer is **Data Not
Collected**. Feedback emails count as optional and user-initiated, which Apple
lets you leave out. Purchases are handled by Apple. Confirm this yourself
before submitting; you are the one attesting to it.

**Age rating:** answer the questionnaire honestly. The app mentions a crisis
line and gives general health information, so "Medical/Treatment Information:
Infrequent/Mild" applies. The Terms say users must be 18 or older.

**App Review notes (paste into "Notes"):**

```
Burnout Guard is a general wellness app (FDA general wellness category: stress and sleep management). It does not diagnose or treat any condition and makes no medical claims.

All data stays on the device; there is no account or login.

Subscription: monthly ($9.99) and yearly ($99) auto-renewing subscriptions in one group, each with a 7-day free introductory offer. The paywall appears after onboarding and one free check-in.

The 7-day "Outlook" appears once 14 daily check-ins exist (it projects the user's own data), so a fresh install shows a progress card on the Outlook tab instead. The What if screens, Sources, Library and Week in review are visible right away.

Research figures shown in the app link to their published sources (Settings > About > Sources).
```

**Subscription display names:** "Burnout Guard Monthly" and "Burnout Guard
Yearly". Description: "Full access to check-ins, trends, outlook, what-if
estimates and articles."

**Screenshots:** Apple needs 6.9-inch iPhone screenshots (1320 x 2868). These
have to come from the iOS app running in Xcode's simulator. Take them on a Mac
(Simulator > File > Save Screen), on the same screens as the Android set.

## Google Play Console

| Field | Text |
| --- | --- |
| App name (30) | Burnout Guard: Daily Check-in |
| Short description (80) | A one-minute morning check-in for people with demanding jobs. |
| Full description | the shared description above |
| App category | Health & Fitness |
| Email | your support email |
| Website | https://avgeropoulos.github.io/sp-ceb-llD3stroyer/ |
| Privacy policy | https://avgeropoulos.github.io/sp-ceb-llD3stroyer/privacy.html |
| App icon | `store/play-icon-512.png` |
| Feature graphic | `store/play-feature-graphic-1024x500.png` |
| Phone screenshots | `android/store/screenshots/*.png` (1080 x 1920) |

**Forms:**
- **Health apps declaration:** a wellness app, not a medical device.
- **Data safety:** see "Data safety" in `android/README.md`. It reflects what
  the code actually does, including what the Google Play libraries send.
- **Content rating:** fill in the IARC questionnaire honestly.
- **Target audience:** 18 and over.
- **Ads:** none.

**Subscription:** product id `burnout_guard_premium`, base plans `monthly` and
`yearly`, each with a 7-day free trial offer. Google doesn't allow subscription
benefits to mention the trial or price, so use benefits like "Daily check-in and
trends", "7-day outlook" and "Research-backed what-if estimates".

---

# Shiftbloom

A separate app in each store (its own listing, subscription and reviews), built from
the same code. Graphics: `store/nurse-play-icon-512.png`,
`store/nurse-play-feature-graphic-1024x500.png`, screenshots in
`android/store/screenshots/nurse/`. Every icon and feature graphic is drawn by
`python3 tools/make_icons.py`; change the shapes or colors there and run it again.

## Description (both stores)

```
Your answers never leave your phone. Shiftbloom is a one-minute check-in made for nurses, built to fit around any shift: days, evenings or nights.

Start with a free burnout snapshot. In about a minute, see where your answers sit compared with nurses across the US, what is weighing on you most, and where you could be in 12 weeks with a plan.

Whenever you wake up, answer a few quick questions about your sleep, energy, mood, how your body feels, and yesterday's shift: how long it was, whether you got a real meal break, and whether you stayed late. Over time, the app notices patterns in your own answers, like a run of night shifts, several 12-hour shifts in a week, or missed meal breaks, and offers one gentle nudge a day.

WHAT YOU GET
• A free burnout snapshot: where you stand compared with nurses across the US, and where you could be in 12 weeks
• Your 12-week plan, with guided breathing, muscle relaxation and body scans that get stronger as you need them
• A shift sleep planner: when to stop caffeine, wind down and sleep around every shift, with reminders, from published sleep research
• My shifts: enter your roster once to get a sleep plan and reminders for every shift, with a heads-up about long runs of nights and short gaps between shifts
• Three good things: a two-minute evening reflection studied in healthcare workers
• Hours and pay: hours, overtime and an estimate of your pay from your shifts, and "Should I pick up this shift?" showing the extra pay next to what it does to your work load
• License and certifications: RN license, BLS, ACLS and more in one place, with continuing education hours and reminders before they expire
• After a hard shift: a calm pause and next steps, free for everyone
• A one-minute check-in that works after any shift, with an optional reminder
• Nudges for daytime sleep after nights, recovery between long shifts, and a "remind me in 4 hours" break reminder
• Trends across 7 and 30 days, and a weekly review of shifts, nights and breaks
• A 7-day outlook from your own check-ins, with an honest range and a measure of how accurate it has been for you
• "What if" estimates: see how a real meal break, more downtime or better sleep might shift your week
• Short articles on night shifts, 12-hour shifts, breaks on shift and recovering between shifts, written by a physician
• Research you can check, including studies of nurse staffing and shift length: every number links to its source
• Unwind for a minute: three light games for a short break
• Your burnout map: see where your answers sit, built from a national survey of US nurses and published studies of staffing, shift length and breaks, with a plan that steps up from games and breathing to guided relaxation and talking with someone

IT'S NOT JUST YOU
Research links nurse burnout with staffing, long shifts and missed breaks. Shiftbloom helps you look after yourself, and is honest that individual habits are only part of the picture.

PRIVATE BY DESIGN
• Your answers never leave your phone. Your employer never sees them.
• No account, no sign-up, no cloud backups of your answers
• No ads, no analytics, no tracking
• Export or delete everything at any time
• Online only for research updates, app updates, purchases and ratings

PRICING
Shiftbloom is $3.99 a month or $24.99 a year (US prices), with a free trial for new subscribers. Subscriptions renew automatically until canceled in your App Store or Google Play account settings, at least 24 hours before the end of the current period.
Prefer to pay once? Shiftbloom Lifetime is a one-time purchase of $39.99 (US price). No subscription, nothing renews, and you can restore it on any phone signed in to the same Apple ID or Google account.

Terms of Use: https://avgeropoulos.github.io/sp-ceb-llD3stroyer/terms.html
Privacy Policy: https://avgeropoulos.github.io/sp-ceb-llD3stroyer/privacy.html

Shiftbloom is not a medical device and does not diagnose, treat, cure, or prevent any medical condition. It offers general wellness education. Please consult a healthcare professional for medical advice, diagnosis, or treatment. If you are in crisis, call or text 988 in the US or your local emergency number.
```

## Apple App Store Connect

| Field | Text |
| --- | --- |
| Name (30) | Shiftbloom: Nurse Burnout Care |
| Subtitle (30) | Calmer shifts, better sleep |
| Promotional text (170) | Free burnout snapshot: see where you stand next to US nurses and where you could be in 12 weeks. Plus sleep help for every shift. Your answers never leave your phone. |
| Keywords (100) | nurse,nursing,burnout,shift,night shift,12 hour,RN,stress,sleep,wellness,check-in,recovery |
| Bundle ID | com.burnoutguard.nurse |
| Subscriptions | com.burnoutguard.nurse.monthly ($3.99, keeps its 7-day free introductory offer), com.burnoutguard.nurse.yearly ($24.99, 14-day free introductory offer), one group |
| In-app purchase | com.burnoutguard.nurse.lifetime, non-consumable, $39.99, reference name "Lifetime", display name "Shiftbloom Lifetime", description "Full access for life, one payment." |
| Marketing URL | https://avgeropoulos.github.io/sp-ceb-llD3stroyer/nurse.html |
| Support, privacy | same as Burnout Guard |

**App Privacy ("nutrition label"): Data Not Collected.** This is true for
Shiftbloom as built (SB-03 in `docs/SHIFTBLOOM-TRUST.md`):
- Answers, check-ins, shifts, licenses and every other thing the user enters stay on
  the phone. Nothing is sent to us or anyone else.
- There is no "Share anonymous insights" setting, and the insights uploader is not
  compiled into the Shiftbloom target, so the app cannot send insights.
- The only network use: the signed research content download (GitHub Pages, no
  identifiers, cookies or query parameters), the App Store purchase and subscription
  check, and the App Store's own review prompt (`requestReview`). The iOS update check
  reads the version list inside the downloaded content, so it makes no extra request.
- Feedback emails are optional and user-initiated, which Apple lets you leave out.

Confirm this yourself before submitting, after the network audit in SB-03 (recorded in
`docs/RELEASING.md`); you are the one attesting to it.

Age rating and review notes: as for Burnout Guard. Add to the review notes:
"Shiftbloom is a separate edition of Burnout Guard for nurses, with shift questions,
nurse-specific research and articles. Answers never leave the device. There is no
account and no data sharing setting.

Purchases: two auto-renewing subscriptions in one group (Monthly and Yearly, each
with a free introductory offer) and one non-consumable, Lifetime
(com.burnoutguard.nurse.lifetime), which unlocks the same full access for good. The
paywall lists Yearly, Lifetime and Monthly with the App Store's prices. Restore
Purchases restores both subscriptions and Lifetime. The burnout snapshot and 'After a
hard shift' stay free for everyone."

Apple guideline 4.3 (spam) discourages near-duplicate apps. The nurse app has its own
audience, questions, nudges, research and articles. If review pushes back, the
alternative is to offer the nurse edition inside Burnout Guard instead (the code
supports both).

## Google Play Console

| Field | Text |
| --- | --- |
| App name (30) | Shiftbloom: Nurse Burnout Care |
| Short description (80) | Free burnout snapshot for nurses, a 12-week plan and sleep help for every shift. |
| Package | com.burnoutguard.nurse |
| Subscription | product `burnout_guard_premium`, base plans `monthly` ($3.99, 7-day free trial offer) and `yearly` ($24.99, 14-day free trial offer) (its own, in this app's listing) |
| In-app product | `shiftbloom_lifetime`, one-time, $39.99, name "Shiftbloom Lifetime" (the app acknowledges it and never consumes it) |
| Website | https://avgeropoulos.github.io/sp-ceb-llD3stroyer/nurse.html |

**Forms:**
- **Health apps declaration, content rating, target audience, ads:** as for Burnout
  Guard.
- **Data safety: no data collected, no data shared.** This is true for Shiftbloom as
  built (SB-03 in `docs/SHIFTBLOOM-TRUST.md`):
  - answers, check-ins, shifts, licenses and every other thing the user enters stay on
    the phone, and nothing is sent to us or anyone else;
  - Shiftbloom has no "Share anonymous insights" setting, and Android has no uploader;
  - "Encrypted in transit": not applicable, as no user data is sent;
  - "Way to request deletion": Settings > "Delete all my data" deletes everything on
    the phone.
- **The network calls that remain**, none of which carries user data:
  - the signed research content download from GitHub Pages, at most once a day, with no
    account, identifier, query parameters or cookies;
  - the Google Play in-app update check;
  - Google Play Billing (purchases and subscription status), whose library may send
    Google diagnostic information about itself;
  - the Google Play In-App Review prompt (Shiftbloom only; Burnout Guard has none).

  The last three are Google Play services. Check Google's current guidance on how to
  declare Play Billing and In-App Review when you fill in the form. The general notes
  in "Data safety" in `android/README.md` also apply, except that Shiftbloom has no
  insights switch.
- Confirm the answers against the network audit in SB-03 (recorded in
  `docs/RELEASING.md`) before submitting.

## Pricing test

There is no A/B test inside the app: Shiftbloom has no analytics and no servers, so it
cannot split people into groups or report what they bought. Compare the plans with the
stores' own numbers instead:

- Watch sales and proceeds per product (Monthly, Yearly, Lifetime) in App Store Connect
  (Sales and Trends, Subscriptions) and Play Console (Monetize > Financial reports and
  the subscription and in-app product pages) for 4 to 6 weeks before changing anything.
- Look at the mix as well as the total: if Lifetime mostly replaces Yearly, check that
  proceeds still went up, since one Lifetime ($39.99) is less than two years of Yearly
  ($49.98).
- On Android, Play Console's price experiments for in-app products can test the Lifetime
  price (for example $39.99 against $49.99) on a share of users. Apple has no equivalent
  for in-app purchases, so on iOS change one price at a time and compare periods.
- Change one thing at a time, and leave the trial length alone while a price is being
  tested.
