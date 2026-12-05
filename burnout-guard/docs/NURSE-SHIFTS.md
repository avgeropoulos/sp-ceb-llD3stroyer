# Nurse Burnout Guard: My shifts and Three good things

Nurse app only, for subscribers. Wording rules of PRODUCT-v2/v3 apply: no em dashes, no
diagnosis, no promises. Everything stays on the phone, is included in Export and is
cleared by Delete.

## 1. My shifts (Sleep tab)

Nurses get their roster weeks ahead. They enter it once, and the app plans sleep around
every shift and warns about the patterns that research links with fatigue.

### Engine

Reference: `schedule()` in tools/shift_sleep_engine.py. Golden cases are in
`scheduleCases` of evidence/golden/shift_sleep_cases.json, and Swift and Kotlin must match
them exactly. Input: shifts `{day, kind, start, end, commute}`, where day 0 is today, with
at most one shift per day. Output, sorted by day:
- each shift with its `plan` (the existing planner);
- `nightRuns`: 3 or more night shifts on consecutive days, as `{firstDay, nights,
  restMinutes}`. restMinutes is the time from the run's last shift end to the next shift
  start, or null if there is no later shift;
- `quickReturns`: 11 hours (660 minutes) or less between one shift's end and the next
  shift's start, as `{fromDay, toDay, gapMinutes}`;
- `overlaps`: a shift that starts before the previous one ends, as `{fromDay, toDay}`.

### Screen

At the top of the Sleep tab, above the planner, a card "My shifts":
- A strip of the next 14 days (today first). It scrolls sideways and shows 7 days at a time.
  Each day is a rounded tile with the weekday letter, the date number, and the shift as an
  icon and short label: sun "Day", sunset "Eve", moon "Night", or "Off" in secondary text.
  Today's tile has an outline in the Sleep ink.
- Tapping a day opens a small sheet: "Day", "Evening", "Night", "Off" (segmented), then
  start and end times prefilled from the planner's default times for that kind (or that day's
  saved times), and "Save". "Off" removes the shift. The commute is the planner's commute.
- Under the strip, the **next shift** line: "Next: Night, Tue 7:00 PM. Sleep 8:00 AM to
  3:00 PM, last caffeine 2:00 AM." Tapping it loads that shift into the planner below (its
  kind, date, times).
- Alerts under that line, one row each, in the Today tint with the Today ink icon:
  - Night run: "{n} nights in a row from {weekday}. Fatigue tends to build by the second and
    third night." with source line (night-run-fatigue). If restMinutes is not null and is
    less than 3300 (55 hours): add "Only {h} hours off after. A longer break after a run
    of nights went with less exhaustion." (rest-after-nights), where h = restMinutes / 60
    rounded down.
  - Quick return: "Only {h} hours between {weekday} and {weekday} shifts. Short gaps
    between shifts are linked with shorter sleep and fatigue." (quick-returns; h rounded
    down; if under 1 hour say "less than an hour").
  - Overlap: "{weekday}'s shift starts before the one before it ends. Check the times."
- A switch "Remind me before each shift" (off by default). When on, for every scheduled
  shift in the next 14 days whose times are still ahead, schedule the caffeine and
  wind-down reminders (the planner's texts), replacing any set earlier by this switch. Turning it off
  cancels them. Reschedule whenever the schedule changes. Use fixed id ranges so they do not
  clash with the planner's two single reminders.
- An empty strip shows the line "Add your next shifts to plan sleep around each one."

The planner below defaults to the next scheduled shift, if there is one.

Check-in: when yesterday has a scheduled shift, the check-in's "Did you work a shift
yesterday?" is preselected from it (Day, Evening or Night; "Off" is not preselected).
The user can change it.

Storage: shifts keyed by calendar date (not day offset) with kind, start and end. Days
before today are dropped when loading.

## 2. Three good things (My plan tab)

A short evening reflection that has been studied in healthcare workers.

Card on My plan, below "Your plan", titled "Three good things". The line under the title:
"Each evening, write down three things that went well today, and why. It takes about two
minutes." Then:
- If tonight's entry is not done: button "Write tonight's three". If it is done: "Done
  for today" with a check, and "Edit".
- A count: "{n} good things noted in the last 30 days" (hidden when 0).
- Source line: three-good-things-hcw. "See the research" opens the Sources entries
  three-good-things-hcw and three-good-things-nurses-rct.
- Reminder switch "Remind me each evening" with a time (default 21:00). It schedules a
  daily notification: title "Three good things", body "What went well today? Two minutes
  is enough." Tapping it opens the entry screen.

Entry screen (sheet), title "Three good things":
- Three numbered fields, each with a one-line text field "What went well?" and a smaller
  optional field under it "Why did it happen?". Up to 200 characters each.
- Prompt chips under the first empty field, to tap when stuck (they fill the field):
  "A patient or family thanked me", "A colleague helped me", "I took a real break",
  "Something made me laugh", "I did something well".
- "Save" (enabled when at least one field has text). Saving stores entries for that date:
  `{date, items: [{what, why}]}`. One entry per date; editing replaces it.
- Under Save: "Only you can see these. They stay on your phone."
- A "Past entries" list (newest first, last 30 days) under the card on My plan, behind a
  "See past entries" row.

The Today tab's "Your next step" stays the plan's first step. After 18:00, if tonight's
three good things are not done, the Today tab adds a small row under the quick tiles:
"Three good things tonight?" with a "Write" button.

## 3. Store listing (nurse)

Add to WHAT YOU GET: "My shifts: enter your roster once to get a sleep plan and reminders
for every shift, with a heads-up about long runs of nights and short gaps between shifts"
and "Three good things: a two-minute evening reflection studied in healthcare workers".
