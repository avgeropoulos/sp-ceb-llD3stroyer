# Nurse Burnout Guard: layout, sections and a map you can read at a glance

Nurse app only (`Edition.NURSE`). The general app does not change, and its screenshots
must stay byte-identical. Wording rules of PRODUCT-v2/v3 and NURSE-MAP apply: no em
dashes, no diagnosis, no promises.

Goal: someone opening the app for the first time should understand it in a few seconds.
Each part of the app gets its own tab, colour and job. Today stops being a long feed.

## 1. Five tabs, each with one job and one colour

| Tab | Label | Icon | Job | Tint (light / dark) | Ink (light / dark) |
| --- | --- | --- | --- | --- | --- |
| 1 | Today | sun | Check in, today's nudge, your next step | #FDEBDD / #3A2419 | #A3461F / #F2B38C |
| 2 | My plan | heart | Where you are and what to do about it | #F7E3EC / #3A1F2E | #8E3B66 / #EFA6C8 |
| 3 | Sleep | moon | Rest around your shifts | #E8E5F6 / #262340 | #54458F / #C3B8F2 |
| 4 | Insights | chart line | Patterns from your check-ins | #DDF0EC / #17302C | #22695F / #8FD3C6 |
| 5 | Learn | book | What the research shows | #FBF0D5 / #332A14 | #7A5C0E / #E8C877 |

Contrast was checked: every ink is at least 5.2:1 on its tint, on cards and on the page,
in light and dark; body text and secondary text on every tint are at least 5:1.

- The selected tab's icon and label use that tab's ink, and its indicator pill uses
  that tab's tint. Unselected tabs use the secondary text colour.
- Settings leaves the tab bar. A gear button (accessibility label "Settings") sits at the
  top right of every tab's header and opens Settings as a pushed screen with a back button.

### The section header (every tab)

A full-width band in the tab's tint at the top of the scrolling content (it scrolls away),
with rounded bottom corners (24), padding 20 horizontal and 16 vertical:
- Row: the title (large, bold, primary text) on the left, the gear on the right.
- One line under it in secondary text (the subtitle below).
- On the right of the subtitle row, the tab's nurse illustration at about 72 high
  (MAP for My plan, NIGHT_SHIFT for Sleep, TEAM for Learn, WELCOME for Today, none for
  Insights). Leave it out when text is 200% or larger.

| Tab | Title | Subtitle |
| --- | --- | --- |
| Today | "Good morning" / "Good afternoon" / "Good evening" (5:00 to 11:59, 12:00 to 16:59, otherwise) | the date, e.g. "Sunday, November 29" |
| My plan | "My plan" | "Where you are and what to do next" |
| Sleep | "Sleep" | "Plan rest around your shifts" |
| Insights | "Insights" | "Patterns from your own check-ins" |
| Learn | "Learn" | "What the research shows" |

Cards below the header keep the current card style. A card's small heading ("eyebrow")
uses the tab's ink.

## 2. Today (short on purpose)

Top to bottom:
1. Update banner (unchanged, when shown).
2. Today's check-in card (unchanged), or the check-in prompt.
3. Today's nudge card (unchanged).
4. **Your next step** card, only when a map result exists: eyebrow "Your next step" in
   the My plan ink; the first step of the plan (title and line, NURSE-MAP §3); a button
   "Start" that opens that step exactly as the plan row does; a text link "See my plan"
   that switches to the My plan tab.
   Without a map result: eyebrow "Your next step", title "Find out where you stand", line
   "Two minutes, then a plan made for you.", button "Start" opens the map questions.
5. **Quick tiles**, a 2 x 2 grid of square-ish tiles (min height 96), each in its
   section's tint with the ink colour for icon and title:
   - "Unwind" (Today tint), opens Unwind
   - "Breathe for a minute" (Insights tint), opens the one-minute breathing
   - "Sleep plan" (Sleep tint), switches to the Sleep tab
   - "My map" (My plan tint), opens the full map (or the questions if none)
6. Finding of the day (unchanged).
7. Streak line (unchanged).

Removed from Today, because they now live in their tab: the Unwind card, the burnout map
card, the What helps card and the shift sleep planner card.

## 3. My plan

With a map result, top to bottom:
1. Header.
2. **Where you are** card (new, §6). It replaces the map plot as the first thing people see.
3. **Your plan**: the existing plan list for the level (rows open the steps). Level 4 keeps
   the 988 line above it.
4. **What helps most for you**: the top 3 What helps rows (existing), and "See all" opens
   the What helps screen.
