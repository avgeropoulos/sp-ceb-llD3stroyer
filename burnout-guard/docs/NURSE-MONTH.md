# Nurse Burnout Guard: Your month, and the Next shift widget

Nurse app only, for subscribers. The wording rules of PRODUCT-v2/v3 apply: no em dashes,
no diagnosis and no promises. Nothing leaves the phone.

## 1. Your month (Insights tab)

A recap at the top of Insights, above the Trends | Outlook switch, on the Insights tint
with a card eyebrow in the Insights ink.

### What it counts

The window is the calendar month that contains today, from the 1st to today. "Last month"
is the whole previous calendar month. All counts come from data already on the phone.

| Row | Rule | Shown when |
| --- | --- | --- |
| "Check-ins: {n} of {d} days" | n = check-ins dated in the window, d = days in the window so far | always |
| "Average strain: {a}, {delta}" | a = mean of each check-in's strain score (the Trends strain, 0 to 100), rounded. delta: "down {x} from last month", "up {x} from last month" or "about the same as last month" (\|x\| < 2), where x = round(\|this - last\|). Without last-month check-ins, only "Average strain: {a}" | n >= 3 |
| "Shifts: {s} ({nights} nights, {long} of 12 hours or more)" | from check-in shift answers in the window | s >= 1 |
| "Meal breaks: {b} of {a} shifts" | shifts with the meal-break question answered | a >= 1 |
| "Three good things: {g} noted" | items saved in the window | g >= 1 |
| "Recovery sessions: {r}" | completed breathing, paced breathing, muscle relaxation and body scan sessions in the window (the breathing log) | r >= 1 |
| "Burnout map: {first} to {latest}" | first and latest map score in the window, as "54 to 46". Only when there are 2 or more results in the window | 2+ results |

### Headline

One sentence above the rows, in bold, chosen in this order (first match):
1. Map score fell by 5 or more within the month: "Your map score came down {x} points this month."
2. Strain is down 2 or more against last month: "A lighter month than the last one."
3. n >= 20: "You checked in on {n} days this month. That's a strong habit."
4. g >= 10: "{g} good things noted this month."
5. Otherwise: "Here's your month so far."

### Look

The title is "Your month" with the month name to its right, e.g. "December". The rows are
two columns: the label on the left in secondary text and the value on the right in primary
text. Show at most 7 rows, in table order, skipping rows whose "Shown when" rule fails.
With fewer than 3 check-ins in the window, show only the check-ins row and the line "Check
in a few more days to see your month take shape."

Accessibility: read the headline and rows as one summary.

### Core

A pure function (core, tested) `MonthRecap.make(today, checkIns, goodThings, sessions,
mapResults) -> {monthName, headline, rows: [(label, value)]}`. The tests cover each
headline rule, the delta wording at 1, 2 and -2, the empty month and the row-hiding rules.

## 2. Next shift widget (Android, nurse flavor)

A home-screen widget for the nurse flavor (the general flavor keeps its own widget,
unchanged). A 2 x 2 or 4 x 1 cell size, Glance or RemoteViews, matching how the existing
widget is built.

- **With a next shift** (My shifts, docs/NURSE-SHIFTS.md):
  - top line, in the Sleep ink: "Next shift";
  - large: "Night, Tue 7:00 PM";
  - two small lines: "Sleep 8:00 AM to 3:00 PM" and "Last caffeine 2:00 AM";
  - colours: the Sleep tint background, with the right ink for light and dark.
- **With no scheduled shift:** "Add your shifts" with the line "Plan sleep around every
  shift."
- **Without access:** the same as with no scheduled shift.
- **Tap:** opens the app on the Sleep tab.
- **Refresh:** when the schedule or the planner's commute changes, when a shift starts
  (the next one moves on), and at least every 6 hours. Use the existing widget refresh
  worker.
- **Content description:** "Next shift: Night, Tuesday 7:00 PM. Sleep 8:00 AM to 3:00
  PM. Last caffeine 2:00 AM."

iOS widgets need a separate extension target, so they are not part of this change.
