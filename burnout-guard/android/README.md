# Burnout Guard for Android

Burnout Guard is a calm, one-minute morning check-in for people in demanding
jobs: doctors, nurses, lawyers, first responders and tech workers. This folder
is the Android version. It does the same things as the iPhone app, with the
same words and colours.

Burnout Guard is general wellness education. It is not a medical device and
does not diagnose, treat, cure, or prevent any medical condition.

## What the app does

- **Morning check-in.** Five short screens: sleep, energy, mood, everyday body
  signals, and "Yesterday's recovery" (real downtime, plus an optional question
  about a real lunch break).
- **Today.** The day's one gentle nudge (a breathing exercise, a 12:30 lunch
  reminder, a suggestion to plan time off), a summary of this morning's answers,
  the check-in streak, and how many more check-ins until the Outlook appears.
- **Trends.** 7- and 30-day charts of strain, sleep, energy and mood, averages,
  and plain-language patterns.
- **Outlook.** Once there are 14 check-ins, a 7-day projection of the user's own
  strain with a likely range and how accurate it has been for them. Also the
  "What if" estimates (lunch break, downtime, sleep, breathing) and "Careers and
  burnout: what studies found".
- **Library.** "By the numbers" (published findings by topic) and short articles.
- **Sources.** Every number links to the paper or report it came from.
- **Breathing.** Six slow breaths (in for 4 seconds, out for 6). Finishing all six
  is noted in a private breathing log that the "What if" tool learns from.
- **Reminders.** A daily morning reminder at the user's chosen time, a one-off
  12:30 lunch reminder, an optional "Sunday week in review" at 18:00, and a
  reminder 5 days into a free trial.
- **Subscription.** $9.99 a month or $99 a year through Google Play, each with a
  7-day free trial. The very first check-in is free; after that the paywall
  shows until the user subscribes.
- **Privacy.** Everything is stored only on the phone and is left out of
  Android backups. No account, no analytics, no ads, no crash reporting. The
  user can export everything as a JSON file or delete it all.
- **Updates.** At most once a day the app downloads the public, signed content
  file (research findings, articles, the founder story, links, newest app
  versions) and uses it only if its signature checks out. Google Play's in-app
  update API offers new app versions with a banner on Today. Settings > About
  shows the content version and has "Check for updates" and "Check for app
  update".


## Widget, feedback and store screenshots

- **Home-screen widget.** Long-press the home screen, choose Widgets, and add
  "Burnout Guard" (2x1 or wider). Before today's check-in it shows "Good
  morning" and a **Check in** button that opens the app straight into the
  check-in. Afterwards it shows "Checked in today" and, from 2 mornings on,
  "N mornings in a row". It never shows scores, moods or nudges. It redraws when
  a check-in is saved, after "Delete all my data", and just after midnight.
  The code is in `app/src/main/java/com/burnoutguard/app/widget/` (Jetpack Glance).
- **Send feedback.** Settings > About > "Send feedback" opens the phone's email
  app with a message to `supportEmail` from the content file
  (`content/links.json`; it falls back to `teamsEmail`). The message holds only
  the app version, build number and Android version, nothing about the user or
  their check-ins. `support@example.com` is a placeholder: put the real address
  there. If the phone has no email app, the app shows the address instead.
- **Week in review.** The card at the top of Trends (the Sunday recap opens
  Trends) leads to "Your week in review": the last 7 days against the 7 before.
- **Google Play screenshots** are in `store/screenshots/` (1080 x 1920 PNG,
  light theme, made-up sample data): `1-today.png`, `2-outlook.png`,
  `3-what-if-lunch.png`, `4-trends.png`, `5-library.png`, `6-week-review.png`.
  They are drawn by `StoreScreenshotTest` every time the app tests run, so they
  follow the current screens. Upload them as phone screenshots on the main
  store listing in Play Console. (`store/widget-preview-light.png` and
  `-dark.png` show the widget as the widget picker does; they are not store
  screenshots.)
