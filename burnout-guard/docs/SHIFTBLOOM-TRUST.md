# Shiftbloom: the trust release (December 2026)

This is the final spec for the first release built from the nurse persona research and the
critic review. It ships the cheap trust fixes first, as one release:

- SB-01: US English and the right brand everywhere;
- SB-02: one score story, with dated numbers, one projection and honest ranges;
- SB-03: no insights toggle, and a privacy promise that is literally true;
- SB-04: nobody is locked out of their own data;
- SB-06a and SB-06b: neutral greetings, device time format, quiet reminders during shifts and sleep;
- SB-08: a shorter, honest paywall;
- SB-10: Simple mode and Time off;
- SB-15 (small part): the 1-minute reset earns care points, but never feeds the projection.

Everything else from the plan is listed under "Next" at the end.

Rules for every item, on both platforms:

- **Nurse edition only.** The general app (Burnout Guard) must not change behavior.
  - Android: nurse-only behavior goes behind `AppEdition.isNurse`.
  - Android: wording that changes for the nurse app goes in
    `android/app/src/nurse/res/values/strings.xml` when only the words change. When the format
    arguments change, add a new `_nurse` key in `src/main` (lint checks that format arguments
    match across flavors).
  - Android: the screenshots under `android/store/screenshots/general` must stay byte-identical.
  - iOS: nurse-only code is behind `AppInfo.isNurse`, or `#if NURSE` where code must not even
    compile into the nurse target.
- **Words.** User text is US English, with plain words and no em dashes. It makes no diagnosis
  and no health claims. Every research claim matches a source in `evidence/evidence.json` (see
  the gate in SB-02).
- **Privacy.** All user data stays on the phone, and the release adds no new network calls.
- **iOS code.**
  - `App/` files must not `import BurnoutGuardCore`. The `Sources` folder is compiled into the
    app target.
  - New files go into the synchronized folders, with no `project.pbxproj` edits. New core logic
    goes in new files under `Sources/BurnoutGuardCore/`.
  - Target iOS 17, keep view bodies small, and use only APIs that are sure to compile (the app
    compiles only in macOS CI).
- **The Python engines in `tools/` are the source of truth.** Swift and Kotlin must match their
  golden JSON exactly. This pass already updated the engines and golden files (see the last
  section).

Effort, following the critic: SB-01 S, SB-02a M, SB-02b S, SB-03 S, SB-04 M, SB-06a S, SB-06b M,
SB-08 M, SB-10 S (Simple mode) plus S (Time off), SB-15 S. In total about L for one Android
and one iOS developer, so ship in the order given in "Rollout order".

---

## 0. Shared core pieces

Write these once in core on each platform, so every screen reads the same thing.

New files:
- iOS: `Sources/BurnoutGuardCore/ShiftbloomTrust.swift`, with tests in
  `Tests/BurnoutGuardCoreTests/ShiftbloomTrustTests.swift`.
- Android: `android/core/src/main/kotlin/com/burnoutguard/core/ShiftbloomTrust.kt`, with tests in
  `android/core/src/test/kotlin/com/burnoutguard/core/ShiftbloomTrustTest.kt`.

| Piece | Swift | Kotlin | Used by |
| --- | --- | --- | --- |
| Always-free list | `ShiftbloomFree.features: [FreeFeature]`, `ShiftbloomFree.alwaysFreeLine` | `ShiftbloomFree.features: List<FreeFeature>`, `ShiftbloomFree.ALWAYS_FREE_LINE` | SB-04 home, SB-08 paywall |
| Access state | `AccessState`, `AccessState.resolve(...)` | `AccessState`, `AccessState.resolve(...)` | SB-04 routing |
| Roster state | `RosterState.at(result:now:calendar:)` | `RosterState.at(result, now)` | SB-06a greeting, SB-06b reminders |
| Reminder classes | `ReminderClass`, `QuietReminders.fireDate(...)` | `ReminderClass`, `QuietReminders.fireMinute(...)` | SB-06b, SB-10 |
| Trial end date | `TrialOffer.endDay(start:unit:value:)` | `TrialOffer.endDay(start, isoPeriod)` | SB-08 |
| Projection numbers | `NurseMap.projectionSummary(_:)`, `NurseMap.trialRange`, `NurseMap.levelNote(score:percentile:)`, `NurseMapPlanChoice.standard` | `NurseMapProjections.summary(...)`, `NurseMapProjections.trialRange`, `NurseMap.levelNote(...)`, `NurseMapPlan.STANDARD` | SB-02 |
| Time off | `NurseProgress.progress(events:today:goal:timeOff:)` | `NurseProgress.progress(events, today, goal, timeOff)` | SB-10 |

The projection numbers go in the existing files: Swift `Sources/BurnoutGuardCore/NurseMapProjection.swift`
and Kotlin `android/core/src/main/kotlin/com/burnoutguard/core/NurseMapProjection.kt`. Time off goes
in Swift `Sources/BurnoutGuardCore/NurseProgress.swift` and Kotlin `.../core/NurseProgress.kt`.

### 0.1 The always-free list (SB-04 and SB-08)

This is the default list. The owner can change it later by editing this one constant; the
paywall line and the "Your Shiftbloom" home both read it.

| id | Label (paywall line and home row) | What is free |
| --- | --- | --- |
| `checkIn` | the daily check-in | Take and edit today's check-in |
| `hardShift` | After a hard shift | The whole flow, as today |
| `goodThings` | Three good things | Write, see past entries, its reminder |
| `roster` | your roster | My shifts strip, read-only |
| `licenses` | your license list | The list and detail, read-only; reminders already set keep firing (owner decision, see the note below) |
| `history` | your history | Trends (Day strain) and burnout map results, read-only |
| `settings` | Settings | All of Settings |
| `exportDelete` | export and delete | Export my data, Delete all my data |

`alwaysFreeLine` (one string, built from the labels in this order, so it can never drift from the list):

> Always free in Shiftbloom: the daily check-in, After a hard shift, Three good things, your roster, your license list, your history, Settings, and export and delete.

The following stay paid: the 12-week plan and guided sessions, the shift sleep planner, editing
My shifts, Should I pick up this shift?, Hours and pay, adding or editing licenses and CE,
Insights, Unwind, What helps actions, and care points.

Owner decision noted: freeing the daily check-in for people who never subscribed is a business
model change. The critic flagged it, and the task set this default list. It is written once so
the owner can change it in one place. The license reminders keep firing because they are the
user's own dates. Adding new licenses stays paid.

### 0.2 Access state (SB-04)

```
enum AccessState { active, trial, trialEnded, lapsed, neverSubscribed, offline }
resolve(entitlement: Bool?, everHadAccess: Bool, lastAccessWasTrial: Bool,
        lastConfirmedAt: Instant?, now: Instant) -> AccessState
```

`entitlement` is nil when the store could not be asked.

- **true:** `active`, or `trial` when the current transaction is an introductory offer.
- **nil (offline):**
  - `active` when `lastConfirmedAt` is within 72 hours of now (a nurse on a ward with no
    signal keeps her app);
  - otherwise `offline`.
- **false:**
  - `trialEnded` when `everHadAccess` and `lastAccessWasTrial`;
  - `lapsed` when `everHadAccess` and not `lastAccessWasTrial`;
  - `neverSubscribed` when not `everHadAccess`.

Debug bypass counts as `active`.

What is stored, on the phone only (included in Export, cleared by Delete):
- iOS: in `App/AppModel.swift` UserDefaults keys `everHadAccess`, `lastAccessWasTrial` and
  `lastAccessConfirmedAt`. They are written from `App/SubscriptionManager.swift`
  `refreshEntitlement()`; `lastAccessWasTrial` comes from the current transaction's offer type,
  using the existing `startedFreeTrial`.
- Android: three new keys in `android/app/src/main/java/com/burnoutguard/app/data/SettingsRepository.kt`
  (`everHadAccess`, `lastAccessWasTrial`, `lastAccessConfirmedAt`). They are written from
  `billing/SubscriptionManager.kt` `refreshEntitlement()`, which today returns false when Play
  can't be asked. Keep that return value and expose `entitlement: StateFlow<Boolean?>` (null
  until asked or when asking failed). `lastAccessWasTrial` is true when the active purchase's
  base plan has an offer with a free phase (`Plan.hasFreeTrial` at purchase time, saved when
  `handlePurchases` sees it).

### 0.3 Roster state (SB-06)

```
enum RosterState { working, sleeping, off }
RosterState.at(result: ShiftScheduleResult, now) -> RosterState
```

`result` is `ShiftRoster.reminderSchedule(today, commute)`. It already includes yesterday's
shift, whose sleep can run into today.

- `working`: a rostered shift has started and not ended (the existing
  `FirstWeek.shiftInProgress`).
- `sleeping`: `now` is inside a shift's planned sleep window (`plan.sleepStart` up to
  `plan.sleepEnd`, on that shift's day). This covers sleep after a night or evening shift and
  the planned sleep before a day shift.
- `off`: anything else, and always with no roster.

