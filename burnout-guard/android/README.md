# Burnout Guard for Android

Burnout Guard is a calm, one-minute morning check-in for people in demanding
jobs: doctors, nurses, lawyers, first responders and tech workers. This folder
is the Android version. It does the same things as the iPhone app, with the
same words and colours.

Burnout Guard is general wellness education. It is not a medical device and
does not diagnose, treat, cure, or prevent any medical condition.

## Two apps from one codebase

This folder builds two separate apps (Android "product flavors", dimension
`edition`). Everything is shared except what `docs/PRODUCT-nurse.md` lists.

| | Burnout Guard | Nurse Burnout Guard |
| --- | --- | --- |
| Flavor | `general` | `nurse` |
| Application id (Play package name) | `com.burnoutguard.app` | `com.burnoutguard.nurse` |
| Name on screen | Burnout Guard | Nurse Burnout Guard |
| Launcher icon | cream shield with a heartbeat-to-calm line, teal gradient | cream heart with the same line, berry-to-apricot gradient (both from `tools/make_icons.py`) |
| Check-in | five steps | six steps (adds "Yesterday's shift") |
| Content file | `content.json` | `content-nurse.json`, and its own update address |
| Test builds release | `burnout-guard-android-test` | `nurse-burnout-guard-android-test` |

The two can be installed side by side on one phone; they keep separate data.

How it works: `BuildConfig.EDITION` (set per flavor in `app/build.gradle.kts`)
is copied into `Edition.current` as the very first thing when the app process
starts (`BurnoutGuardApplication`), before anything reads the content. That one
switch picks the built-in content, the content update address and the nudge
wording in `:core`. The app layer then shows the nurse screens where
`AppEdition.isNurse` is true. Strings that contain the app's name are flavor
resources in `app/src/nurse/res/values/strings.xml` (they replace the ones in
`src/main`); the nurse launcher icon and widget preview are in `app/src/nurse/res`
too. Nurse wording that is not about the name sits in `src/main` with a `_nurse`
suffix.

## What the app does

- **Morning check-in.** Five short screens: sleep, energy, mood, everyday body
  signals, and "Yesterday's recovery" (real downtime, plus an optional question
  about a real lunch break). Nurse Burnout Guard has six: the same first four,
  then "Yesterday's shift" (day off, day, evening or night shift; if a shift was
  worked, optional questions on its length, a real meal break and staying late),
  then "Yesterday's recovery" with only the downtime question.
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
  7-day free trial (Nurse Burnout Guard: $6.99 a month or $59.99 a year). The
  very first check-in is free; after that the paywall shows until the user
  subscribes. Under the yearly plan, Burnout Guard says "About two months
  free"; Nurse Burnout Guard says "Save {p}%", worked out from the two Google
  Play prices (in micros, rounded half away from zero; 28% at US prices, and
  28% before the prices load).
