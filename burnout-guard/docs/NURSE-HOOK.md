# Nurse Burnout Guard: why it's worth paying for

Nurse app only (`Edition.NURSE`). Three parts:
1. A free **burnout snapshot** before the paywall. In two minutes a nurse sees where they
   stand and where they could be in 12 weeks.
2. A **personal paywall** built from that snapshot: "Your 12-week plan is ready".
3. A new paid feature, the **shift sleep planner**: when to stop caffeine, wind down,
   sleep and wake around each shift, plus night-shift extras. It is backed by five published
   studies and can set reminders.

The general app is unchanged. Wording rules of PRODUCT-v2/v3 and NURSE-MAP apply: no em
dashes, no diagnosis, no health claims, no promises.

## Why (research, December 2026)

- **Show the personal result before the price.** Subscription app teams report that a
  personal result or plan shown just before the paywall raises trial starts. Noom's
  projected date is the best-known example. Airbridge also names ignoring onboarding answers
  on the paywall as a common mistake. These are vendor and agency reports, not
  controlled studies, so measure it ourselves.
  ([RevenueCat on Noom](https://www.revenuecat.com/blog/growth/app-value-paywall),
  [Airbridge](https://www.airbridge.io/en/blog/5-steps-app-onboarding-before-the-paywall))
- **Most trials start on day 0**, so the first session decides
  ([RevenueCat State of Subscription Apps 2025](https://www.revenuecat.com/state-of-subscription-apps-2025)).
- **Hard paywalls convert better than freemium.** The 2026 median Day-35 trial-to-paid
  rate was 10.7% for hard paywalls and 2.1% for freemium, with the same one-year retention.
  **Longer trials** (17 to 32 days) converted at 42.5%, against 25.5% for trials under 4 days
  ([RevenueCat 2026](https://www.revenuecat.com/blog/growth/subscription-app-trends-benchmarks-2026)).
  The app keeps its hard paywall. A 14-day trial is worth an A/B test, but it is a store
  setting, not a code change here.
- **Nurses pay for shift sleep help.** SleepShift (US$39.99 a year), ShiftRhythm and
  AfterShift all sell sleep plans around shifts. None of them tie the plan to burnout.
- **Nurses use what fits in a busy day and reminds them.** Studies of nurses using
  wellbeing apps report too little time for daily practice and ask for reminder
  notifications ([MDPI Healthcare 2025](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC12523357/);
  [Nottingham repository](https://nottingham-repository.worktribe.com/index.php/OutputFile/24716885)).

What stays free, always: the snapshot (once, before subscribing), the level-4 line
"If you are in crisis ... call or text 988" with its call button, and the wellness disclaimer.

## 1. The free burnout snapshot

### Flow (nurse app, no access)

Onboarding -> **Snapshot intro** -> the map's two question pages (existing, NURSE-MAP §5.2)
-> **Snapshot** -> "Start my 12-week plan" -> paywall (personal, part 2).
"Not now" on the Snapshot -> the first check-in (existing flow), then the paywall as today.
"Skip for now" on the intro -> the first check-in (existing flow).

Only users with no access and no saved map result see the intro, once. Users with access
are unchanged; they reach the map from Today as before. The snapshot is saved as an
ordinary map result, so it is the first dot on the map and in history.

Snapshot intro:
- Title "See where you stand"
- Body "Two minutes: a few questions about your work and how you've been feeling. You'll
  see where your answers sit compared with nurses across the US, and where you could be
  in 12 weeks. Free, and it stays on your phone."
- MAP illustration. Buttons: "Start" (primary), "Skip for now" (text button).

### The Snapshot screen

Title "Your burnout snapshot". Top to bottom, reusing the existing map pieces:
1. The map plot (compact) with the user's dot.
2. The level card (§8 wording). Level 4 also shows the 988 line and call button.
3. One sentence: "Your work pattern is heavier than about {pct}% of US nurses'." where
   pct = round(percentile). If pct < 50 use "Your work pattern is lighter than about
   {100 - pct}% of US nurses'."
4. "Where you could be in 12 weeks": the existing projection chart with the plan set to
   **5 practice days a week and no work changes** (`project(model, profile, answers, 5, [])`).
   Above the chart, one line:
   "If nothing changes: about {S0}. Practicing 5 days a week: about {plan12} by {date}."
   where S0 and plan12 are rounded scores and date = today + 84 days, as a medium date
   ("Feb 27"). Under the chart, the existing disclaimer text, unchanged.
5. "What helps most for you": the top 3 rows of What helps (§10), using the existing row.
6. Primary button "Start my 12-week plan". Secondary "Not now".

Accessibility: the chart's existing summary, plus the sentence in item 3 as text.

## 2. The personal paywall

When the nurse app shows the paywall and a map result exists, the header is replaced.
Use the latest result and project with the user's saved plan if they have one, otherwise
5 days and no changes.

- Title: "Your 12-week plan is ready". The trial or subscribe title moves down to be
  the button's caption area; the button texts are unchanged.
- A short summary card with a small two-line chart (none and plan lines only, no band):
  "Level {startLevel} now. With your plan, about Level {planEndLevel} by {date}."
  If planEndLevel == startLevel and plan12 < S0 (rounded): "Level {n} now. With your plan,
  about {plan12} of 100 by {date}, down from {S0}." If plan12 >= S0 (a saved plan with
  0 days and no changes): "Level {n} now. Add practice days to your plan to see where it
  could take you."
- "Your plan": the first 3 steps of `plan_for(level)` as rows (step titles from NURSE-MAP §3).
- Benefits list (nurse), in this order:
  1. "Your 12-week plan, with guided sessions that get stronger as you need them"
  2. "Shift sleep planner: when to sleep, nap and stop caffeine around every shift"
  3. "One-minute check-in that fits around any shift" (existing)
  4. the remaining existing benefits, unchanged, minus duplicates.
- Trial timeline, prices, terms, restore: unchanged.

Without a map result the paywall keeps today's header, with benefits 2 and then
the existing ones (benefit 1 needs a plan, so leave it out).

## 3. The shift sleep planner (subscribers)

Reference: `plan()` in tools/shift_sleep_engine.py. Golden cases in
evidence/golden/shift_sleep_cases.json must match exactly (whole minutes, same item
order, invalid cases rejected). Core types: `ShiftSleepPlanner.plan(kind, start, end,
commute) -> ShiftSleepPlan(length, sleepStart, sleepEnd, items: [(id, minute)])`, with
minutes counted from midnight of the shift's start day (may be negative or 1440+).

Rules (constants in the engine):
- Shift length = (end - start) mod 1440, or 1440 if zero. It must be 4 to 16 hours,
  otherwise the result is invalid. The UI says "Shifts of 4 to 16 hours only."
- Commute is clamped to 0..180 minutes.
- Day shift: wake = start - commute - 60; sleep = wake - 420.
- Evening or night shift: sleep = end + commute + 30; wake = sleep + 420.
- caffeineCutoff = sleep - 360; windDown = sleep - 30.
- Night shift adds `nap` (at start + length/2, integer division) and `sunglasses` (at end).
- Night shift, or any shift of 12 hours or more, adds `driveCheck` (at end).
- Sort by minute, ties in this order: shiftStart, nap, shiftEnd, sunglasses, driveCheck,
  caffeineCutoff, windDown, sleep, wake.

### Screen "Plan sleep around a shift"

Entry points: a card on Today under the burnout map card, with title "Plan sleep around
your next shift" and line "When to stop caffeine, wind down and sleep." A row in Library
under "Shifts and staffing", with the same title.
Without access, the card opens the paywall.

Inputs (remembered between visits):
- "Shift" segmented: Day / Evening / Night. Default: the last check-in's shift if it was
  one of these, else Day. Default times: Day 07:00 to 19:00, Evening 15:00 to 23:00,
  Night 19:00 to 07:00.
- "Starts" date and time. Default: the next occurrence of the default time.
- "Ends" time, shown as "next day" when it is on the following day.
- "Commute" stepper, 0 to 120 minutes in steps of 5, default 30. Text: "{n} min commute".

Output: a vertical timeline. Each row shows the time (short time, plus "the day before"
or "next day" when it is not on the start day), an icon, the title and one line. A row
with a source has a source line that opens the evidence entry. Night-shift `nap` shows
"On a break" in place of a time.

| id | Title | Line | Evidence |
| --- | --- | --- | --- |
| shiftStart | "Shift starts" | none | none |
| nap | "Nap on a break, if your unit allows" | "In studies of night workers, a planned nap on shift lowered sleepiness. Expect a few groggy minutes after." | night-shift-naps |
| shiftEnd | "Shift ends" | none | none |
| sunglasses | "Sunglasses on the way home" | "Night shift nurses slept better in the day when they cut morning light on the way home." | morning-light-nurses |
| driveCheck | "Too sleepy to drive? Nap first or get a ride" | "After a run of 12-hour night shifts, nurses drove less safely in a simulator." | night-shift-driving |
| caffeineCutoff | "Last caffeine" | "Caffeine even 6 hours before bed disturbed sleep in a study." | caffeine-six-hours |
| windDown | "Start winding down" | "Dim the lights and put your phone away." | none |
| sleep | "Sleep" | "Aim for at least 7 hours." | seven-hours-sleep |
| wake | "Wake up" | none | none |

Above the timeline, a summary: "Sleep {sleepStart} to {sleepEnd}. Last caffeine {cutoff}."

Reminders, under the timeline: two switches, "Remind me when to stop caffeine" and
"Remind me to wind down". Each schedules one local notification for the shown time
(skipped, with "That time has passed." under the switch, if it is in the past). They
replace any earlier planner reminder of the same kind (fixed ids). Titles and bodies:
- "Last call for caffeine" / "Stopping now protects your sleep after this shift."
- "Time to wind down" / "Sleep is in 30 minutes. Dim the lights and put your phone away."
If notifications are off: "Couldn't set a reminder. Notifications may be turned off."

Footer: "General sleep tips from published research, not medical advice. If you are
often too sleepy to function or drive, talk with your doctor."

Data: the last inputs and reminder switches are stored on the phone, included in Export,
cleared by Delete. Nothing is sent anywhere.

## Store listing (nurse)

Add to the description's feature list: "A free burnout snapshot: see where you stand
compared with nurses across the US, and where you could be in 12 weeks." and "A shift
sleep planner: when to stop caffeine, wind down and sleep around every shift, from
published sleep research."