The quiet window for reminders is the existing `FirstWeek.busyStretches` (the shift and its
sleep window as one stretch), so the two can never disagree. `RosterState.at` must return
`working` or `sleeping` exactly when a busy stretch covers `now`; a test checks this on every
case.

### 0.4 Reminder classes (SB-06b and SB-10)

| Class | Kinds | During a shift or its sleep window | During Time off |
| --- | --- | --- | --- |
| `essential` | license and certification (`CREDENTIAL`), trial ending (`TRIAL_ENDING`), backup (future SB-05) | fires | fires |
| `userTimed` | break (`BREAK`), lunch nudge (`LUNCH`), the planner's caffeine and wind-down, My shifts' caffeine and wind-down | fires (they are timed to the roster or asked for this moment) | quiet |
| `nonUrgent` | daily check-in (`MORNING`), streak, Three good things, weekly recap | moved or skipped (below) | quiet |

On "nudges": the plan lists them as non-urgent, but the only nudge notifications are the break
and lunch reminders, which the user taps to get during a shift (docs/SHIFTBLOOM-FIRST-WEEK.md
B.5). Suppressing them on shift would undo that fix, so they are `userTimed`. A lunch reminder
whose 12:30 falls inside a planned sleep window is not set: the button shows the existing
failure line.

**The move rule** for `nonUrgent` is the existing evening rule, generalized:
- `QuietReminders.fireDate(minute:day:result:today:)` is
  `FirstWeek.eveningReminderDate`, used for every non-urgent kind:
  - at the planned time when no busy stretch covers it;
  - otherwise 1 hour after the covering stretch ends, if that is still the same day before
    23:00;
  - otherwise skipped that day.
- The weekly recap uses the same rule on its Sunday.

---

## SB-01. US English, brand and copy pass

### Behavior
Every string the nurse app shows is US English, says "Shiftbloom" (never "Burnout Guard"), and
has no em dash. One test per platform enforces this from now on.

### Exact copy (nurse)
Android: add each string below to `android/app/src/nurse/res/values/strings.xml`. Names already
used only by nurse features may also be fixed in `src/main` (`cred_*`, `hard_1_body`,
`paywall_benefit_credentials`, `map_q_years_hint`). The table lists every hit of the scan run
for this spec.

| Key | New text |
| --- | --- |
| `cred_title` | My license and certifications |
| `cred_empty` | Keep your license and certifications in one place, with reminders before they expire. |
| `cred_add_title` | Add a license or certification |
| `cred_expires_on` | Expiration date |
| `cred_help` | Requirements differ by state and license. Check your board of nursing for yours. |
| `paywall_benefit_credentials` | License and certification reminders |
| `map_q_years_hint` (text only, key unchanged) | Since your first RN license, 0 to 50 |
| `hard_1_body` | If you can, stop for a few breaths. If someone died, many teams take a short pause to honor the person and the care they were given. You can do it alone, right now. |
| `helps_footer` | Points are estimates on the up axis of your map, from studies of nurses. Trials test a program directly; surveys show links, not proof. Shiftbloom itself has not been tested in a trial. |
| `map_proj_disclaimer` | Estimates from studies of nurses, not a prediction for you. The program line is the average change in trials of burnout programs. Your plan uses the same trials, scaled by how often you plan to practice, plus the work changes you picked, using the survey links on this map. Shiftbloom itself has not been tested in a trial. |
| `paywall_terms_trial`, `paywall_terms` | replaced by SB-08's nurse terms (which say "canceled") |

On iOS, the same text goes in these places:
- `Sources/BurnoutGuardCore/NurseToolsText.swift`: `title`, `emptyLine`, `helpLine`, and
  `quickPicks` ("RN license", "LPN/LVN license");
- `Sources/BurnoutGuardCore/NurseSnapshot.swift`: `credentialsBenefit`;
- `Sources/BurnoutGuardCore/HardShift.swift`: `pauseBody`;
- `Sources/BurnoutGuardCore/NurseMapWhatHelps.swift`: `whatHelpsFooter`;
- `Sources/BurnoutGuardCore/NurseMapProjection.swift`: `disclaimer`. These are nurse-only
  features, so change the constants directly;
- `App/Views/BurnoutMapHowItWorks.swift:143`: "Shiftbloom itself has not been tested in a
  trial.";
- `App/Views/BurnoutMapQuestions.swift:245`: "Since your first RN license";
- `App/Views/CredentialViews.swift`: accessibility label "Add a license or certification" and
  the date picker "New expiration date";
- `App/AppModel.swift` lines 703 and 714: "Your license or certification couldn't be saved.
  Please try again." and "...couldn't be deleted. Please try again.";
- `App/Views/SettingsView.swift:53`: `"Notifications are turned off for \(AppInfo.name). You
  can allow them in the Settings app."`;
- Kotlin core `NurseTools.kt` `QUICK_PICKS`: "RN license", "LPN/LVN license".

**Saved credentials.** On first launch after the update, rename any saved credential named
exactly "RN licence" or "LPN/LVN licence" to the US spelling. Do it once, keyed by a migration
flag:
- iOS: in `AppModel` load;
- Android: in `NurseToolsRepository`.

Nothing else in a user's own text is touched.

**Content (done in this pass).** The nurse Library reused the general article "What burnout is",
which says "Burnout Guard is a tool...". `content/nurse/articles.json` now carries its own copy,
which says "Shiftbloom is a tool...". `tools/build_content.py` puts an own article that has a
reused id in the reused article's place, so the order is unchanged. Before this ships, the
physician named on the articles must approve the one-word change, as `content/nurse/articles.json`
requires. The evidence entry `the-pause-code-blue` now says "honor".

**Store frames.** In `tools/make_store_frames.py` `FRAMES`, change these captions:
- frame 01: "A free burnout snapshot in about a minute, next to 41,000+ US nurses.";
- frame 06: file `06-license.png`, headline "License and CE, sorted.", line "RN license, BLS,
  ACLS and CE hours, with reminders.", and screenshot `26-license-and-certifications.png`. Rename
  the nurse screenshot in `NurseStoreScreenshotTest`.

Then rebuild every `store/shiftbloom/play/*.png` and `store/shiftbloom/ios/*.png` from fresh
screenshots, and diff every caption against the current strings. The plan saw frame 01 showing
"94%... nurses'." That frame must show the current percentile line, "...heavier than 96 of 100
US nurses."

