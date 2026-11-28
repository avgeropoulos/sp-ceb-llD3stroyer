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
- **Library.** Eight short articles on stress physiology with a physician byline.
- **Privacy.** Check-ins live in one file on the phone, encrypted while the
  phone is locked and excluded from iCloud backup. No account. The user can
  export or delete everything. Anonymous weekly summaries are opt-in and off by
  default.
- **Subscription.** $9.99 a month or $99 a year, 7-day free trial (StoreKit 2).
- **Onboarding.** Welcome, the founder story in 2 screens, privacy, reminder time.

## Before you ship: things only you can do

1. **Founder details.** `Sources/BurnoutGuardCore/FounderProfile.swift` holds a
   placeholder name ("Dr. Founder Name") and a placeholder founder story.
   Replace both with the real ones.
2. **Article review.** The articles in `Sources/BurnoutGuardCore/Articles.swift`
   are drafts. The physician whose name goes on them needs to read, correct and
   approve each one.
3. **Terms and privacy links.** `App/AppLinks.swift` points at example.com.
   Apple requires real pages for a subscription app.
4. **App Store Connect.** Create the two subscriptions with these exact IDs, in
   one subscription group, each with a 1-week free introductory offer:
   `com.burnoutguard.app.monthly` ($9.99) and `com.burnoutguard.app.yearly` ($99).
   Change the bundle ID `com.burnoutguard.app` if you register a different one.
5. **Anonymous insights server.** There is no server yet, so nothing is ever
   uploaded, even for users who opt in. To switch it on, set
   `insightsEndpoint` in `App/AppLinks.swift` to a URL that accepts the JSON
   shown on the app's "What would be shared" screen.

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