5. **Where you could be**: the small two-line chart (the paywall's mini chart) and the
   sentence "If nothing changes: about {S0}. With your plan: about {plan12} by {date}."
   (saved plan, or 3 days and no changes as today), and "See details" opens the existing
   full projection.
6. Row links in one card: "See the full map", "Retake the questions" (with "Due" chip
   when the 14-day prompt applies), "How this works".

Without a map result: header, then one card with title "Find out where you stand", the
MAP illustration, line "Two minutes: a few questions about your work and how you've been
feeling. You'll get a plan made for you.", and button "Start".

The existing map screen stays reachable (See the full map, the My map tile, Trends
links are removed in favour of these). Its level card, plan and other sections stay.

## 4. Sleep

Header, then the shift sleep planner's content inline (inputs, summary, timeline,
reminders, footer), exactly as the planner screen today. Without access, show the header and a
card: title "Plan sleep around every shift", line "When to stop caffeine, wind down and
sleep, from published sleep research.", button "See plans" opens the paywall.

Below the planner, a card "Your shifts lately" when check-ins exist with shift answers
in the last 7 days: rows "Shifts worked: {n}", "Night shifts: {n}", "12 hours or more:
{n}", "Meal breaks: {a} of {b} shifts" (same counts as Week in review). Leave the card out
when there are no shift answers.

## 5. Insights and Learn

**Insights**: header, then a segmented control "Trends" | "Outlook" (remembered while
the app runs). Each shows the existing screen's content without its own big title.
Week in review stays at the top of Trends.

**Learn**: header, then:
1. Two tiles side by side: "Good news" (Insights tint and ink, line "{n} findings") and
   "Hard truths" (Today tint and ink, line "{n} findings"). Each opens a screen with that
   half of the findings cards (existing FindingCard components).
2. A tile row "Research charts" (Learn tint) opens What the research shows.
3. The existing Library content (By the numbers, articles, sources), unchanged, below.

## 6. The map you can read at a glance

### "Where you are" card (My plan, and at the top of the full map screen)

- Eyebrow "Where you are", and the level chip on the right ("Level 3: Strained" in the
  level colour, as on the level card).
- **Meter 1, "How you feel"**: a horizontal bar of four segments sized by score range
  (0 to 35 Steady, 35 to 50 Watch, 50 to 75 Strained, 75 to 100 Heavy) in the level colours,
  with the segment names under it (shortened to fit; at 200% text, show only the
  user's segment name). A marker (circle with a white ring, 18) at the score, and a label
  above it: "{score} of 100".
- **Meter 2, "Your work load"**: a bar from "Lighter" (left label) to "Heavier" (right
  label), shaded from the Insights tint to the Today ink, with a marker at the
  percentile (0 to 100). The text under it: "Heavier than {pct} of 100 US nurses" when
  pct >= 50, otherwise "Lighter than {100 - pct} of 100 US nurses", where pct =
  round(percentile).
- **Takeaway** (one sentence, bold), from the level and the percentile:
  - level 1 or 2 and pct < 50: "Lighter load, and you're coping well. Keep your small habits."
  - level 1 or 2 and pct >= 50: "Heavy load, but you're coping for now. Protect your recovery."
  - level 3 or 4 and pct < 50: "You're feeling it, even with a lighter load. Recovery comes first."
  - level 3 or 4 and pct >= 50: "Heavy load, and you're feeling it. Your plan starts with the biggest wins."
- Accessibility: one summary for the card: "How you feel: {score} of 100, {segment name}.
  Your work load: {meter 2 text}. {takeaway}"

### The full map plot

- Keep it square: width = min(available width, 420), height = width, centred. In
  landscape it must never stretch; the screenshot that prompted this showed a plot wider
  than the screen is tall with the dot off screen.
- Quadrant labels in the four corners, small, secondary text, inside the plot:
  bottom left "Lighter load, feeling OK", bottom right "Heavier load, feeling OK", top
  left "Lighter load, feeling it", top right "Heavier load, feeling it". The left/right
  split is the existing US median line.
- The across axis is the **percentile** (0 to 100, the same number as meter 2), not the
  work-pattern likelihood, so the dot and the meter always agree. The US median line sits
  at 50 and the shaded strip runs from 75 to 100. Earlier results in the trail use their
  stored percentile; the projection end points use each line's percentile.
- Axis titles become "How burned out you feel" (up, unchanged) and "Your work load
  compared with US nurses" (across). Tick labels across: 0, 25, 50, 75, 100, with no
  percent signs, and the subtitle under the axis "Out of 100 US nurses, how many have a
  lighter work load than yours". The likelihood stays in "See the numbers".
- The full map screen starts with the Where you are card, then the plot, then the
  existing sections.

## 7. Screenshots

Nurse store screenshots are retaken for the new layout (Today, My plan, Sleep, Insights,
Learn, the full map in portrait and one in landscape at 900 x 420 dp). Check each one.
General screenshots must not change.