**My shifts source lines.** An alert with two or more sources stacks its source rows with a
48dp (iOS: 44pt) touch target each, which leaves a gap between them. Fix:
- one source: unchanged ("Source: Kubo et al., 2022");
- two or more: one row, "Sources: Kubo et al., 2022 and Ruggiero, 2014" (three or more: "A, B
  and C"), with a 48dp target. It opens a short list of the sources, each row opening its
  existing source page.
  - Android: `AlertRow` in `android/app/src/main/java/com/burnoutguard/app/ui/screens/MyShiftsScreens.kt`
    (lines 372-406). The list is a new `AlertSourcesScreen(ids, onOpenSource, onBack)` in the
    same file, routed like `onOpenSource`.
  - iOS: `ShiftAlertRow` and `ShiftAlertSource` in `App/Views/MyShiftsViews.swift`
    (lines 245-290), with a `NavigationLink` to a new `ShiftAlertSourcesList` view (a `List` of
    `NavigationLink`s to `SourceDetailView`).
  - String, a new main key `shifts_sources_row`: "Sources: %1$s". The joined names are built in
    core by `ShiftbloomTrust.joinNames` ("A and B", "A, B and C"), which is unit-tested.

### Tests
- **Android**, `android/app/src/testNurse/java/com/burnoutguard/app/nurse/NurseCopyTest.kt`
  (Robolectric, nurse flavor):
  - Loop over every field of `R.string` and `R.plurals`, resolve each with the nurse
    application context (each plural with quantities 1 and 2), and fail with the key name if
    the text matches any of:
    - `Burnout Guard`;
    - the em dash, U+2014 (`—`);
    - the British list `licen[cs]e` written with c, `honour`, `colour`, `favourite`,
      `cancelled`, `cancelling`, `practise`, `centre`, `expiry`, `programme`, `whilst`,
      `towards`, `behaviour`, `organis`, `recognis`, `realis`, `labelled`, `judgement`,
      `catalogue`, `defence`, `travell`, `counsell`, `modell`, `enrol\b`, `fulfil\b`.
      Use one regex on whole words, case-insensitive; "license" and "practice" are allowed.
  - No allowlist. `app_name` resolves to Shiftbloom, so it passes.
  - The same test also scans the nurse content pack
    (`android/core/src/main/resources/content/content-nurse.json`: articles, evidence wording,
    founder story, update message).
- **iOS**, `Tests/BurnoutGuardCoreTests/NurseCopyTests.swift` (runs in the Linux core suite):
  - Read, as text through `#filePath`:
    - every `.swift` file under `App/`, `Widget/` and `Sources/BurnoutGuardCore/`;
    - `Sources/BurnoutGuardCore/Resources/content-nurse.json`;
    - the `FRAMES` lines of `tools/make_store_frames.py`.
  - Pull out the string literals, skipping `//` comment lines, and run the same patterns.
  - A literal that only the general app shows may sit in `generalOnlyLiterals`, an array in
    the test with one comment per entry. Start it with:
    - `"Burnout Guard"` in `AppInfo.swift`;
    - the general paywall terms with "cancelled" in `PaywallView.swift`;
    - the em dash founder byline in `OnboardingView.swift:71` (general onboarding only).
  - Any new entry needs a reviewer's sign-off.
- Core, both platforms: `joinNames` with one, two and three names.
- Migration: a saved "RN licence" becomes "RN license" once; "RN Licence notes" (other text) is
  untouched.

### Acceptance
- Both copy tests pass. Breaking any nurse string on purpose (for example, putting back
  "licence") makes them fail.
- On a nurse build, a search of every screen shows no "licence", "Burnout Guard" or em dash.
- The My shifts alert with two sources has no empty gap, and each source still opens.
- The general flavor's screenshots under `android/store/screenshots/general` are byte-identical.

---

## SB-02. One score story

Split as the critic asked: SB-02a (consistency, M) and SB-02b (wording and tiles, S).

### SB-02a Behavior: same number, same function, dates

1. **Dated, source-tagged results.** Map results already carry `date` and `check` (`.quick` or
   `.full`): Swift `NurseMapResult` in `Sources/BurnoutGuardCore/NurseMap.swift:298`, Kotlin
   `NurseMapResult` in `.../core/NurseMap.kt:615`. Everywhere a map score appears, show the
   latest result with its check and date. These places are:
   - the snapshot;
   - the personal paywall;
   - the map's level card;
   - My plan;
   - Where you could be;
   - Your month;
   - Trends' map row.

   When the previous result has a different whole score, add one history line under it.
2. **One projection function, one plan.** The paywall, the snapshot, Where you could be and
   What helps' "In your plan" all project with
   `NurseMap.activePlan(saved:) = saved ?? NurseMapPlanChoice.standard`. The standard plan is
   3 days a week with no work changes. The engine's `STANDARD_PLAN_DAYS = 3`, golden
   `standardPlan`.
   - The snapshot's separate 5-day plan goes away. Today the paywall used saved ?? 5 days and
     Where you could be used saved ?? 3, which is why one screen said "about 43" and the
     other "about 33".
   - iOS:
     - `NurseSnapshot.plan` becomes `NurseMapPlanChoice.standard`;
     - `paywallPlan(saved:)` and `projection(profile:score:)` call `NurseMap.activePlan`;
     - `planToSave` saves `.standard`;
     - `projectionLine` and `practiceLead` stop hard-coding "5 days".
   - Android:
     - `SNAPSHOT_PLAN` in `android/app/src/main/java/com/burnoutguard/app/ui/screens/SnapshotScreens.kt:46`
       is replaced by `NurseMapPlan.STANDARD`;
     - `NurseMapRecord.planProjection` (same file) is the only caller of
       `NurseMapProjections.project` for these screens;
     - `PaywallScreen.kt`'s `PersonalHeader` and `WhereYouCouldBe.kt` both call it;
     - `saveSnapshotPlanIfNone` in `BurnoutGuardApp.kt:342` saves `STANDARD`.
3. **Store screenshots from one demo data set.** `NurseStoreScreenshotTest`
   (`android/app/src/testNurse/.../NurseStoreScreenshotTest.kt`) builds every frame from one
   demo record: one roster, one map history (a Quick check, then a Full check), one pay
   setting. It asserts that:
   - the score on the snapshot, paywall, My plan and Where you could be frames is the same
     integer;
   - the pick-up day is not a rostered day;
   - the paywall's plan range equals Where you could be's plan range.

   The iOS screenshot set uses the same demo values.

### SB-02b Behavior: wording and tiles

4. **Ranges instead of one-number headlines.** Every projection headline uses the critic's
   sentence. X and Y are fixed by the model (below).
5. **Level-bump explanation.** When `levelNote.bumped` is true, show one line under the level
   chip on the level card, the snapshot and My plan.
6. **Check-in tiles.** The Sleep, Energy and Mood tiles after a check-in show "4 of 5" and the
   answer word under it, not a bare "4".
7. **"Day score" becomes "Day strain"**, and every change gets a direction word. Lower strain
   is "lighter", higher is "tougher". Color may follow the word (lighter in the Insights ink),
   but the word is always there.

### How X and Y are computed (no new estimate)

From `projection` in `evidence/nurse-map/model.json`: `scoreSD = 22.28`, `programGLo = -1.27`,
`programGHi = -0.14`. `roundHalfAway` is Swift's `rounded()`, as defined in docs/ENGINES.md.

- X = roundHalfAway(-programGHi x scoreSD) = roundHalfAway(3.119) = **3**
- Y = roundHalfAway(-programGLo x scoreSD) = roundHalfAway(28.296) = **28**

These are the same numbers What helps' program row already shows (`low` and `high` of the
`program` item in `whatHelpsCases`). They describe the trials, not the user. The engine function
is `trial_range(model)` in `tools/nurse_map_engine.py`, golden `trialRange = {"low": 3, "high": 28}`.

The plan line's own week-12 band (for the chart caption) is `projection_summary(model, proj)`:
for each line, `roundHalfAway` of the week-12 `score`, `low` and `high` from `project()`.
`project()` itself is unchanged.

**Evidence gate (must clear before SB-02b copy ships).** The source for X and Y is the pooled
trial estimate `interventions-nurses-2026` (Jiménez-García S, Flor-Martínez A, Int J Nurs Stud
2026), together with the SD from Sikaras 2022.
- Both are in `evidence/nurse-map/model.json` and `evidence/nurse-map/studies.json`, already
  shipped and checked.
- Neither is an entry in `evidence/evidence.json`.
- Under the rule that every research claim must match `evidence/evidence.json`, add an
  `interventions-nurses-2026` entry there before release:
  - copy `wording`, `figure`, `citation` and `url` exactly from the model file;
  - use fields `["Nursing"]` and tags `["map"]`;
  - then run `python3 tools/build_content.py --bump`, `python3 tools/make_content_fixtures.py`
    and `--check`.
- This pass did not add it, because adding a source is the content owner's call. The same
  applies to What helps' existing program row.

### Exact copy (nurse)

| Where | Copy |
| --- | --- |
| Score with history (all score places) | "Your score: 54 (Full check, Nov 28)." and, if the previous result's whole score differs, "It was 56 on your Quick check on Nov 20." |
| Projection headline (snapshot, paywall first screen, Where you could be) | "In trials of similar programs, scores went down by about 3 to 28 points on average. Your plan line is an estimate, not a prediction for you." |
| Chart caption under the plan line | "Your plan line by week 12: between {endLow} and {endHigh}." |
| Practice line (paywall and snapshot, replaces `snapshot_proj_line` and `paywall_plan_summary*`) | "Your plan: practicing {n} days a week." ("1 day a week" for one; "Your plan: practicing {n} days a week, plus {k} work changes." when there are changes) |
| Level note (only when bumped) | "Level 3 because your work load is heavier than 75 of 100 US nurses, even though your score alone is in Watch." (level number, `percentWhole`, and the name of `scoreLevel`) |
| Check-in tile | "4 of 5" with "Good" under it; accessibility label "Energy, 4 of 5, Good" |
| Trends segment | "Day strain" |
| Trends explanation | "Day strain is a 0 to 100 summary of your own check-ins. Higher means a tougher day, lower means a lighter one. It is a wellness summary, not a medical measure." |
| Week review | "Average day strain: 41, down 3 from the week before (lighter)". Use "up 3 ... (tougher)" when higher, and "Average day strain: 41, about the same as the week before" under the existing gap. "Average day strain: 41" when there is no week before. |
| Your month | "41, down 3 from last month (lighter)" / "41, up 3 from last month (tougher)" / "41, about the same as last month" |
| Outlook | "Your day strain may be building" |
| How it works `how_1` | "What goes in: only your own day strain, the 0 to 100 summary of your check-in answers." |
| What if | "Your average day strain over your last 30 days of check-ins: 41." |

Copy that goes away in the nurse edition:
- "Practicing 5 days a week: about 39 by Feb 27.";
- "With your plan, about 55 of 100 by Feb 27, down from 62.";
- "likely 3 to 28". The What helps program row becomes "about 3 to 28 points in trials".

The level change line "Level 3 now, about Level 2 by week 12" stays on Where you could be,
followed by the estimate sentence.

### Files

iOS:
- `Sources/BurnoutGuardCore/NurseMapProjection.swift`:
  - add `NurseMapPlanChoice.standard` (it exists, 3 days), `NurseMap.activePlan(saved:)`,
    `NurseMap.trialRange`, `NurseMap.projectionSummary(_:)`, `NurseMap.levelNote(score:percentile:)`;
  - add the copy builders `headline`, `planRangeCaption(_:)`, `practiceLine(_:)`,
    `levelNoteLine(_:)`, `scoreLine(latest:previous:)`.
