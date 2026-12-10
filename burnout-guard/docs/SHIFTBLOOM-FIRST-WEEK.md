# Shiftbloom: first-week fixes (from the UX walkthrough, December 2026)

The changes below come from a first-week walkthrough of the nurse app. Nurse edition only,
and the general app must not change. The wording rules of PRODUCT-v2/v3 apply: no em dashes.
Each item says what to change on both platforms.

## A. Fix before launch

1. **No celebrations on a hard-shift day.** On a date that has a hard-shift entry:
   - still record the care event, so the streak holds;
   - show no "+n care points" toast, no goal moment and no level-up sheet;
   - show any pending level-up the next time the app is opened on a later date;
   - let core's after-action reward decision take a `quiet` flag, and test it.
2. **After a hard shift is reachable without a subscription.** The paywall gets a text
   button under Restore: "Had a hard shift? Take a moment (free)". It opens the hard-shift
   flow, which must not end the free look or require access.
3. **Shorter onboarding.** For the nurse edition:
   - the founder story pages and the separate privacy page leave onboarding;
   - the founder story moves to Settings > About as "Why Shiftbloom exists" (its content is
     still the editable founder.json);
   - onboarding becomes: sprouting welcome, then the snapshot intro, then the questions;
   - the reminder choice moves to after the first check-in (A.4);
   - the snapshot skips the Quick/Full chooser and starts the Quick check directly, while the
     chooser stays for retakes and the map entry points;
   - iOS removes the em dash before the founder name.
4. **The reminder comes after the first check-in.** Onboarding no longer turns on a 7:30
   reminder by default. After the first check-in is saved, show one card on Today: "Same time
   tomorrow?", with the line "A gentle reminder at {time}, or pick another time." and the
   buttons "Remind me" / "Not now". The time is the current time rounded to 15 minutes.
   Accepting asks for notification permission, then schedules the reminder. Either choice
   hides the card for good.

## B. Roster-aware timing

5. **The break reminder fits the shift.** On the nudge, when My shifts has a shift that
   hasn't started yet (or one in progress), the button reads "Remind me 4 hours into my next
   shift" and schedules the reminder for that shift's start plus 4 hours, or now plus 4
   hours when the shift is already under way and that is sooner. With no roster, the
   button stays "Remind me in 4 hours".
6. **Evening reminders skip work and sleep.** The streak reminder (19:00) and the three
   good things reminder (the user's time) don't fire when a roster shift or its planned
   sleep window covers that time. Instead they move to the end of that sleep window plus 1
   hour, if that is still the same evening before 23:00; otherwise they skip that day.
   The Today row "Three good things tonight?" is hidden while a roster shift is in progress.
7. **The check-in prefills from the roster.** When yesterday has a roster shift, prefill its
   length band from the roster times (8 hours or less, about 10, 12 or more), as well as
   the kind.

## C. One meaning per word

8. **Two scores.** Rename the check-in "Strain" to "Day score" everywhere in the nurse
   edition:
   - the Trends segment;
   - the explanation, which becomes "Day score is a 0 to 100 summary of your own check-ins (higher
     means a tougher day). It is a wellness summary, not a medical measure.";
   - the Your month row, which becomes "Average day score".

   The Your month map row label becomes "Burnout map score". Outlook wording that says
   "strain" becomes "day score".
9. **Two levels.** Plant levels become "stages": "Stage 4: Leafy", the share card's
   "Stage 4", the accessibility label "Your plant: Leafy, stage 4", the bar line "20 of 200
   to Budding" (unchanged) and the level-up sheet "You grew to Blooming!" (unchanged). Burnout
   keeps "Level".
10. **Two streaks.** Remove the check-in "{n} days in a row" line from the nurse Today (the
    care streak stays). Rename the milestone streak7 badge to "7 check-ins in a row" and
    streak30 to "30 check-ins in a row".
11. **The ring is explained.** Show a small caption "Today" under the goal ring. The
    accessibility label stays.

## D. Today and the snapshot

12. **One next step after the check-in.** After today's check-in on Today:
    - show the nudge card, or, if today has no nudge, the Your next step card, but not both;
    - move the "Hard shift?" row directly under the check-in card;
    - remove the outlook countdown line from the nurse Today (Android).
13. **Something short for the hardest levels.** Under the Start button of Your next step,
    add a text link "Only have a minute? One-minute breathing", which opens the one-minute
    breathing.
14. **The plan doesn't get worse after paying.** When the user subscribes from the snapshot
    or the personal paywall without a saved plan, save the snapshot plan (5 days a week, no
    changes) as their plan. The paywall's sentence names the assumption: "Practicing 5 days
    a week: about {plan12} of 100 by {date}, down from {S0}." (This replaces the "down
    from" sentence in NURSE-HOOK part 2; the other paywall sentences are unchanged.)
15. **Snapshot wording.**
    - The percentile line becomes "Your work load is heavier than {pct} of 100 US nurses."
      (or "lighter than {100 - pct} of 100").
    - The "Start my 12-week plan" button stays visible: pin it to the bottom of the screen.

## E. Small but noticed

16. **The check-in description (iOS)** uses the Android nurse wording: "A few quick
    questions about how you slept, how you feel and yesterday's shift."
17. **Your month shifts row:** "{s} shifts: {n} nights, {l} of them 12 hours or longer"
    (with singulars).
18. **Outlook heads-up:** when My shifts has a night run or a quick return in the next 7
    days, Outlook shows one line at the top: "Heads-up: your shifts include {n} nights in a
    row. This outlook is based on your check-ins only." For a quick return, use "a short
    gap between shifts".
19. **Surface the good stuff:**
    - The My shifts card gets a row "Thinking of picking up a shift?", which opens Should I
      pick up this shift?
    - The first time a shift is saved to My shifts, show once: "Tip: add the Next shift
      widget to your home screen to see your sleep window at a glance."
    - The empty strip line reads "Add your next shifts, or import them from your calendar
      in one tap."
20. **One flow after the free first check-in (iOS matches Android).** After the free first
    check-in, the user gets that one session in the tabs before the paywall, as on Android.
    iOS stores `snapshotStage = .plan` only for the current app session (in memory), so a
    relaunch behaves like Android.