- **Unwind (Nurse Burnout Guard only).** A card on Today, "Unwind for a
  minute", opens three light full-screen games: Bubble pop (a 60-second round),
  Calm match (six pairs) and Breathing garden (six slow held breaths; finishing
  it is noted in the breathing log, like the breathing exercise). No scores are
  kept. With "Remove animations" on, bubbles sit still and cards and the
  breathing circle don't animate. The screens are in
  `app/src/main/java/com/burnoutguard/app/ui/screens/UnwindScreens.kt`; the
  rules are in `:core` (`Games.kt`).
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
- **Next shift widget (Nurse Burnout Guard only, docs/NURSE-MONTH.md part 2).**
  A 2x2 widget on the Sleep tint: "Next shift", then "Night, Tue 7:00 PM", "Sleep
  8:00 AM to 3:00 PM" and "Last caffeine 2:00 AM" for the next scheduled shift
  in My shifts (the planner's times with its commute), or "Add your shifts" with
  no shift ahead or without access (the app saves the last known access for it).
  Tapping it opens the Sleep tab. It redraws when the roster or the commute
  changes, a minute after the next shift starts and at least every 6 hours
  (`WidgetRefreshWorker`, work name `widget-next-shift`). Only
  `app/src/nurse/AndroidManifest.xml` declares it, so Burnout Guard never offers
  it; the nurse app keeps the check-in widget as well.
- **Your month (Nurse Burnout Guard only, docs/NURSE-MONTH.md part 1).** A card
  at the top of Insights, above Trends | Outlook: the month so far against last
  month, from `MonthRecap` in `:core` (the same rules and tests as the iOS app).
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
  store listing in Play Console. Nurse Burnout Guard's are in
  `store/screenshots/nurse/` (nurse sample data with shift answers, for the
  layout in docs/NURSE-NAV.md): `1-today.png`, `2-my-plan.png`, `3-sleep.png`,
  `4-insights.png`, `5-learn.png`, `6-burnout-map.png`,
  `7-burnout-map-landscape.png` (2250 x 1050, a phone on its side),
  `8-today-dark.png` and `9-my-plan-dark.png`, then `10-` to `20-` for the
  screens the tabs lead to (Outlook, What if, week in review, Calm match, the
  research charts and findings, Where you could be, What helps, the snapshot and
  the personal paywall), `21-my-shifts.png`, `22-three-good-things.png` and
  `23-your-month.png` (Insights with "Your month"; `4-` and `10-` start at the
  Trends | Outlook switch). They are drawn by `NurseStoreScreenshotTest` when the
  nurse tests run; Google Play takes up to 8 phone screenshots, so upload 1 to 8
  (the landscape one is for a look, or a tablet listing). (`store/widget-preview-light.png` and
  `-dark.png`, and `widget-preview-nurse-*.png` for the nurse app, show the widget
  as the widget picker does; they are not store screenshots. `widget-preview-next-shift-*.png`
  show the nurse app's Next shift widget, and the light one is its pre-Android 12
  picker image.)
- **Release signing.** When the environment variables
  `BG_UPLOAD_KEYSTORE_FILE`, `BG_UPLOAD_KEYSTORE_PASSWORD`,
  `BG_UPLOAD_KEY_ALIAS` and `BG_UPLOAD_KEY_PASSWORD` are all set,
  `./gradlew :app:bundleGeneralRelease :app:bundleNurseRelease` signs
  `app/build/outputs/bundle/generalRelease/app-general-release.aab` (Burnout
  Guard) and `app/build/outputs/bundle/nurseRelease/app-nurse-release.aab`
  (Nurse Burnout Guard) with your upload key. Without them the release bundles
  are built unsigned, as before. Both apps use the same four variables; Google
  Play accepts the same upload key for more than one app. Test builds keep
  using the committed test key.

## Test builds that update themselves

Every push builds a test version of each app and publishes it on its own
GitHub release (in the repository's Releases list):

- Burnout Guard: release "burnout-guard-android-test",
  https://github.com/avgeropoulos/sp-ceb-llD3stroyer/releases/tag/burnout-guard-android-test
  (install `BurnoutGuard-test.apk`).
- Nurse Burnout Guard: release "nurse-burnout-guard-android-test",
  https://github.com/avgeropoulos/sp-ceb-llD3stroyer/releases/tag/nurse-burnout-guard-android-test
  (install `NurseBurnoutGuard-test.apk`).

Each release has its own `update.json`, and each app only looks at its own.
Install the APK once. After that:

- When a newer test build is published, Today shows "Test build N is ready to
  install." Tap **Update**. The app downloads it, checks it, and opens Android's
  installer. Your check-ins and settings are kept.
- The first time, Android asks you to allow the app to install apps. Turn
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
4. Pick which app to build: open **View > Tool Windows > Build Variants** and,
   for the `:app` module, choose **generalDebug** (Burnout Guard) or
   **nurseDebug** (Nurse Burnout Guard). The `release` variants are for Google
   Play.
5. Choose the **app** configuration at the top and press the green Run button.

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
change `applicationId` of the `general` flavor in `app/build.gradle.kts`.

### The second app: Nurse Burnout Guard

Nurse Burnout Guard is a separate app in Play Console with its own listing,
reviews and subscribers. Set it up the same way:

1. **Create app** in Play Console. Name "Nurse Burnout Guard", package name
   `com.burnoutguard.nurse` (it is fixed once the first bundle is uploaded;
   if you need another, change `applicationId` of the `nurse` flavor).
2. Upload `app-nurse-release.aab` (from `./gradlew :app:bundleNurseRelease`)
   to an internal testing track. You can use the same upload key as Burnout
   Guard; Play App Signing gives each app its own app signing key.
3. **The subscription:** exactly as in step 1 above, in this app: product ID
   `burnout_guard_premium`, base plans `monthly` ($6.99) and `yearly` ($59.99),
   each with a 7-day free trial offer for new customers. Product IDs belong to
   one app, so the same ID is fine. The paywall works out "Save {p}%" from
   the prices you set here.
4. **Store listing:** use `store/screenshots/nurse/`, and put this sentence in
   the full description:

   > Nurse Burnout Guard is not a medical device and does not diagnose, treat, cure, or prevent any medical condition.

5. **Health apps declaration, Data safety, content rating, target audience,
   privacy policy:** the same answers as Burnout Guard (steps 3 to 5 below).
   The nurse app has exactly the same permissions and sends the same nothing;
   it downloads its own public content file
   (`.../content/nurse/v1/content.json`) instead of Burnout Guard's.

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
./gradlew :core:test :app:testGeneralDebugUnitTest :app:testNurseDebugUnitTest
```

`testGeneralDebugUnitTest` runs every app test in `app/src/test` and
`app/src/testGeneral` with Burnout Guard. `testNurseDebugUnitTest` runs only the
nurse tests in `app/src/testNurse` (package `com.burnoutguard.app.nurse`), with
Nurse Burnout Guard: the build limits it to that package because the shared tests
check Burnout Guard's wording.

Or in Android Studio, right-click `app/src/test` and choose **Run Tests**.
The app tests run on your computer (Robolectric); no phone is needed. They cover
the storage rules (one check-in and one nudge per day, the breathing log,
delete all, export), reminder times across daylight-saving changes, the lunch
reminder cut-off, the check-in screens, signed content downloads (with the TEST
key in `../evidence/golden/content`), the once-a-day check limit, and the
fallback update banner, the database migration from version 1 (a real version 1
database with a check-in is opened by the current app and checked), and the
break reminder. The nurse tests cover start-up (the nurse content is in use),
the six-step check-in, and the nurse wording on each screen.

In-app updates can only be tried for real with a build installed from Google
Play (Play Console's internal app sharing or an internal testing track).

To check everything the way it was checked before handover:

```
./gradlew :core:test :app:testGeneralDebugUnitTest :app:testNurseDebugUnitTest \
  :app:assembleGeneralDebug :app:assembleNurseDebug \
  :app:bundleGeneralRelease :app:bundleNurseRelease \
  :app:lintGeneralDebug :app:lintNurseDebug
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
| `store/screenshots/` | Google Play phone screenshots, drawn by `StoreScreenshotTest`; `nurse/` holds Nurse Burnout Guard's. |
| `app/src/nurse/` | What only Nurse Burnout Guard has: its name strings, launcher icon colours, widget preview, and the Next shift widget (manifest entry, widget info and picker preview). |
| `app/src/testNurse/`, `app/src/testGeneral/` | Tests that run only with one app. |
| `app/src/main/res/values/strings.xml` | Every piece of text shown in the app. |
| `app/schemas/` | Database schema history (version 1, and version 2 with the optional shift answers). Keep these files; they are needed for future updates and the migration test. |