- **Release signing.** When the environment variables
  `BG_UPLOAD_KEYSTORE_FILE`, `BG_UPLOAD_KEYSTORE_PASSWORD`,
  `BG_UPLOAD_KEY_ALIAS` and `BG_UPLOAD_KEY_PASSWORD` are all set,
  `./gradlew :app:bundleRelease` signs
  `app/build/outputs/bundle/release/app-release.aab` with your upload key.
  Without them the release bundle is built unsigned, as before. Test builds keep
  using the committed test key.

## Test builds that update themselves

Every push builds a test version and publishes it on the GitHub release
"burnout-guard-android-test" (in the repository's Releases list). Install
`BurnoutGuard-test.apk` from there once. After that:

- When a newer test build is published, Today shows "Test build N is ready to
  install." Tap **Update**. The app downloads it, checks it, and opens Android's
  installer. Your check-ins and settings are kept.
- The first time, Android asks you to allow Burnout Guard to install apps. Turn
  the switch on, come back, and tap Update again.
- Settings > About shows the test build number and has "Check for app update".

This works because every test build is signed with the same test key
(`app/test-builds.keystore`, committed on purpose; it is not secret and must
never be used for Google Play). The Google Play version has none of this. It
updates through Google Play, as Google requires.

## Open and run it in Android Studio

1. Install Android Studio (the current stable version).
2. Choose **File > Open** and pick this `android` folder (not the folder above
   it). Wait for "Gradle sync" to finish; the first time takes several minutes.
3. Plug in an Android phone with USB debugging turned on, or create an emulator
   in **Device Manager** (pick one with the Play Store if you want to try
   subscriptions).
4. Choose the **app** configuration at the top and press the green Run button.

On a debug build, the paywall has a "Continue without subscribing (debug builds
only)" link so you can look around before Play Console is set up. It does not
exist in the release build.

Purchases only work in a build installed from Google Play (an internal testing
track is enough) by an account listed as a licence tester.

## Set up Google Play Console

### 1. The subscription

In **Monetize > Products > Subscriptions**, create one subscription:

| Setting | Value |
| --- | --- |
| Product ID | `burnout_guard_premium` (exactly this) |
| Base plan 1 | ID `monthly`, auto-renewing, billing period 1 month, price $9.99 |
| Base plan 2 | ID `yearly`, auto-renewing, billing period 1 year, price $99.00 |

For **each** base plan, add an offer:

- Eligibility: **New customer acquisition**, "Never had this subscription".
- One phase: **Free trial**, duration **7 days**.
- Any offer ID you like, for example `free-trial-monthly` and `free-trial-yearly`.

Activate both base plans and both offers. The app asks Google Play which offers
the user can still use, so people who already had a trial see "Subscribe"
instead of "Start 7-day free trial".

The package name is `com.burnoutguard.app`. If you register a different one,
change `applicationId` in `app/build.gradle.kts`.

### 2. Store listing

Put this sentence in the full description (both stores need it):

> Burnout Guard is not a medical device and does not diagnose, treat, cure, or prevent any medical condition.

Describe the app as general wellness education. Do not use words such as
"diagnose", "treat", "risk score" or "clinical" in the listing.

### 3. Health apps declaration

In **Policy > App content > Health apps**, declare the app. Choose the general
wellness / stress management category (not medical, not a medical device).
The app reminds users in several places to talk with a healthcare professional
for medical advice, which Google Play's health policy asks for.

### 4. Data safety form

These answers match what the app does today. If you add a server (for example
for anonymous insights), update them.

- **Does your app collect or share any of the required user data types?**
  No. The app sends no user data. Check-ins, nudges, the breathing log and
  settings are stored only on the phone and are never sent to you or anyone
  else.
- **Is all of the user data collected by your app encrypted in transit?**
  Not applicable (no user data is sent).
- **Do you provide a way for users to request that their data is deleted?**
  Yes: Settings > Privacy > "Delete all my data" deletes everything on the phone.
- Purchases are handled entirely by Google Play. The app never sees payment
  details.

Things to know when answering:

