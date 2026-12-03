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
| Icon | off-white shield, teal wave, teal background | the same shield and wave on deep blue (#2B5C8A light, wave #2B5C8A); never a red cross (protected emblem) |

Prices are the same ($9.99 a month, $99 a year, 7-day free trial).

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