- `Sources/BurnoutGuardCore/NurseSnapshot.swift`: as in step 2; replace `projectionLine` and
  `paywallSummary` with the builders above.
- `Sources/BurnoutGuardCore/ShiftbloomFirstWeek.swift` (C.8 block, lines 169-190):
  - `dayScore` becomes "Day strain"; also change `dayScoreExplanation`, `averageDayScore`,
    `outlookBuilding`, `outlookInput`, `whatIfAverage` and `weekAverage`, which gains its
    direction word;
  - rename the symbols to `dayStrain...`.
- `Sources/BurnoutGuardCore/MonthRecap.swift`: `dayScoreLabel` becomes "Average day strain";
  the change line (lines 129-136) adds "(lighter)" or "(tougher)".
- `Sources/BurnoutGuardCore/SpokenSummaries.swift`: "Day strain, last 7 days: ...".
- Views:
  - `App/Views/BurnoutSnapshotViews.swift` and `App/Views/PaywallView.swift`
    (`PersonalPaywallHeader`, line 212): the headline, the practice line, and the chart with
    `bands: true` on the plan line only;
  - `App/Views/MapProjectionViews.swift`, `App/Views/BurnoutMapViews.swift` (level card) and
    `App/Views/NurseWhereYouAre.swift`: the score line and the level note;
  - `App/Views/MapPlanViews.swift`, `App/Views/TrendsView.swift`, `App/Views/WeekReviewView.swift`,
    `App/Views/WhatIfView.swift` and `App/Views/OutlookView.swift`: the rename;
  - `App/Views/HomeView.swift` `ScoreTile` (lines 183-200), used in the nurse Today: nurse
    shows "{n} of 5" with the word from a new core `CheckInWords.sleep/energy/mood`. The same
    arrays move out of `App/Views/CheckInFlowView.swift:40-46`, which then reads them too.

Android:
- Kotlin core `NurseMapProjection.kt` and `NurseMap.kt`: the same functions as Swift (`STANDARD`,
  `activePlan`, `trialRange`, `summary`, `levelNote`, and the builders).
- Strings, nurse overrides:
  - `trends_strain` and `trends_strain_explained`;
  - `outlook_building` and `how_1`;
  - `week_review_strain` and `week_review_strain_previous`, whose format changes, so add new
    `_nurse` keys in main: `week_review_strain_down_nurse`, `week_review_strain_up_nurse` and
    `week_review_strain_same_nurse`;
  - `whatif_average_now`;
  - `map_proj_numbers_program` and `map_proj_numbers_plan`: nurse overrides drop "likely",
    becoming "Week 12 with your plan: about %1$d (between %2$d and %3$d).";
  - `helps_range`: nurse override "about %1$d to %2$d points in trials";
  - new main keys `map_proj_headline_nurse`, `map_proj_plan_range_nurse`,
    `map_practice_line_nurse` (plurals), `map_level_note_nurse`, `map_score_line_nurse` and
    `map_score_was_nurse`;
  - `today_tile_value_nurse` ("%1$d of 5") and `today_score_cd_nurse` ("%1$s, %2$d of 5, %3$s").
- Screens:
  - `ui/screens/SnapshotScreens.kt` (lines 120-140) and `ui/screens/PaywallScreen.kt`
    `PersonalHeader` (lines 262-300);
  - `ui/screens/WhereYouCouldBe.kt` and `ui/screens/BurnoutMapScreens.kt` (`LevelCard`);
  - `ui/screens/MyPlanScreens.kt`, `ui/screens/TrendsScreen.kt` (`BurnoutMapRow`, line 161)
    and `ui/screens/WeekReviewScreen.kt`;
  - `ui/screens/TodayScreen.kt` `ScoreTile` (lines 500-512), nurse only, with the word from
    `R.string.checkin_sleep_1..5`, `checkin_energy_1..5` and `checkin_mood_1..5`.
- Month recap text lives in Kotlin core `MonthRecap.kt` (same change as Swift).

### Tests
- Golden, both platforms:
  - read `trialRange`, `standardPlan`, `projectionSummaryCases` and `levelNoteCases` from
    `evidence/golden/nurse_map_cases.json` and match exactly (they are integers and booleans);
  - Swift goes in `Tests/BurnoutGuardCoreTests/NurseMapProjectionTests.swift`, Kotlin in
    `android/core/src/test/kotlin/com/burnoutguard/core/NurseMapTest.kt`;
  - `projectionSummaryCases` that have `profile` run `project` with the standard plan; the
    others reuse the matching `projectionCases` entry by `name`.
- Copy builders:
  - headline text for the golden `trialRange`;
  - the level note only when bumped (the `38.0 / 75.2` case gives exactly the line above,
    with "Watch");
  - score history line present only when the whole scores differ;
  - "1 day a week".
- Same function:
  - for a record with no saved plan, the paywall projection equals Where you could be's
    projection, point for point;
  - for a saved plan of 5 days, both use 5;
  - `planToSave` returns `.standard`.
  - Update the existing D.14 test (`FirstWeekTests.swift:187`, `NurseSnapshotTests.swift`,
    `NurseHookTest.kt`) to the new plan.
- Day strain: week and month change lines in all three directions; the plural line; the
  accessibility label "Energy, 4 of 5, Good".
- The store screenshot assertions in step 3.

### Acceptance
- On any device with the demo data, the snapshot, paywall, My plan and Where you could be show
  the same score with its check and date, and the same plan range.
- No nurse screen shows a single-number projection headline or the word "likely" about this
  user.
- A 38 with workload at the 75th percentile shows the level note.
- No nurse screen says "Day score".
- The golden tests pass on Swift and Kotlin.

---

## SB-03. No insights toggle; an honest privacy promise

### Behavior
In the nurse edition:
- the "Share anonymous insights" toggle, its "What would be shared" screen,
  `onboarding_privacy_optional` and the settings privacy footer about insights are removed;
- the uploader can never send;
- the team footer stops promising group summaries.

The general app keeps its setting unchanged.

### Exact copy (nurse)
- Welcome screen (one new line under the welcome line) and paywall second line: "Your answers
  never leave this phone. No account. Your employer can't see them."
- Settings > Privacy footer, replacing `settings_privacy_footer` and `settings_privacy_storage`
  for nurse: "The app only downloads updated research content and checks for updates. Nothing
  you enter is sent."
  - Followed by one platform line, because purchases are a network call this sentence
    doesn't cover: Android "Purchases go through Google Play."; iOS "Purchases go through the
    App Store."
- Team footer (`settings_team_footer`): "Want this for your unit? Email us." "Email us" is a
  link to the support email, using the same address `SettingsView` already uses for feedback
  (`links.supportEmail ?? links.teamsEmail`). Keep the row title "Bring Shiftbloom to your
  team".

### Files
iOS:
- `App/InsightsUploader.swift`: wrap the body of `sendIfNeeded` in `#if !NURSE`. In the nurse
  target it is an empty function, so no network code for insights compiles into the nurse app.
- `App/AppModel.swift:247`: guard with `!AppInfo.isNurse`. In `init`, force
  `shareAnonymousInsights = false` when the app is the nurse edition, so an old stored true is
  ignored.
- `App/Views/SettingsView.swift`:
  - lines 59-67 (the toggle and "What would be shared") and 92 (team footer) are general only;
  - add the nurse privacy footer, and the team footer with a `Link`;
  - `InsightsPreviewView` (line 208) is not reachable in nurse.
- `App/Views/OnboardingView.swift:81`: the insights line is general only. The nurse onboarding
  already skips this page; keep it that way.
- `App/Views/SproutWelcomeView.swift`: the privacy line under `ShiftbloomGrowth.welcomeLine`
  (a new constant `ShiftbloomGrowth.privacyLine` in core).
- `App/Views/PaywallView.swift`: the second line (see SB-08).

Android (there is no uploader on Android; `AppLinks.insightsEndpoint` stays null):
- `ui/screens/SettingsScreens.kt`:
  - lines 204-208: the switch, the "What would be shared" row and the footer only when
    `!AppEdition.isNurse`;
  - line 229: the team footer becomes the nurse text with a clickable "Email us"
    (`AppLinks.SUPPORT_EMAIL`, with a fallback to `TEAMS_EMAIL`);
  - `InsightsPreviewScreen` (line 366) is not routed in nurse (`BurnoutGuardApp.kt` around
    line 916).
- `AppViewModel.setShareAnonymousInsights` is a no-op in nurse.
- `SettingsRepository` keeps the key; nurse reads it as false.
- `ui/screens/OnboardingScreen.kt:123`: the line is general only.
- Strings:
  - nurse overrides `settings_privacy_storage` (the new footer text) and `settings_team_footer`
    ("Want this for your unit?");
  - new main keys `settings_privacy_purchases_nurse`, `settings_team_email_nurse` ("Email us")
    and `privacy_promise_nurse` (the welcome and paywall line).

