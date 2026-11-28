# Burnout Guard

A daily wellness check-in app for people in high-pressure jobs: doctors, nurses,
lawyers, first responders, tech workers. iOS, SwiftUI, iOS 17 or later.

Burnout Guard is general wellness education. It gives no medical advice, makes
no diagnosis, and has no symptom checker.

## What it does

- **Morning check-in.** Five questions: sleep, energy, mood, everyday body
  signals, and whether yesterday included real downtime.
- **Trends.** Rolling 7- and 30-day windows over the user's own answers.
  It looks for 3 or more poor-sleep nights in a row, strain that keeps rising
  across the week, fewer recovery days, a week heavier than the past month,
  low-energy streaks, and a low-mood week.
- **One nudge a day.** A breathing exercise, a lunch-break reminder, a
  suggestion to plan time off, and similar. The wording is non-diagnostic, and
  a test checks that.
- **Outlook.** Once there are 14 check-ins, a 7-day projection of the user's own
  strain with a likely range, days that may be heavier than usual, and how
  accurate it has been for that user (tested on their own past days).
- **What if.** Estimates for a real lunch break, more downtime, better sleep and
  a minute of slow breathing. Lunch and breathing start from published research
  and are sharpened by the user's own check-ins; downtime and sleep come from
  the user's own pattern. Every estimate shows a range and says it is not proof
  of cause.
- **Careers and burnout.** What published studies found about burnout and cutting
  hours, leaving a job or profession, and early exit from work. Group findings
  only: the app never estimates anyone's personal chance of leaving or retiring.
- **Library.** "By the numbers" (sourced findings by topic) and eight short
  articles on stress physiology with a physician byline.
- **Sources.** Every number links to its paper or report, read and checked on
  2026-11-28.
- **Privacy.** Check-ins live in one file on the phone, encrypted while the
  phone is locked and excluded from iCloud backup. No account. The user can
  export or delete everything. Anonymous weekly summaries are opt-in and off by
  default.
- **Subscription.** $9.99 a month or $99 a year, 7-day free trial (StoreKit 2).
- **Onboarding.** Welcome, the founder story in 2 screens, privacy, reminder time.

## Before you ship: things only you can do

1. **Founder details.** `content/founder.json` holds a
   placeholder name ("Dr. Founder Name") and a placeholder founder story.
   Replace both with the real ones.
2. **Article review.** The articles in `content/articles.json`
   are drafts. The physician whose name goes on them needs to read, correct and
   approve each one.
3. **Terms and privacy links.** `content/links.json` points at example.com.
   Apple requires real pages for a subscription app.
4. **App Store Connect.** Create the two subscriptions with these exact IDs, in
   one subscription group, each with a 1-week free introductory offer:
   `com.burnoutguard.app.monthly` ($9.99) and `com.burnoutguard.app.yearly` ($99).
   Change the bundle ID `com.burnoutguard.app` if you register a different one.
5. **Team plans email.** `teamsEmail` in `content/links.json` is a placeholder.
6. **Anonymous insights server.** There is no server yet, so nothing is ever
   uploaded, even for users who opt in. To switch it on, set
   `insightsEndpoint` in `App/AppLinks.swift` to a URL that accepts the JSON
   shown on the app's "What would be shared" screen.

## Updating without a store release

Research, articles, the founder's story, links and the "new version" message
can be updated without shipping a new app. See `docs/CONTENT-UPDATES.md` for the
one-time setup (a signing key secret and GitHub Pages) and how to publish.

## Where the numbers come from

- `evidence/evidence.json` lists every published finding the app can show, with
  its citation, who was studied, the type of study, and whether the study can
  support cause-and-effect wording. Run `python3 tools/build_content.py --bump`
  after editing it; that rebuilds the content file both apps carry and refuses
  wording that overclaims.
- `docs/ENGINES.md` is the exact math for the Outlook and What if.
  `tools/reference_engines.py` implements it, and
  `evidence/golden/engine_cases.json` holds its answers. The iOS and Android
  tests must match those answers to within one billionth.

## Store requirements found while checking the rules (November 2026)

- Google Play requires this sentence in the store description of a health app
  that is not a medical device: "not a medical device and does not diagnose,
  treat, cure, or prevent any medical condition", plus a reminder to consult a
  healthcare professional. Both are now in the app's disclaimer; put the
  sentence in both store descriptions too.
- Google Play requires the Health apps declaration in Play Console.
- Apple 3.1.2: paid features may not depend on checking in a number of times, so
  the app says the Outlook "appears once there are enough check-ins" and never
  calls it locked.
- FDA's general wellness guidance (January 6, 2026) covers stress and sleep
  management and allows "values, ranges, trends, baselines". Keep wording free
  of disease names, "abnormal" and clinical thresholds.

## Running it

Needs a Mac with Xcode 16 or later.

1. Open `BurnoutGuard.xcodeproj`.
2. Pick an iPhone simulator and press Run.
3. On the subscription screen, purchases use the local test catalog in
   `Config/Products.storekit`, so no real money moves. If the plans don't load,
   choose Product > Scheme > Edit Scheme > Run > Options and set StoreKit
   Configuration to `Products.storekit`. Debug builds also show a
   "Continue without subscribing" link.

## Layout

| Path | What is in it |
| --- | --- |
| `Sources/BurnoutGuardCore/` | Models, trend analysis, nudge selection, on-device storage, articles. Plain Swift, no UI. |
| `Tests/BurnoutGuardCoreTests/` | Unit tests for all of the above. |
| `App/` | The SwiftUI app: screens, subscriptions, reminders. |
| `Config/Products.storekit` | Local subscription catalog for testing. |

The trend thresholds are together at the top of `TrendAnalyzer.swift`.

## Tests

```
swift test
```

runs the core tests on any machine with Swift (no Xcode needed). CI runs them on
every push, and also builds the app on a Mac.
