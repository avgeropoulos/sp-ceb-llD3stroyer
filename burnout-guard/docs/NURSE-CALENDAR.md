# Nurse Burnout Guard: your calendar, and milestones

This applies to the nurse app only, for subscribers. The wording rules of PRODUCT-v2/v3 apply:
no em dashes. Nothing leaves the phone. Calendar event titles are read on the phone to
show the import preview, and they are never stored.

Reference: tools/nurse_calendar_engine.py. Swift and Kotlin must match
evidence/golden/nurse_calendar_cases.json exactly.

## 1. Import shifts from your calendar (My shifts)

Many nurses already have their roster in their phone calendar, from hospital scheduling
systems or scheduling apps. Add a row under the My shifts strip: "Import from your
calendar".

1. Ask for calendar read access, with the reason shown by the system: "Nurse Burnout Guard
   reads your calendar only to find your shifts. Nothing is sent anywhere." If access is
   refused, show "Calendar access is off. You can turn it on in Settings." with a button
   that opens the app's settings.
2. Choose which calendars to read. All are ticked the first time, and the choice is
   remembered by calendar id.
3. Read the events that start in the next 14 days, today included, and run
   `import_events(events, existingDates, today)`:
   - Events of 4 to 16 hours become shifts.
   - All-day events are skipped.
   - The first event on a date wins.
   - Dates that already have a shift are left alone.
   - The kind comes from the start time: 04:00 to 10:59 is a Day shift, 11:00 to 17:59 is
     an Evening shift, and anything else is a Night shift.
4. Preview: "Found {n} shifts" with one row each ("Tue, Dec 8: Night, 7:00 PM to 7:00 AM",
   with the event title under it in secondary text). Each row has a switch, on by default,
   and a kind picker to correct the guess. Below that, "Skipped {m}" can be expanded to
   list each skipped event with its reason:
   - allDay: "All-day event"
   - tooShort: "Shorter than 4 hours"
   - tooLong: "Longer than 16 hours"
   - sameDay: "Another event that day was used"
   - alreadyScheduled: "You already have a shift that day"
   - outsideRange: not listed at all
5. "Add {n} shifts" saves them to My shifts and reschedules reminders. Then "Added {n}
   shifts." is shown.

The import is never automatic. The row line reads "One tap each time your roster changes."

## 2. Add your shifts to your calendar (My shifts)

A second row, "Add to your calendar", writes an .ics file of the shifts in the strip
(today and later) and opens the share sheet. Each event has:
- the title "{Kind} shift" (Day, Evening or Night);
- the start and end times in the phone's local time zone, written as floating local
  time, so it stays at the same clock time;
- the description "Sleep {start} to {end}. Last caffeine {time}." taken from the planner;
- the UID "{date}-shift@nurseburnoutguard".

This needs no calendar permission, because the user's calendar app does the import.

## 3. Milestones (Insights)

This is a small card under Your month: "Milestones". It shows:
- reached milestones as rounded badges in the Insights tint, newest first, up to 6 with "See all";
- one "Next" line for the next goal, with a thin progress bar, for example "Next: 30 check-ins
  (12 of 30)".

`milestones(stats)` decides what is reached:

| id | Badge | Line when reached |
| --- | --- | --- |
| firstCheckIn | "First check-in" | "You started. That's the hardest part." |
| checkIns7 | "7 check-ins" | "A week of noticing how you are." |
| checkIns30 | "30 check-ins" | "A real habit now." |
| checkIns100 | "100 check-ins" | "100 days of looking after yourself." |
| streak7 | "7 days in a row" | "A full week without a gap." |
| streak30 | "30 days in a row" | "A month in a row. Impressive." |
| firstMap | "Burnout map" | "You found out where you stand." |
| mapDown5 | "Map score down 5" | "Your map score came down 5 points." |
| mapDown10 | "Map score down 10" | "Your map score came down 10 points." |
| goodThings10 | "10 good things" | "Ten good things noticed." |
| goodThings50 | "50 good things" | "Fifty good things. They add up." |
| sessions10 | "10 recovery days" | "Ten days with a recovery session." |
| shiftsPlanned10 | "10 shifts planned" | "Ten shifts with a sleep plan." |
| hardShiftCare | "Took a moment" | "You looked after yourself after a hard shift." |

The progress values come from the stats:
- checkInDates is the check-in dates.
- mapScores is the map scores, oldest first.
- goodThings is the item count.
- sessionDays is the days in the breathing log.
- plannedShifts is the shifts in My shifts history. Count every saved shift, past ones included, as long as the store keeps them.
- hardShifts is the number of saved hard-shift entries.

The "Next" progress shows the value against the threshold. For mapDown5 and mapDown10
it shows "Down {drop} of {n} points".

When a milestone is first reached (seen on a later app open), Today shows a small
one-time row in the Insights tint: "New milestone: {Badge}". Tapping it opens Insights.
It is dismissed once seen. A store of seen ids keeps it from showing twice.

hardShiftCare is never shown as a "Next" goal, so nobody is nudged towards a hard shift.
