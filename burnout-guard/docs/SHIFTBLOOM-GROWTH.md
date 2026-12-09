# Shiftbloom: growth features

Shiftbloom is the nurse app (`Edition.NURSE`); its bundle and application ids are unchanged.
These features help the app spread by word of mouth and earn store reviews, without
dark patterns:
- Nothing is shared without the user tapping Share.
- No health scores ever go on a share card.
- Review prompts appear only at happy moments, rarely.

The wording rules of PRODUCT-v2/v3 apply: no em dashes.

## 1. Asking for a store review

This uses the platform's own review prompt: StoreKit `requestReview` on iOS and the Play
In-App Review API on Android. Each system decides whether the prompt actually shows. On
Android, add the dependency `com.google.android.play:review-ktx` to the nurse flavor only
(`nurseImplementation`) and call it through a small wrapper. In debug builds and tests,
use a fake that records the call.

### When to ask

The pure function `ReviewPolicy.shouldAsk(state, moment, today) -> Bool` lives in core
and is tested on both platforms.

Moments:
- `goalMet`: the goal moment was dismissed.
- `levelUp`: "Keep going" was tapped on the level-up sheet.
- `milestone`: the New milestone row was tapped.

The state is:
- `firstOpen`, a date;
- `asks`, the dates of earlier asks;
- `lastHardShift`, the date of the last hard-shift entry, or none;
- `todayMood`, today's mood answer from 1 to 5, or none;
- `streak`, the current streak.

Ask (true) only when every rule holds:
1. `today - firstOpen >= 3` days.
2. `streak >= 3`.
3. No ask in the last 60 days.
4. Fewer than 3 asks in the last 365 days.
5. No hard-shift entry today or yesterday.
6. `todayMood` is not 1 or 2.

When it returns true, call the platform prompt and record today in `asks`. Store `asks`
and `firstOpen` on the phone. Leave them out of Export, because they hold no health data.
Delete clears them.

Test table, used by both platforms (firstOpen = 2026-12-01 unless noted, with moment
goalMet):

| Case | today | asks | lastHardShift | todayMood | streak | Expected |
| --- | --- | --- | --- | --- | --- | --- |
| too early | 2026-12-03 | none | none | 4 | 5 | false |
| day 3 ok | 2026-12-04 | none | none | 4 | 3 | true |
| short streak | 2026-12-10 | none | none | 4 | 2 | false |
| asked 59 days ago | 2026-12-30 | 2026-11-01 | none | 4 | 9 | false |
| asked 60 days ago | 2026-12-31 | 2026-11-01 | none | 4 | 9 | true |
| three in a year | 2027-06-01 | 2026-07-01, 2026-10-01, 2027-01-15 | none | 5 | 9 | false |
| hard shift yesterday | 2026-12-10 | none | 2026-12-09 | 4 | 9 | false |
| hard shift 2 days ago | 2026-12-10 | none | 2026-12-08 | 4 | 9 | true |
| low mood | 2026-12-10 | none | none | 2 | 9 | false |
| no mood yet | 2026-12-10 | none | none | none | 9 | true |

## 2. Share your progress (a card image)

There is a "Share my progress" button on Your progress, and a smaller "Share" text button
on the level-up sheet and on the goal moment. The goal moment stays open while the share
sheet shows.

The app draws an image of 1080 x 1350 points, rendered at 1x, and shares it through the
system share sheet as a PNG with the text "Growing with Shiftbloom {link}".

The card:
- Background: a soft vertical gradient from the Today tint to the My plan tint, with
  rounded inner corners of 64.
- Top: the plant at the user's level (the existing procedural plant), about 520 high,
  centred.
- The level name in large bold type ("Blooming"), with "Level {n}" under it.
- Up to 3 rounded stat chips:
  - "{streak} day streak" with the flame;
  - "{total} care points";
  - "{milestones} milestones", shown only when the user has 1 or more.
- Bottom: the wordmark "Shiftbloom" in the My plan ink, and under it "Burnout care for
  nurses".
- It never shows a burnout score, a map position, a mood, a sleep answer, a hard shift,
  pay or any shift times.
- Accessibility: the share button's label is "Share my progress as an image".

The link is `AppLinks.share`. In content/nurse/links.json it is the store page link,
falling back to the website page (site/nurse.html).

## 3. Invite a nurse friend

A row "Invite a nurse friend" with the line "Know someone running on empty? Send them
Shiftbloom." It appears in Settings (nurse) and at the bottom of Your progress, and it
opens the share sheet with this text:

"I've been using Shiftbloom to plan sleep around my shifts and keep burnout in check.
Thought you might like it: {link}"

## 4. First impression

- The onboarding welcome title becomes "Welcome to Shiftbloom". The line under it reads
  "Burnout care for nurses, built around every shift."
- The paywall's personal header is unchanged.
- The "Your 12-week plan is ready" headline gains a small line under it: "Join nurses
  who are planning rest around every shift." Don't add a user count, because there's no
  real number to show yet.

## 5. Links

Add `share` to `links.json` for the nurse edition (content/nurse/links.json), pointing
for now at the website page:
https://avgeropoulos.github.io/sp-ceb-llD3stroyer/nurse.html

Update it to the store pages when they exist. It ships through content updates, so no
new app release is needed.