Disclosures, in the same release (the critic's "missing" item 2):
- `docs/STORE-LISTING.md`, Shiftbloom section: the first sentence carries the promise.
- Play Data safety form for Shiftbloom:
  - no data collected or shared;
  - the network calls that remain are the signed content download (GitHub Pages), the Play
    in-app update check, and Play Billing and review.
- App Store privacy label: Data Not Collected.
- `site/privacy.html`: the "Optional anonymous insights" section gains "Shiftbloom has no such
  setting and never sends insights." The section on what the app downloads names the update
  check.

### Tests
- Android `NurseCopyTest` (SB-01) also asserts that no nurse screen shows these:
  - Settings is rendered in a Robolectric compose test, `NurseSettingsPrivacyTest.kt` in
    `testNurse`, which asserts no node with "Share anonymous insights" or "What would be
    shared";
  - the team footer text and the "Email us" link are present;
  - the welcome screen shows the promise.
- Android `GeneralEditionTest.kt`: the general Settings still shows the switch.
- iOS: a core test that `ShiftbloomGrowth.privacyLine` and the Settings footer constants match
  the copy above. The `#if !NURSE` guard is checked by the CI compile of the nurse target; add
  a nurse-only unit test in CI that calls `InsightsUploader.sendIfNeeded` with
  `AppLinks.insightsEndpoint` set through a test hook and asserts no request was made. If the
  hook isn't feasible, review it by hand.
- **Network audit before release (both platforms).** Run the nurse build through a proxy for
  one full session: onboarding, snapshot, a check-in, Settings, export. The only hosts allowed
  are the content host, the Play or App Store services, and the update check. Record the result
  in `docs/RELEASING.md`.

### Acceptance
- Nurse Settings has no insights switch, and there is no way to reach the preview.
- The promise lines appear on the welcome screen, the paywall and Settings, word for word.
- The general app's Settings are unchanged (general screenshots byte-identical).
- The audit log shows no request carrying user data.

---

## SB-04. Never lock people out

### Behavior
1. **Escape hatch first (ship on its own if needed).** The paywall in the nurse edition has two
   text buttons under Restore: "Export my data" and "Delete all my data". They work at once,
   with no subscription, using the existing export and delete code. The delete keeps its
   confirmation.
2. **"Your Shiftbloom" home.** When `AccessState` is `trialEnded`, `lapsed`, `neverSubscribed`
   (after the first check-in) or `offline`, the app opens this home instead of the bare
   paywall. It shows:
   - a title and one status line;
   - the always-free rows from `ShiftbloomFree.features`, each opening its existing screen,
     read-only where 0.1 says so;
   - 988 and the crisis line, as on the map's level 4 card;
   - a "See plans" button that opens the paywall, which can be closed (`onBack` set).
3. The snapshot flow for new users is unchanged: the snapshot, then the paywall or "Not now",
   then the first check-in. "Not now" and closing the paywall both lead to this home.
4. A paid screen reached from the home (for example, a row inside History) shows one "See
   plans" row, never several lock icons.

### Exact copy (nurse)
- Title: "Your Shiftbloom"
- Status line:
  - `trialEnded`: "Your free trial has ended. Your data is still here, on this phone."
  - `lapsed`: "Your subscription has ended. Your data is still here, on this phone."
  - `neverSubscribed`: "Your data is here, on this phone. These stay free."
  - `offline`: "We couldn't check your subscription. Connect to the internet and tap Try
    again. Everything below still works." (button "Try again")
- Free section heading: "Still free"
- Rows (labels): "Today's check-in", "After a hard shift", "Three good things", "My shifts",
  "My license and certifications", "Your history", "Settings", "Export my data", "Delete all my
  data"
- Button: "See plans"
- On a read-only screen: "Editing is part of a Shiftbloom plan." with "See plans"

### Files
iOS:
- `Sources/BurnoutGuardCore/ShiftbloomTrust.swift`: `ShiftbloomFree`, `AccessState` and the
  copy constants.
- `App/SubscriptionManager.swift`:
  - `refreshEntitlement()` records whether the store answered, keeps `isSubscribed`, and
    exposes `entitlement: Bool?`;
  - write the three keys from 0.2 through `AppModel`;
  - `startedFreeTrial` already exists; use it for `lastAccessWasTrial`.
- `App/BurnoutGuardApp.swift` `RootView.body` (lines 63-92): the last `else { PaywallView() }`
  and the no-access branches after the snapshot become `YourShiftbloomView()`. The
  `snapshotStage == .plan` branch keeps `PaywallView()`, now with a close button. Keep each
  branch a single view so the body stays small.
- New `App/Views/YourShiftbloomView.swift`:
  - small subviews: `YourShiftbloomStatus`, `FreeFeatureList` and `FreeFeatureRow`;
  - it reuses `CheckInFlowView`, `HardShiftViews`, `ThreeGoodThingsViews`, `MyShiftsViews`
    (read-only flag), `CredentialViews` (read-only flag), `TrendsView`, `SettingsView`, the
    export `JSONExportDocument` (`SettingsView.swift:284`) and `AppModel.deleteAllData()`
    (line 795).
- `App/Views/PaywallView.swift`: add the two text buttons under Restore; take an optional
  `onClose`.
- `App/Views/MyShiftsViews.swift` and `App/Views/CredentialViews.swift`: add a `readOnly: Bool`
  that hides add, edit and delete, and shows the editing line.
  `CredentialViews.swift:41` already branches on `hasAccess`; reuse that branch.
- `App/CredentialReminders.swift`: keep the reminders for saved credentials whatever the access
  state (do not cancel them in `refreshEntitlement`).

Android:
- Core `ShiftbloomTrust.kt`: as in Swift.
- `billing/SubscriptionManager.kt` `refreshEntitlement()` (line 183): set `entitlement` and save
  the access keys through `SettingsRepository`.
- `ui/BurnoutGuardApp.kt`:
  - the `when` at lines 347-366: the final `else` (bare `Paywall(onBack = null)`) becomes
    `YourShiftbloom(...)` in nurse;
  - the snapshot's "Not now" and a closed paywall lead there;
  - general keeps its branch exactly.
- New `ui/screens/YourShiftbloomScreen.kt`:
  - `YourShiftbloomScreen(state, onCheckIn, onHardShift, onGoodThings, onShifts, onLicenses,
    onHistory, onSettings, onExport, onDelete, onSeePlans, onRetry)`;
  - its routes reuse `CheckInFlowScreen`, `FreeHardShift` (`BurnoutGuardApp.kt:376`),
    `GoodThingsScreens`, `MyShiftsCard(readOnly = true)`, `CredentialsCard(readOnly = true)`,
    `TrendsScreen`, `SettingsScreen`, `AppViewModel.exportData` (line 1083) and
    `deleteAllData` (line 1026).
- `ui/screens/PaywallScreen.kt`: add `onExport` and `onDelete` text buttons under Restore
  (nurse only).
- `ui/screens/MyShiftsScreens.kt` `MyShiftsCard` and `ui/screens/NurseToolsScreens.kt`
  `CredentialsCard` (line 559): add a `readOnly` parameter.
- Reminders: `AppViewModel` keeps credential reminders scheduled whatever the access state.
- Strings: new main keys with the `_nurse` suffix for every line above.

### Tests
- Core, both platforms: `AccessState.resolve` truth table. Cases:
  - active;
  - trial;
  - trial ended;
  - lapsed;
  - never subscribed;
  - offline within 72 hours, which stays active;
  - offline after 72 hours, which becomes `offline`;
  - offline with no history, which becomes `offline`;
  - debug bypass.

  Also check that `ShiftbloomFree.features` is in the order above and that `alwaysFreeLine`
  equals the exact string in 0.1.
- Android `testNurse`, new `YourShiftbloomTest.kt`. Use the existing `Job.settle()` and await
  helpers; never `runBlocking` a DataStore edit on the main thread while a view model reads.
  - **trial-ended:** a fake billing with `entitlement = false`, and stored `everHadAccess` and
    `lastAccessWasTrial` true. Expect the home with the trial line; Export writes a file; Delete
    asks, then clears.
  - **lapsed:** the same with `lastAccessWasTrial` false. Expect the lapsed line; My shifts
    opens with no edit buttons.
  - **never-subscribed:** a map result and one check-in, no history. Expect the home, not the
    bare paywall; "See plans" opens the paywall and Back returns.
  - **offline:** `entitlement = null` with a last confirmation 80 hours ago. Expect the offline
    line; "Try again" calls `refreshEntitlement`. A second case at 10 hours keeps `MainTabs`.
  - **paywall escape hatch:** the paywall shows "Export my data" and "Delete all my data" with
    no access.
- iOS: the same four states as core tests of the routing decision. Add
  `RootRoute.resolve(hasOnboarded:isLoading:access:freeLook:showsSnapshot:snapshotStage:hasCheckIns:)`
  to `ShiftbloomTrust.swift`, so the `RootView` branch order is tested on Linux.
  `BurnoutGuardApp.swift` then switches on it.

### Acceptance
- With no subscription, no state leaves a user without Export and Delete within two taps.
- A lapsed user's saved license reminders still fire.
- The general flavor routes exactly as before (`GeneralEditionTest` and general screenshots
  unchanged).

---

## SB-06a. Neutral greetings and the device's time format

### Behavior
- The nurse Today header says "Hello" at any hour. The general app keeps its time-of-day
  greeting.
- The nurse check-in widget title says "Hello" (Android `BurnoutGuardWidget`). The iOS Next
  shift widget has no greeting; keep it that way.
- Every reminder sentence in the nurse app formats times with the device's 12- or 24-hour
  setting. No copy hard-codes "12:30", "18:00" or "9:00 AM".

### Exact copy (nurse)
- Header and widget: "Hello"
- Nudge button: "Remind me at {time}" ("12:30 PM" or "12:30"); confirmation "Reminder set for
  {time}."; failure "Couldn't set a reminder. It may be past {time}, or notifications are
  turned off."
- Weekly recap footer: "A note on Sundays at {time} to look back at your week in Trends."
  ({time} is 6:00 PM or 18:00)
- License reminders line: "At {time}, 90, 30 and 7 days before." ({time} is 9:00 AM or 09:00)

### Files
- iOS:
  - `Sources/BurnoutGuardCore/NurseLayout.swift:12`: `greeting(hour:)` stays for general;
    add `NurseLayout.nurseGreeting = "Hello"`. `App/Views/NurseTodayView.swift:17` uses it.
  - `App/Views/HomeView.swift:266-271`, nurse branch: format with
    `Date.FormatStyle().hour().minute()` (follows the device setting) through a small helper
    `ReminderTimeText.string(hour:minute:)` in `App/`.
  - `App/Views/SettingsView.swift:51`: add the recap footer with the formatted time.
- Android:
  - `ui/screens/TodayScreen.kt:240`: `greeting(hour)` returns `R.string.today_good_morning`
    ("Hello" in nurse) when `AppEdition.isNurse`.
  - `widget/BurnoutGuardWidget.kt:113`: add a nurse override `widget_good_morning` = "Hello".
  - `TodayScreen.kt:573`: use `R.string.nudge_remind_lunch_nurse` ("Remind me at %1$s") with
    `formatTime(context, 12, 30)` (`SettingsScreens.kt:74`, which already follows
    `DateFormat.is24HourFormat`). Do the same for `nudge_lunch_set_nurse` and
    `nudge_lunch_failed_nurse`.
  - `SettingsScreens.kt:188`: `settings_weekly_recap_footer_nurse` ("...at %1$s...") with
    `formatTime(context, 18, 0)`.
  - `cred_reminders_line_nurse` ("At %1$s, 90, 30 and 7 days before.") with
    `formatTime(context, 9, 0)`, where `cred_reminders_line` is shown in
    `NurseToolsScreens.kt`.

### Tests
- Android `testNurse` `NurseGreetingTest.kt`:
  - Today header at 07:00, 13:00 and 20:00 shows "Hello" each time;
  - the widget title resolves to "Hello";
  - with Robolectric 24-hour on, the nudge shows "Remind me at 12:30", the recap footer
    "18:00" and the license line "09:00";
  - with 24-hour off, they show "12:30 PM", "6:00 PM" and "9:00 AM".
- Android `GeneralEditionTest`: the general header still says "Good morning" at 07:00.
- iOS core: `NurseLayout.nurseGreeting == "Hello"`. The SB-01 scan also fails on the literals
  `"12:30"` and `"18:00"` in nurse code.

### Acceptance
- No nurse screen or notification shows a time in the other clock format from the phone's
  setting.
- No nurse screen says "Good morning", "Good afternoon" or "Good evening".

---

## SB-06b. Run reminders on the roster

### Behavior
- Add `RosterState.at` (0.3). The nurse Today header keeps "Hello"; the state is for reminders
  now, and for headers later (SB-06c).
- Non-urgent notifications (daily check-in, streak, Three good things, weekly recap) never fire
  while the user is working or in a planned sleep window. They move or skip by the rule in 0.4.
- License and trial reminders are never suppressed. Break, lunch and the planner's own
  reminders keep their times.
- With no roster, nothing changes.

### Files
iOS (no code runs when a notification fires, so dates are planned ahead):
- `Sources/BurnoutGuardCore/ShiftbloomTrust.swift`:
  - `RosterState`, `ReminderClass` and `QuietReminders.fireDate`, which calls
    `FirstWeek.eveningReminderDate`;
  - `QuietReminders.dates(minute:result:now:days:)` for the next `days` days, the same as
    `goodThingsReminderDates`.
- `App/ReminderScheduler.swift`:
  - `scheduleMorningReminder(hour:minute:)` keeps its daily repeat when
    `QuietReminders.rosterMoves` is false for the next 5 days. Otherwise it removes the repeat
    and adds one-offs `morning-check-in-0`...`-4` for the next 5 days;
  - `scheduleWeeklyRecap()` likewise uses one one-off for the next Sunday when the roster
    moves it.
- `App/StreakReminder.swift`: the existing one-shot for today uses `QuietReminders.fireDate`.
- `App/AppModel.swift` (around line 636, where Three good things already does this): call the
  morning and recap planners on launch, on becoming active, and after any roster change
  (`MyShiftsReminders.swift`).
- **Budget (`NotificationBudget` in `Sources/BurnoutGuardCore/ShiftbloomFirstWeek.swift:227`).**
  Add `checkInOneOffs = 5`. Morning moves out of `singles` (now 8). The worst case is then
  30 (My shifts) + 12 (credentials) + 7 (Three good things) + 5 (check-in) + 8 = 62, under 64.
  The existing budget test must still pass. Future SB-05 adds one backup reminder (63).

Android (`ReminderWorker` runs at fire time, so it decides then):
- Core `ShiftbloomTrust.kt`: `RosterState`, `ReminderClass` and `QuietReminders.fireMinute`,
  which calls `FirstWeek.eveningReminderMinute`.
- `reminders/ReminderScheduler.kt`: `ReminderKind` gets a `reminderClass` property. The values
  are:
  - `MORNING`, `WEEKLY_RECAP`, `GOOD_THINGS` and `STREAK`: `NON_URGENT`;
  - `CREDENTIAL` and `TRIAL_ENDING`: `ESSENTIAL`;
  - the others: `USER_TIMED`.
- `reminders/ReminderWorker.kt` (the `when` at lines 30-95):
  - for `NON_URGENT` kinds, before posting, compute `RosterState.at` from
    `container.rosterAndCommute()`. When it isn't `off`, don't post now; schedule a one-off at
    `QuietReminders.fireMinute` (or the next day's time when skipped), then re-arm the normal
    schedule as it does today;
  - `MORNING` and `WEEKLY_RECAP` gain the same move that `GOOD_THINGS` and `STREAK` already
    have.
- `reminders/ReminderResyncWorker.kt`: no change; it re-syncs after roster edits.

### Tests
- Core, both platforms (`ShiftbloomTrustTests.swift` and `ShiftbloomTrustTest.kt`), with the
  same cases written as a shared table in both:
  - night shift 19:00 to 07:00 with sleep 08:00 to 15:00:
    - at 22:00, `working`;
    - at 10:00 the next day, `sleeping`;
    - at 16:30, `off`;
    - a 13:00 check-in reminder moves to 16:00;
  - day shift 07:00 to 19:00, with sleep the night before:
    - at 12:00, `working`;
    - a 19:00 streak reminder, inside the commute and wind-down stretch, moves or skips by the
      rule;
  - stretch ends at 22:30: a 19:00 reminder skips (23:30 is past 23:00);
  - no roster: `off`, and times unchanged;
  - license reminder at 09:00 inside a sleep window: `essential`, fires at 09:00;
  - `RosterState.at` is `off` exactly when no busy stretch covers `now`, checked on every case.
- iOS: `NotificationBudget.worstCase < 64` (existing test); a new test that morning one-offs
  never exceed `checkInOneOffs`.
- Android `ReminderSchedulerTest.kt` and `ReminderTimesTest.kt`: a worker run for `MORNING`
  during a night shift's sleep posts nothing and enqueues the moved time; `CREDENTIAL` during
  the same window posts.

### Acceptance
- With a night roster, no check-in, streak, Three good things or recap notification arrives
  between shift start and planned wake time.
- License reminders arrive on their day whatever the roster.
- On iOS, pending requests never exceed the budget, checked by logging the count in a debug
  build after scheduling everything.

---

## SB-08. A shorter, honest paywall

### Behavior
**The first screen,** at default text size and at 200%, shows the following without
scrolling at default size:
1. Title "Your 12-week plan is ready" (personal) or "Try Shiftbloom free for 7 days" (no map
   result yet). The number of days comes from the offer (below).
2. The privacy line from SB-03.
3. The projection headline from SB-02 and the plan chart.
4. Both prices with equal weight, from the store product only.

**Benefits** are cut to four rows, then the always-free line:
1. "Sleep planned around every shift"
2. "Should I pick up this shift? Hours and pay"
3. "License and CE reminders"
4. "Your 12-week plan, a minute at a time"

This drops "Physician-written articles on stress and recovery", "Join nurses..." and the
care-points row from the nurse paywall.

**Always free:** `ShiftbloomFree.alwaysFreeLine` (0.1), never typed again in the view.

**The trial end date** is computed from the store offer: today plus the free phase's period.
If the offer has no free phase, the trial wording is hidden.

**Prices.** Never hard-coded:
- the nurse fallback prices are removed;
- until products load, the price rows show "Loading prices..." and the buy button is disabled;
- if loading fails, show "Prices couldn't be loaded. Check your connection and try again."
  with "Try again", and the Export and Delete buttons stay visible;
- the general app keeps its fallbacks unchanged.

**Cancel text** is platform-specific and sits below the buttons (Apple 3.1.2 terms stay there).

### Exact copy (nurse)
- Timeline:
  - "Today: full access, free."
  - "{Day 5 date}: we remind you the trial is ending."
  - "{End date}: your subscription starts at {price} a year unless you cancel before then."
    ("a month" for monthly)
- Terms, Android: "Free until {end date}. Then {price} a year, renewing until you cancel in
  Google Play. Cancel at least a day before {end date} and you won't be charged."
- Terms, iOS: "Free until {end date}. Then {price} a year, renewing until you cancel in your
  Apple ID settings. Cancel at least 24 hours before {end date} and you won't be charged."
- No trial: Android "{price} a year, renewing until you cancel in Google Play."; iOS "{price} a
  year, renewing until you cancel in your Apple ID settings."
- Dates use the device's medium date without the year ("Dec 18"), with the year added when it
  differs from this year.

### Files
- Core `ShiftbloomTrust`:
  - `TrialOffer.endDay(start: DayKey, unit:value:)`, where the iOS unit is day, week, month or
    year;
  - Kotlin `TrialOffer.endDay(start, isoPeriod)`, which parses `P7D`, `P1W`, `P1M` and `P1Y`
    with `java.time.Period.parse` and returns null for an unparseable period;
  - `TrialOffer.reminderDay(start, end) = end - 2 days`.
- iOS:
  - `App/SubscriptionManager.swift`: expose
    `trialPeriod(for id: String) -> (unit, value)?` from
    `product.subscription?.introductoryOffer` where `paymentMode == .freeTrial`.
  - `App/Views/PaywallView.swift`:
    - when `AppInfo.isNurse`, remove `monthlyFallback` and `yearlyFallback` (lines 113-114,
      general only);
    - `price(_:fallback:)` (line 138) gets a nurse path that returns nil;
    - the terms block at line 74 gets nurse branches with the copy above;
    - `PaywallBenefits` (line 181) gets the nurse four rows;
    - `TrialTimeline` (line 364) gets real dates;
    - add the always-free line and the Export and Delete buttons (SB-04).
  - Split each block into small subviews to keep the body small.
- Android:
  - `billing/SubscriptionManager.kt` `plansFrom` (line 290): add
    `freeTrialPeriod: String?` to `Plan`, the `billingPeriod` of the first zero-price phase of
    the trial offer.
  - `ui/screens/PaywallScreen.kt`:
    - `FALLBACK_*` and `NURSE_FALLBACK_SAVINGS` (lines 67-73) are general only;
    - the nurse shows the loading or error state instead;
    - the benefits list, the timeline, and the terms through new main keys
      `paywall_terms_trial_nurse`, `paywall_terms_nurse`, `paywall_timeline_day5_nurse`,
      `paywall_timeline_end_nurse`, `paywall_loading_prices_nurse` and
      `paywall_prices_failed_nurse`;
    - the four benefit keys `paywall_benefit_*_nurse`;
    - remove `paywall_plan_ready_join` from the nurse header.
  - `reminders/ReminderScheduler.kt` `scheduleTrialReminder`: fire on
    `TrialOffer.reminderDay`, not a fixed 5 days.

### Tests
- Core: `endDay` for `P7D`, `P1W`, `P3D`, `P1M` (Jan 31 to Feb 28 or 29, as `java.time` and
  Calendar both give), and an unparseable period, which gives null.
- Android `testNurse` `NursePaywallTest.kt`:
  - with fake plans `$49.99` yearly with `P7D`, and `$5.99` monthly:
    - the first screen shows both prices;
    - the timeline shows today plus 7 days;
    - the terms say "Google Play" and "canceled" never appears;
    - the always-free line equals `ShiftbloomFree.ALWAYS_FREE_LINE`;
  - with no plans loaded: "Loading prices..." and a disabled button, and no "$" anywhere on
    screen;
  - with a load error: the error line, Try again, Export and Delete;
  - 200% font scale: the prices are visible without scrolling. Use the existing large-text
    test helpers (`NurseLargeTextScreenshotTest`).
- Android `GeneralEditionTest`: the general paywall still shows its fallback prices before load.
- iOS: core tests for `endDay`. The paywall copy builders live in core (`PaywallCopy.terms(price:end:platform:)`)
  so they can be tested on Linux.

### Acceptance
- No nurse paywall code path can show a price that didn't come from the store.
- The trial end date matches the store's offer on a 3-day test offer.
- The always-free line on the paywall and the rows on the "Your Shiftbloom" home come from the
  same constant.
- California and federal auto-renewal rules: whether they apply to store-billed purchases
  still needs legal review (flagged by the plan). This spec doesn't decide it.

---

## SB-10. Simple mode and Time off

### Behavior
**Simple mode** is a Settings switch, off by default.
- When it is on, it hides:
  - the progress strip (plant, points, level bar, goal ring);
  - the streak row and the "Any small step" line;
  - the "+n care points" toast, the goal moment and its confetti;
  - level-up sheets;
  - the Your progress link.
- Everything else stays: the check-in, the plan, the shifts, reminders, Three good things,
  After a hard shift and What helps.
- Care events are still recorded, so turning it off shows the true total.
- Offer it once, on the first level-up sheet, with a text button.

**Time off** has a start and end date (inclusive), set in Settings. While today is inside it:
- The streak is paused, by the `time_off` rule in `tools/nurse_progress_engine.py`:
  - a day with points still counts;
  - a day without points neither breaks the streak nor uses a shield;
  - today is never "at risk".
- `nonUrgent` and `userTimed` reminders are quiet.
- License, trial and (later) backup reminders still fire.
- Today shows the Time off line.
- Ending it early is one button. Past ranges are kept, so the streak stays correct
  historically. Ranges are included in Export and cleared by Delete.

### Exact copy (nurse)
- Settings switch: "Simple mode", with footer "Hide the plant, points and streak."
- Level-up sheet offer: "Prefer it simpler? You can hide the plant and points." with buttons
  "Keep it" and "Hide them".
- Settings row: "Time off", with footer "Pause your streak and quiet reminders while you're
  away. License reminders stay on."
- Date pickers: "From" and "To"; buttons "Save" and "End time off now".
- Today line: "Time off from Dec 20 to Jan 10. Your streak is paused and reminders are quiet."
  (medium dates without the year; with the year when the range crosses into a new year and it
  is ambiguous)

### Files
- Engine (done in this pass):
  - `progress(events, today, goal, time_off=())` and `on_time_off` in
    `tools/nurse_progress_engine.py`;
  - golden `timeOffCases` in `evidence/golden/nurse_progress_cases.json`.
  - The existing `cases` are byte-identical in content, so the existing tests are unaffected.
- iOS:
  - `Sources/BurnoutGuardCore/NurseProgress.swift` `progress(events:today:goal:)` (line 178):
    add `timeOff: [TimeOffRange] = []` and a `TimeOffRange(start: DayKey, end: DayKey)`
    (Codable).
  - `Sources/BurnoutGuardCore/CheckInStore.swift`: add `timeOff: [TimeOffRange]` to the stored
    data, so it is exported and cleared with everything else. Left out of the encoding when
    empty, like `careEvents`.
  - `App/AppModel.swift`:
    - `simpleMode` in UserDefaults (key `careSimpleMode`);
    - `timeOff` saved through the store;
    - `careProgress` (line 858) passes `timeOff`;
    - reminder planning skips quiet kinds on time-off days. The iOS one-offs are already
      per-day, and a repeat is replaced by one-offs while a range is in the next 7 days.
  - `App/Views/CareProgressViews.swift` `CareProgressStrip` (line 12): hidden when simple.
    `App/Views/CareCelebrationViews.swift` `CareCelebrationLayer` (line 80) doesn't run.
    `LevelUpSheet` (line 345) gets the offer.
  - `App/Views/SettingsView.swift`: a "Simple mode" toggle and a "Time off" row opening a new
    `App/Views/TimeOffView.swift`.
  - `App/Views/NurseTodayView.swift`: the Time off line.
- Android:
  - Kotlin core `NurseProgress.kt` `progress(events, today, goal)` (line 149): add
    `timeOff: List<TimeOffRange> = emptyList()`.
  - `data/NurseProgressRepository.kt` `NurseProgressRecord` (line 24): add
    `simpleMode: Boolean = false` and `timeOff: List<TimeOffRange> = emptyList()`, with keys
    `simpleMode` and `timeOff` (JSON). Include both in `DataExport`.
  - `ui/screens/ProgressScreens.kt`: `ProgressStrip` (line 522), `CareMomentsHost` (line 620),
    `GoalMoment` and `Confetti` (lines 725 and 844) and `LevelUpSheet` (line 876) respect
    simple mode, and `LevelUpSheet` gets the offer. `CareGoalSettings` (line 1202) adds the
    Simple mode switch and the Time off row.
  - New `ui/screens/TimeOffScreen.kt`.
  - `NurseProgressApp.kt` passes `timeOff` to `progress`.
  - `reminders/ReminderWorker.kt`: before posting a `NON_URGENT` or `USER_TIMED` kind, skip it
    when today is on time off.
  - Strings: new main keys `settings_simple_mode_nurse`, `settings_simple_mode_footer_nurse`,
    `levelup_simple_offer_nurse`, `levelup_keep_nurse`, `levelup_hide_nurse`,
    `settings_time_off_nurse`, `settings_time_off_footer_nurse`, `time_off_from_nurse`,
    `time_off_to_nurse`, `time_off_end_now_nurse` and `today_time_off_nurse`
    ("Time off from %1$s to %2$s. Your streak is paused and reminders are quiet.").

### Tests
- Golden, both platforms:
  - read `timeOffCases` (9 cases, listed in the last section) and match every field exactly;
  - Swift in `Tests/BurnoutGuardCoreTests/NurseProgressTests.swift`, Kotlin in
    `android/core/src/test/kotlin/com/burnoutguard/core/NurseProgressTest.kt`.
- Android `testNurse` `NurseSimpleModeTest.kt`: with simple mode on, Today has no plant, points,
  ring or streak node; a check-in shows no toast; a level-up shows no sheet; the check-in card
  is first. With it off again, the total is the same as if it had never been on.
- Android `NurseTimeOffTest.kt`:
  - inside time off, a `STREAK` worker run posts nothing and a `CREDENTIAL` run posts;
  - the Today line reads exactly "Time off from Dec 20 to Jan 10. Your streak is paused and
    reminders are quiet." for Dec 20 to Jan 10;
  - export contains `timeOff`, and Delete clears it.
- iOS core: `CheckInStore` round trip with `timeOff`; export contains it.

### Acceptance
- A nurse on a 3-week break comes back with her streak intact, and got no streak or check-in
  notifications while away, but did get a license reminder that fell in the break.
- Simple mode leaves no plant, points, streak or confetti anywhere in the nurse app.

---

## SB-15 (small part). Reset for 1 minute

### Behavior
- The "Only have a minute?" link under Your next step becomes "Reset for 1 minute" and opens
  the existing one-minute breathing.
- Finishing it records a `session` care event (10 points, the existing cap of 2 a day) and
  the breathing log day (used by What if), as today.
- It never changes the projection. The projection's dose is only the plan's practice days
  setting (`dose = min(daysPerWeek / referenceDaysPerWeek, 1)` in `project()`). No logged
  session of any length feeds it, now or in future features. Future practice-day counts must
  require a full guided session, not the 1-minute reset.
- Optional source line, only where a short break is suggested: "Short breaks of up to 10
  minutes gave a small boost in energy and a small drop in fatigue (Albulescu et al., 2022)."
  This matches `microbreaks-vigor` and `microbreaks-fatigue` in `evidence/evidence.json`.

### Files
- iOS:
  - `Sources/BurnoutGuardCore/ShiftbloomFirstWeek.swift:191` `oneMinuteLink` becomes "Reset
    for 1 minute";
  - `App/Views/NurseTodayView.swift:224` uses it.
- Android: in `src/main`, `next_step_one_minute` is used only by the nurse Today, so a nurse
  override "Reset for 1 minute" is enough.

### Tests
- Core, both platforms:
  - `project()` with the same plan and a breathing log of 0 or 30 days gives an identical
    projection (the API takes no log, which the test documents);
  - a 1-minute finish adds exactly one `session` event.
- Android `NurseFirstWeekTest`: the link text is "Reset for 1 minute".

### Acceptance
The link says "Reset for 1 minute". Finishing it adds 10 care points (unless capped), and the
Where you could be numbers are unchanged before and after.

---

## Rollout order

1. **First build** (can ship alone): SB-04 step 1 (Export and Delete on the paywall), SB-01,
   SB-03, SB-06a and SB-15.
2. **Second build:** SB-02a, SB-04 home, and SB-08 (they share the always-free constant and
   the projection function).
3. **Third build:** SB-02b, SB-06b and SB-10.

Each build:
- runs the full Android verify and the core Swift tests;
- regenerates the nurse store screenshots and frames when a framed screen changed;
- gets a TestFlight and Play closed-testing pass with real nurses for SB-02 and SB-06b before
  release.

Before the first build ships:
- the network audit (SB-03);
- the physician's approval of the nurse article change (SB-01).

Before the SB-02b copy ships: the evidence gate (SB-02).

---

## Next (not in this release)

- **SB-05:** a backup file and restore, all on the phone. PBKDF2-SHA256 and AES-GCM, a
  passphrase by default, and replace-only restore in v1. It uses the last free notification
  slot on iOS.
- **SB-06c:** day-off check-in branching with a renormalized day strain and parity tests; the
  roster headers ("On shift", "Day off"); the mid-shift nudge; the recap on the first day off.
  Body-pain notes wait until after this.
- **SB-07:** After a hard shift chips, "Finish now" and My support contacts. The Taylor 2022
  and Ong 2025 entries must be added to `evidence.json` before any source line.
- **SB-09:** a Shifts tab that holds the roster, sleep, pay and license tools, with one "See
  plans" row for free users.
- **SB-11:** Should I pick up this shift?, as a two-column card with "Add it and plan my
  sleep". Then the overtime presets, checked against the Labor Code and Wage Order 5.
- **SB-12:** My work record, an on-phone PDF and CSV of missed breaks and late stays, with
  "entered on" timestamps.
- **SB-13:** role and setting after the snapshot, with no patient-load percentile for
  long-term care or LPNs.
- **SB-14:** the sleep planner defaults to the next rostered shift. The recovery-day copy waits
  for sources.
- **SB-16 (remainder):** "Renewal class booked" and an audit PDF, then attachments, then
  multiple states. Keep the 90/30/7 reminders.
- **Also:** weekly streaks (SB-10 part 2), the 1/5/full session lengths and one frequency
  setting (SB-15 remainder), and the Redeem link on the paywall (SB-08 remainder).

---

## What this pass changed outside docs/

All are regenerated with the scripts named. The existing golden keys are unchanged in content,
so the current Swift and Kotlin suites pass as they are. This pass ran the core Swift tests and
Kotlin `:core:test`.

1. `tools/nurse_map_engine.py`:
   - new `STANDARD_PLAN_DAYS = 3`, `round_half_away`, `trial_range`, `projection_summary` and
     `level_note`;
   - `project()` is unchanged.

   `evidence/golden/nurse_map_cases.json` is regenerated with new keys:
   - `standardPlan`: `{"daysPerWeek": 3, "changes": []}`;
   - `trialRange`: `{"low": 3, "high": 28}`;
   - `projectionSummaryCases` (10):
     - one per existing projection case (`typical-3-days`, `heavy-all-changes`,
       `breaks-only-daily`, `no-practice-hours`, `unavailable-changes-ignored`, `floor-clamp`,
       `severe-unknowns`);
     - three new ones on the standard plan (`typical-standard-plan`, `bumped-standard-plan`,
       `severe-standard-plan`). For example, `typical-standard-plan`: start 50, plan 42 (36 to
       48) at week 12, program 34 (22 to 47).
   - `levelNoteCases` (12): score and percentile pairs around 35, 50, 75 and the 75th
     percentile bump. For example, 38.0 and 75.2 gives level 3, score level 2, bumped,
     "75 of 100".
2. `tools/nurse_progress_engine.py`: new `on_time_off` and a `time_off` argument to `progress`.
   `evidence/golden/nurse_progress_cases.json` is regenerated with a new key `timeOffCases` (9):
   - `time-off-gap-paused`;
   - `time-off-active-days-count`;
   - `time-off-today-not-at-risk`;
   - `time-off-keeps-shields`;
   - `time-off-gap-after-ends-breaks`;
   - `time-off-shield-after`;
   - `time-off-two-ranges`;
   - `time-off-empty-is-unchanged`;
   - `time-off-future-range-ignored`.
3. `tools/nurse_tools_engine.py`: the sample credential names are now "RN license", and case
   `rn-licence-on-track` is now `rn-license-on-track`. `evidence/golden/nurse_tools_cases.json`
   is regenerated; only those three strings changed.
4. Content:
   - `content/nurse/articles.json` has its own "What burnout is" that names Shiftbloom.
   - `tools/build_content.py`: an own article with a reused id takes the reused one's place.
   - `evidence/evidence.json`: "honour" becomes "honor" in `the-pause-code-blue`.
   - `python3 tools/build_content.py --bump` (version 202612111416),
     `python3 tools/make_content_fixtures.py` and `--check` all pass.
   - This regenerated the four built-in content files and the signed fixtures under
     `evidence/golden/content/`.
