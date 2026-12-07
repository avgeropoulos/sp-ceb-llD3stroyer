# Nurse Burnout Guard: care points, streaks and your growing plant

This is for the nurse app only, for subscribers. The free snapshot and "After a hard shift"
earn nothing until the user subscribes, but stay free.

The idea comes from Duolingo: small, frequent rewards for showing up. It is adapted for
people at risk of burnout, so it encourages without guilt:
- Shields protect a streak through a day the user couldn't manage. They are earned, never
  bought.
- Rest counts. Any small action keeps the day, a one-minute breathing session included.
- Nothing ever says "you failed" or "you lost". Reminders are opt-in and kind.
- Every action that earns points is already good for the user. There are no points for
  opening the app.

The reference is tools/nurse_progress_engine.py. Swift and Kotlin must match
evidence/golden/nurse_progress_cases.json exactly.

## 1. What earns care points

| Action | Event kind | Points | Counted per day |
| --- | --- | --- | --- |
| Today's check-in | checkIn | 10 | 1 |
| A finished breathing, paced breathing, muscle relaxation or body scan | session | 10 | 2 |
| A finished Unwind game | unwind | 5 | 2 |
| Three good things saved | goodThings | 10 | 1 |
| A shift sleep plan saved, or a shift added to My shifts | sleepPlan | 5 | 1 |
| After a hard shift completed | hardShift | 10 | 1 |
| A burnout map result | mapResult | 20 | 1 |
| CE hours logged | ceLogged | 5 | 1 |

Events are stored on the phone as `{date, kind}`: one row per action, keyed by the local
date.

When the feature first ships, earlier events are rebuilt from data already stored, so
long-time users start with their history:
- check-in dates;
- breathing-log days, as one session each;
- good-things entry dates;
- hard-shift entry dates;
- map result dates;
- CE entry dates.

Unwind and sleepPlan only count from now on. Events are included in Export and cleared
by Delete.

## 2. Daily goal, streak, shields and level

`progress(events, today, goal)` gives:
- the total;
- today's points and whether the goal is met;
- the streak, the best streak and the shields held;
- the shielded days;
- atRisk;
- the level, its name, its floor and the next threshold;
- the last 7 days' points.

- **Daily goal:** 10, 20 (the default), 30 or 50, set in Settings under "Daily care
  goal". The help line reads "Small is fine. A check-in and one breath count."
- **Streak:** days in a row with any points. Today doesn't break the streak until it is over.
- **Shields:** one is earned at every 7 days of streak, and at most 2 are held. A missed
  day uses one automatically.
- **Levels:** set by total points:

| Level | Points from | Name |
| --- | --- | --- |
| 1 | 0 | Seed |
| 2 | 50 | Sprout |
| 3 | 150 | Seedling |
| 4 | 300 | Leafy |
| 5 | 500 | Budding |
| 6 | 800 | Blooming |
| 7 | 1200 | Flourishing |
| 8 | 1700 | Thriving |
| 9 | 2300 | Rooted |
| 10 | 3000 | Evergreen |
| 11 | 4000 | Grove |
| 12 | 5000 | Forest, then "Forest 2" and up every 1000 |

## 3. Where it shows

### Today: the progress strip

This sits under the Today header, above the check-in card, as a card in the Today tint:
- On the left, **your plant** (section 4) at about 72 points high.
- In the middle, the level name in bold ("Leafy"), with a thin bar from the level's floor
  to the next level and the line "{total - floor} of {next - floor} to {next name}".
- On the right, the **daily goal ring** (about 56 across). It fills by today's points out of
  the goal, with "{today}/{goal}" in its centre and the Today ink as its colour. When the
  goal is met, the ring turns the Insights ink and shows a check.
- The row under it:
  - a flame icon in the Today ink with "{streak} day streak" (shown as "Start a streak today"
    when the streak is 0);
  - the shields as small shield icons with "{n} shields" (left out when the user holds
    none);
  - when atRisk is true, a soft line: "Any small step today keeps your streak."

Tapping the card opens **Your progress** (section 5).

### After an action: "+{n} care points"

When an action adds points, a small toast slides up from the bottom for about 2
seconds: "+10 care points" with the plant icon. When it carries today past the goal, the
toast becomes the goal moment instead.

### The goal moment (once a day)

When today's points first reach the goal, a short full-screen moment opens. It holds
for 2.5 seconds and can be tapped away. It shows:
- soft confetti in the five section colours (with Reduce Motion, use no confetti, just a
  fade);
- the ring completing;
- "Daily goal met!" and "{streak} day streak";
- when a shield was earned today: "You earned a shield. It protects your streak on a day
  you can't make it."

There is a light haptic.

### Level up

When the level rises, a sheet opens with:
- the plant growing from its old stage to its new one (or a cross-fade when Reduce Motion
  is on);
- "You grew to {name}!";
- a line by level:
  - Sprout: "Small steps add up."
  - Seedling: "You keep showing up for yourself."
  - Leafy: "This is becoming a habit."
  - Budding: "Something good is starting."
  - Blooming: "Look at you bloom."
  - Flourishing: "Steady care, real growth."
  - Thriving: "You make looking after yourself look easy."
  - Rooted: "Deep roots carry you through hard weeks."
  - Evergreen: "Through every season."
  - Grove: "You've grown a whole grove."
  - Forest and up: "A forest of good days."
- a "Keep going" button.

### A shield used

The next time the app opens after a shield was used, Today shows one quiet row: "A
shield kept your streak going on {weekday}. Rest matters too."

## 4. The plant (procedural, same on both platforms)

The plant is drawn in code from the level, in a 100 x 100 box:
- **Pot:** a rounded trapezoid at the bottom, 44 wide at the top and 34 at the base, 22
  high, in the Today ink, with a lighter rim.
- **Stem:** a soft curve from the pot upwards. Its height is 8 + 6 x min(level, 10), and
  it is green #4E9A8F (dark mode #8FD3C6).
- **Leaves:** min(level - 1, 8) leaves, placed in pairs up the stem, alternating left and
  right. They are teardrops 14 x 8, rotated 35 degrees outwards, in two greens (#6FB3A8 and
  #4E9A8F).
- **Bud:** from level 5, a bud on top, an apricot circle (Today ink, 60% opacity).
- **Flowers:** from level 6, the bud becomes a flower of 5 petals in the My plan tint with
  an apricot centre. Level 8 adds a second, smaller flower on the left. Level 10 adds a
  third on the right.
- **Level 11 and up:** two small companion plants beside the pot at 60% scale. Level 12
  and up adds tiny sparkles above.
- **Level 1 (Seed):** only the pot, with a small brown seed in the soil and a single
  tiny sprout line.

The plant has an accessibility label: "Your plant: {name}, level {n}".

## 5. Your progress screen

This opens from the progress strip and from the Insights tab. It shows:
- the large plant;
- the level and the bar;
- total care points;
- the streak, the best streak and the shields;
- this week as 7 small columns of points (the goal shown as a line) with weekday letters;
- the "What earns care points" table from section 1, in plain words;
- a link to Milestones.

## 6. Reminder (optional)

In Settings, under "Daily care goal", a switch reads "Streak reminder", off by default.
It sends one evening notification at 19:00, and only if the streak is above 0 and today
has no points yet. The title is "Keep your {n} day streak going" and the body is "A
one-minute check-in or a few slow breaths is enough." Nothing is sent on days the user
has already been active.

## 7. Paywall

Add this line to the nurse paywall benefits, after the first line: "Care points, streaks
and a plant that grows as you look after yourself".
