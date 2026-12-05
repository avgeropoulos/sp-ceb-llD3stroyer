# Nurse Burnout Guard

A second app built from the same code as Burnout Guard. `Edition.current = NURSE`
(set once at start-up, before anything else) switches the built-in content
(`content-nurse.json`), the content update address, and the nudge wording. Everything
else in this document is the app layer's job. The wording rules of PRODUCT-v2.md and
PRODUCT-v3.md apply.

## Identity

| | Burnout Guard | Nurse Burnout Guard |
| --- | --- | --- |
| Name on screen | Burnout Guard | Nurse Burnout Guard |
| iOS bundle id | com.burnoutguard.app | com.burnoutguard.nurse |
| iOS products | com.burnoutguard.app.monthly / .yearly | com.burnoutguard.nurse.monthly / .yearly |
| Android application id | com.burnoutguard.app | com.burnoutguard.nurse |
| Play product | burnout_guard_premium (monthly, yearly) | burnout_guard_premium (monthly, yearly) in its own Play listing |
| Test builds release tag | burnout-guard-android-test | nurse-burnout-guard-android-test |
| Icon | cream shield on a teal gradient, with a heartbeat that settles into a calm wave | a cream heart with the same heartbeat-to-calm line in berry (#8E3B66), on a berry-to-apricot gradient, with a small apricot sparkle; never a red cross (protected emblem). Both are drawn by `tools/make_icons.py`, with iOS dark and tinted versions and an Android themed icon |
| Colours | teal accent, warm orange, off-white page | berry accent #8E3B66 (dark #EFA6C8), apricot #B4532A (dark #F2B38C), blush-ivory page #FBF5F3 (dark #19131A), plum text #2B1F27; every text colour at least 4.5:1 on page and cards |
| Type | system font | Android: Nunito (SIL Open Font License, licenses/Nunito-OFL.txt), bundled in the nurse flavor only; iOS: the rounded system design, so Dynamic Type keeps working |
| Research findings | none | "Good news" and "Hard truths" cards (tools/nurse_findings.py, evidence/nurse-map/findings.json) on What the research shows, and one a day on Today |

Prices: **$6.99 a month or $59.99 a year** (7-day free trial). Burnout Guard stays at $9.99 and $99.

Every place the app shows its own name uses the edition's name: onboarding welcome title,
paywall headline ("Try Nurse Burnout Guard free for 7 days" / "Subscribe to Nurse Burnout Guard"),
disclaimer ("Nurse Burnout Guard offers general wellness education. ..."), notifications, About.

Onboarding welcome text (nurse): "A one-minute check-in for nurses, made to fit around any shift."
second line unchanged ("Five quick questions each morning..." becomes "A few quick questions each day,
whenever you wake up. Over time, the app notices patterns in your own answers and offers one gentle
nudge a day.").

## Check-in (nurse): six steps

Steps 1 to 4 unchanged (sleep, energy, mood, body). New step 5, title "Yesterday's shift":
1. "Did you work a shift yesterday?" Day off / Day shift / Evening shift / Night shift (required).
2. Only if a shift was worked, three optional questions (tapping a selected answer again clears it):
   - "How long was it?" 8 hours or less / About 10 hours / 12 hours or more
   - "Did you get a real meal break?" Yes / No  (stored in `tookLunchBreak`)
   - "Did you stay late?" Yes / No
   Helper line under the first: "Optional. They help the app notice runs of long shifts and missed breaks."
Step 6, "Yesterday's recovery": only the downtime question (the lunch question is not shown, because
the meal break was asked on step 5). Editing today's check-in pre-fills everything. Choosing "Day off"
clears the three shift details.

The general app keeps its five steps and its lunch question exactly as now.

## Nudges

Core already words them for nurses. New action `BREAK_REMINDER` / `breakReminder`:
button "Remind me in 4 hours"; schedules one local notification 4 hours from now,
title "Time for a break", body "If you can, step away for a few minutes: food, water, a breath.";
after scheduling show "Reminder set for {time}." or, if notifications are off,
"Couldn't set a reminder. Notifications may be turned off."

## Patterns (Trends "What your check-ins show")

- NightShiftRun(n): "{n} night shifts in a row."
- MissedBreaks(missed, shifts): "Meal break missed on {missed} of your last {shifts} shifts."
- LongShiftRun(n): "{n} shifts of 12 hours or more this week."

## What if

Lunch card (nurse): title "Take a real meal break", description "Step away from the unit for a real
meal break on shift.", steppers "Shifts a week with a break now" / "Shifts a week you'd aim for".
Everything else unchanged.

## Week in review (nurse additions)

After "Check-ins": "Shifts worked: {shiftsWorked} (nights: {nightShifts}, 12 hours or more: {longShifts})"
when shiftsWorked > 0, and "Stayed late: {stayedLateShifts} of {shiftsWorked} shifts" when shiftsWorked > 0.
The lunch row reads "Meal breaks: {lunchBreakDays} of {lunchAnswered} shifts answered".
Focus text for lunch (nurse): "Take a real meal break on two more shifts."

## Careers and Library

- Careers: no field picker; always the Nursing findings (`forField("Nursing", "career")`).
- New evidence topic `shifts`, heading "Shifts and staffing", shown after "How common it is".
- Settings "What would be shared" field picker: preset to Nursing in the nurse app.

## Sources wording (both apps)

Header becomes: "Every number in this app comes from a published source that was read and checked.
Last checked {checkedOn as a date}." The per-source line becomes "Read in: {source}." (no date),
because sources were checked on different days.

## Data

New optional check-in fields `shift`, `shiftLength`, `stayedLate` (core). They are exported with the
rest and deleted with the rest. Android: Room schema version 2 with an automatic migration from 1
(test builds with real data are installed), never destructive.

## Shift-neutral wording (nurse)

Nurses check in whenever they wake up, so the nurse app avoids "morning": reminder
"A daily reminder?" / "Remind me each day", notification "Time for your check-in" /
"A few quick questions. About a minute.", Today "Hello" and "Today's check-in", streak
"{n} days in a row", energy question "How is your energy right now?", paywall benefit
"One-minute check-in that fits around any shift".

## Nurse pricing on the paywall

Fallback prices (shown only if the store hasn't loaded): monthly "$6.99", yearly "$59.99".
The yearly row's note is computed from the store prices: "Save {p}% · {yearly/12} a month,
billed yearly", where p = roundHalfAway(100 * (1 - yearly / (12 * monthly))). With US prices
that is "Save 28% · $5.00 a month, billed yearly". Fallback when products haven't loaded:
"Save 28% · $5.00 a month, billed yearly". Burnout Guard keeps "About two months free · ...".
The renewal sentence uses the selected plan's price as now.

## Unwind (nurse app only)

A card on Today, below the nudge card or the check-in prompt and above the streak line:
title "Unwind for a minute", sub-line "Three light games for a short break. No scores to beat.",
and three rows that each open a full-screen game:

1. **Bubble pop** ("Pop drifting bubbles for a minute.")
   - `BubbleRound` (60 seconds). Soft pastel bubbles (theme accent, warm and a light blue, about 60% opacity),
     50 to 90 points wide, appear at random positions along the bottom about every 0.7 s and drift up over
     6 to 9 s with a gentle sway; tapping one pops it (quick grow-and-fade, light haptic) and counts it.
   - Top line: "Popped: {n}" and the seconds left.
   - Reduce Motion / remove animations: bubbles fade in at random places and stay still until popped
     or after 4 s.
   - End: "Nice break. You popped {n} bubbles." with "Again" and "Done".
2. **Calm match** ("Find the six pairs.")
   - `MatchGame(seed)` with a new random seed each game.
   - 3 columns x 4 rows. Card back in the accent colour; faces show one of six calm symbols, by pair
     id 0 to 5: leaf, moon, sun, water drop or wave, star, cloud.
   - After a mismatch, wait 0.8 s, then `hideMismatch()`.
   - Line: "Moves: {moves}".
   - End: "All six pairs in {moves} moves." with "Again" and "Done".
   - Accessibility labels: "Card {i}, face down" / "Card {i}, {symbol name}" / "{symbol name}, matched".
3. **Breathing garden** ("Hold to breathe in, let go to breathe out. Each breath grows a flower.")
   - `BreathGarden`. A large round button. While held: "Breathe in..." and the circle slowly grows.
     After release: "Breathe out..." and it shrinks.
   - A row of 6 flower slots fills as `flowers` increases. A release shorter than 2 s shows
     "Try holding a little longer." for a moment.
   - End: "Six slow breaths. Nicely done." with "Done".
   - Completing the garden records today in the breathing log, like the breathing exercise, so it counts
     for the What if breathing estimate.

Nothing from the games is saved except the breathing-log day. No scores, streaks or leaderboards. No health
claims anywhere in the games.