- **Content downloads.** The app itself has the INTERNET permission only to
  download one public file and its signature (`ContentConfig.URL` in `:core`)
  over HTTPS, at most once a day. The request carries no account, identifier,
  query parameters, cookies or check-in data; the server sees only what any
  HTTPS request shows (the IP address and Android's default User-Agent). If you
  host the file somewhere that keeps access logs, say so in your privacy policy.
- **Google Play.** Play Billing and Play's in-app update service talk to Google
  directly, as part of Google Play.
- The Play Billing library (version 9.1.0) brings Google's own
  `datatransport` component, which adds the INTERNET permission to the app and
  can send Google diagnostic information about the billing library itself.
  This is Google's SDK, not the app; the app's own code connects only to
  download the public content file described above. Check Google's current guidance on how to declare Play Billing in the
  Data safety form when you fill it in.
- The "Share anonymous insights" switch is off by default and currently sends
  nothing, because there is no server (`AppLinks.insightsEndpoint` is empty).

### 5. Content rating, target audience, privacy policy

Fill these in as usual. The privacy policy URL must be the real one (see below).

## Things only you can do

1. **Founder name and story.** `content/founder.json` (at the top of the
   project) has a placeholder name ("Dr. Founder Name") and story. Replace them
   there; both apps use that file.
2. **Physician review.** The articles in `content/articles.json` carry the
   founder's byline. The physician must read, correct and approve each one.
3. **Terms and Privacy pages.** The links come from the content file
   (`content/links.json` at the top of the project, built by
   `tools/build_content.py`) and point at example.com. Put the real URLs there.
   `AppLinks.kt` reads them from `ContentLibrary.current`.
4. **Teams email.** `teamsEmail` in the same file is a placeholder.
5. **Play Console.** The subscription, offers, declarations and forms above.
6. **Signing.** Create an upload key when you make your first release
   (**Build > Generate Signed App Bundle**) and keep it safe. To sign from the
   command line or CI, set the four `BG_UPLOAD_*` variables described under
   "Widget, feedback and store screenshots".
7. **Support email.** `supportEmail` in `content/links.json` is a placeholder.

## Run the tests

From this `android` folder:

```
./gradlew :core:test :app:testDebugUnitTest
```

Or in Android Studio, right-click `app/src/test` and choose **Run Tests**.
The app tests run on your computer (Robolectric); no phone is needed. They cover
the storage rules (one check-in and one nudge per day, the breathing log,
delete all, export), reminder times across daylight-saving changes, the lunch
reminder cut-off, the check-in screens, signed content downloads (with the TEST
key in `../evidence/golden/content`), the once-a-day check limit, and the
fallback update banner.

In-app updates can only be tried for real with a build installed from Google
Play (Play Console's internal app sharing or an internal testing track).

To check everything the way it was checked before handover:

```
./gradlew :core:test :app:testDebugUnitTest :app:assembleDebug :app:bundleRelease :app:lintDebug
```

## Where things are

| Path | What it is |
| --- | --- |
| `core/` | Shared logic: check-ins, trends, nudges, Outlook and What if engines, articles, evidence. Plain Kotlin, also mirrored in the iOS app. |
| `app/src/main/java/com/burnoutguard/app/data/` | The on-phone database (Room) and settings (DataStore). |
| `app/src/main/java/com/burnoutguard/app/reminders/` | Notifications and their schedule (WorkManager). |
| `app/src/main/java/com/burnoutguard/app/billing/` | Google Play subscriptions. |
| `app/src/main/java/com/burnoutguard/app/content/` | Signed content downloads (`ContentUpdater`) and the daily check (`ContentUpdateWorker`). |
| `app/src/main/java/com/burnoutguard/app/updates/` | Google Play in-app updates, with the content file's version info as a fallback. |
| `app/src/main/java/com/burnoutguard/app/ui/` | The screens (Jetpack Compose). |
| `app/src/main/java/com/burnoutguard/app/widget/` | The home-screen widget (Jetpack Glance) and its after-midnight redraw. |
| `store/screenshots/` | Google Play phone screenshots, drawn by `StoreScreenshotTest`. |
| `app/src/main/res/values/strings.xml` | Every piece of text shown in the app. |
| `app/schemas/` | Database schema history. Keep these files; they are needed for future updates. |
