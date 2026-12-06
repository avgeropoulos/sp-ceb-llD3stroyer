# Nurse Burnout Guard: tools nurses use every week

This applies to the nurse app only. Wording rules of PRODUCT-v2/v3 apply: no em dashes, no
diagnosis, no promises, and money and rules are always "estimates". Everything stays on
the phone, is included in Export and is cleared by Delete.

The idea is that nurses already juggle three things outside the app: pay and overtime,
licence and certification renewals, and the shifts that stay with them. Holding these in
one place, tied to burnout, is something no other app does, and it is what makes the
subscription feel worth keeping.

Reference: tools/nurse_tools_engine.py. Swift and Kotlin must match
evidence/golden/nurse_tools_cases.json exactly: money in integer cents, minutes as
integers, and floating sums done in the same order as the reference (shift by shift,
sorted by date then start).

## 1. Hours and pay (Insights tab, subscribers)

A card "Hours and pay" on Insights, under Your month, built from My shifts (past shifts
in the roster count too; the roster keeps shifts for the current and the previous pay
period).

### Settings

These are under "Pay settings", opened from the card, all optional:
- Base rate per hour, in the phone's currency.
- Evening, night and weekend differentials per hour.
- Unpaid break per shift in minutes. Default 30.
- Week starts on: Sunday (default) to Saturday.
- Pay period: weekly or every 2 weeks, with the start date of a current period.
- Overtime after 40 hours a week at 1.5x: a switch, on by default, with the line "Many
  employers have their own overtime rules. Check yours."

Without a base rate, the card shows only hours, plus a row "Add your pay rate to see an
estimate."

### Card

- Title "Hours and pay" and the period, e.g. "Dec 6 to Dec 19".
- Big number: "{h} hours". Under it: "{r} regular, {o} overtime". The overtime part
  shows only when it is more than 0.
- "About {money} before tax", then the line "An estimate from your shifts and pay
  settings, not a payslip."
- The weeks of the period, as one row each: "Week of Dec 6: 46 hours (6 overtime)".
- The burnout link, shown when a week in the period passes 48 hours: "Weeks over 48 hours
  go with more burnout in the national survey. Protect your days off after this one."
  Its source is the existing hours finding.

The engine is `pay(shifts, settings)`. Hours are paid minutes over 60, shown to one
decimal place without a trailing ".0".

### "Should I pick up this shift?"

This is a button on the card and a row on the Sleep tab's day sheet for a day with no shift
("Thinking of picking it up?"). The nurse picks the day, the kind and the times, and the
screen shows:
- "+{h} hours, about +{money} before tax". This includes any overtime it tips the week
  into, and if so adds: "{x} of those hours are overtime."
- The week: "That week: {before} hours, then {after}."
- If a burnout map profile exists, the line "If extra shifts like this became a
  weekly habit: your work load would go from heavier than {pctBefore} to heavier than
  {pctAfter} of 100 US nurses." Both numbers are rounded, and the user's usual hours plus
  this shift's paid hours go into the map's hours factor, capped at 100.
- The sleep plan for that shift (the existing planner), and any My shifts alerts the
  shift would add: a run of nights, a quick return or an overlap. These come from
  running `schedule()` with the shift added.
- Buttons: "Add to my shifts" and "Not this time".
- Footer: "Your call. Extra money can matter a lot; so can rest."

The engine is `extra_shift(model, profile, shifts, extra, settings)`.

## 2. Licence and certifications (Learn tab, subscribers)

This is a card at the top of Learn: "My licence and certifications".

### Credentials

Each credential has:
- A name. The quick picks are "RN licence", "LPN/LVN licence", "BLS", "ACLS", "PALS",
  "NRP", "TNCC" and "Specialty certification", and any custom name is allowed.
- An expiry date.
- Optional continuing education: hours needed and the renewal cycle in years (default 2).
  The help line reads "Requirements differ by state and licence. Check your board of
  nursing for yours." No state data is built in.

The engine is `credential_status(cred, ce_entries, today)`. It gives days left and a state:
- "expired", in red-orange
- "dueSoon" (30 days or less), in the Today ink
- "upcoming" (90 days or less), in the Learn ink
- "ok", in secondary text

It also gives the continuing education hours inside the current cycle, the hours
remaining, and a pace ("{n} hours a month to finish on time").

### Card rows

Each credential is one row, sorted by expiry, with:
- the name;
- "Expires {date}" with a status chip: "Expired", "{d} days left" or "{m} months left";
- for credentials with CE, a thin progress bar and "{done} of {need} CE hours".

Tapping a row opens its detail:
- the expiry date and the cycle;
- the CE entries in this cycle (date, title, provider, hours) and "Add CE hours" (title,
  provider, hours to the quarter hour, date);
- the pace line;
- "Renewed": this sets a new expiry date and keeps the old entries;
- "Delete".

Reminders are on by default for each credential. They go off at 9:00 on the dates the
engine gives (90, 30 and 7 days before expiry), with the title "{name} expires in {n}
days" and the body "Renewal coming up. Open the app to see what's left." When the
credential has CE hours remaining, the body is "{r} CE hours still to go. Open the app
to plan them." Each credential has a switch to turn its reminders off.

The empty state is "Keep your licence and certifications in one place, with reminders
before they expire." plus an "Add" button.

## 3. After a hard shift (free for everyone)

This is a calm screen for after a code, a patient's death, violence, or any shift that
stays with you.

Entry points:
- a Today row "Hard shift?", always shown at the bottom;
- a My plan row in the links card "After a hard shift";
- a check-in follow-up: when today's mood answer is the lowest, the check-in's last step
  adds a link "Was it a hard shift? Take a moment."

The screen, step by step, each step one screen with "Next":
1. "Take a moment." / "If you can, stop for a few breaths. If someone died, many teams
   take a short pause to honour the person and the care they were given. You can do it
   alone, right now." This step has a 45-second gentle timer with "Begin the pause"
   (screen kept on, a soft haptic at the end).
2. "Notice how you are." / chips (any number): "Sad", "Shaken", "Numb", "Angry",
   "Guilty", "Exhausted", "OK, actually". The chips are not stored unless the nurse saves at
   the end.
3. "One small thing for you." / three choices that open existing parts of the app:
   "Two minutes of slow breathing" (the paced breathing session), "Write it down"
   (a private note, 500 characters), and "Plan tonight's sleep" (the Sleep tab).
4. "You don't have to carry this alone." / "Talking with a colleague you trust, your
   charge nurse or your employee assistance program can help. Many hospitals also have
   peer support after hard events." This step has two rows: "988 Suicide and Crisis
   Lifeline (call or text 988)" with a call button, and "Your employee assistance
   program" with the line "The number is usually on your badge card or HR page."
5. "Save" (optional): this stores `{date, feelings, note}` as a hard-shift entry, private.

The next day, if the nurse saved an entry, Today shows one quiet card: "Yesterday was a
hard shift. How are you today?" with "I'm OK" (dismisses it) and "Take a moment" (opens
the screen again).

The source line at the bottom is the-pause-code-blue. Its wording is honest: staff found
the pause helpful, but the measured changes weren't clear.

Hard-shift entries also count in Your month, as the row "Hard shifts: {n}", but only
when n is 1 or more. This row comes after the good things row.

## 4. Paywall and store

The nurse paywall benefits add "Hours, overtime and pay estimates from your shifts" and
"Licence and certification reminders" after the shift sleep planner line. The store
listing (docs/STORE-LISTING.md) adds the same two lines plus "After a hard shift: a
calm pause and next steps, free for everyone".
