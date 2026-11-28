# Burnout Guard v2: Outlook, What if, Sources and revenue features

Both apps implement this with the same words. The math is in `ENGINES.md` (Swift:
`OutlookEngine`, `WhatIfEngine`; Kotlin: the same names in `com.burnoutguard.core`).
Published numbers come only from `EvidenceLibrary` (generated from `evidence/evidence.json`).

## Wording rules (binding on every string)

- General wellness education. No diagnosis, no medical advice, no symptom checker.
- The projection is the **Outlook**. The estimate tool is **What if**. Never "risk score", "high risk",
  "abnormal", "clinical", "diagnose", "treat", "predicts burnout", "medical-grade".
- Never name a disease or disorder as something the app detects.
- Research is about groups: "in a study of", "was linked with", "may". Cause-and-effect verbs only
  where the evidence entry has `causal = true` (the generator enforces this for evidence wording).
- Personal patterns are "patterns in your own check-ins, not proof of cause".
- No personal probability of leaving a job, leaving a profession or retiring early is ever computed or shown.
- Never say the Outlook "unlocks" (Apple 3.1.2: paid features may not require checking in a number of
  times). Say it "appears once there are enough check-ins".
- No em dashes. Plain, calm sentences. Numbers shown as whole numbers (round half away from zero).

## Store and safety text (from the checked store policies)

- Store description (both stores), and the About section in Settings:
  "Burnout Guard is not a medical device and does not diagnose, treat, cure, or prevent any medical condition."
- The app must remind users to consult a professional (Google Play health policy; Apple 1.4.1).
  The existing disclaimer becomes: "Burnout Guard offers general wellness education. It is not a medical
  device and does not diagnose, treat, cure, or prevent any medical condition. For medical advice,
  diagnosis, or treatment, talk with a healthcare professional."

## Data model changes

- CheckIn gains optional `tookLunchBreak` (true, false, or not answered), about yesterday.
  iOS: optional Codable field (old files decode as not answered). Android: nullable Room column.
- Breathing log: days on which the user finished all 6 breaths. iOS: `breathingDays` in StoredData
  (optional on decode). Android: a Room table. Included in export, removed by "Delete all my data".
- Export: `tookLunchBreak` per check-in when answered; top-level `breathingDays` (sorted "yyyy-MM-dd").
- The anonymous weekly insight is unchanged. The new fields never leave the device.

## Check-in flow

Still five screens. Screen 5, title "Yesterday's recovery":
1. "Did you get real downtime yesterday?" Yes / Not really (required).
2. "And a real lunch break, away from work?" Yes / No / Didn't work yesterday (stores not answered).
   Helper: "Optional. It helps the What if tool learn from your own days."
Editing today's check-in pre-fills both.

## Tabs

Today, Trends, Outlook, Library, Settings. Today shows under the streak line, while the Outlook is not
ready because of too little data: "Your outlook appears after {remaining} more check-ins." (singular:
"after 1 more check-in").

## Outlook tab

### "Your week ahead"
- NeedMoreData: card title "Your outlook is on its way", progress bar have/14, text
  "It appears once there are 14 check-ins from the last 90 days, so it is based on enough of your own
  mornings. {remaining} to go."
- NeedRecentData: "Check in on {need - have} more mornings to bring your outlook up to date."
- Stale: "Check in today to bring your outlook up to date."
- Ready:
  - Headline: steady "A steady week ahead"; building "Strain may be building"; heavyStretch
    "A heavier stretch may be ahead".
  - Sub-line: rising "Trending up from your recent average."; flat "Close to your recent average.";
    easing "Trending down from your recent average."
  - Chart: expected per day as a line with points, the low to high range as a shaded band, a dashed line
    at the threshold labelled "Heavier than usual", weekday labels; y from 0 to 100. Accessibility label
    lists each day: "{Weekday}: about {expected}, likely between {low} and {high}."
  - One row per day: weekday and date, "about {expected}", "{low} to {high}", tag
    likelyHeavier "Likely heavier", possiblyHeavier "Could be heavier", none: no tag.
  - Heavier-days line, N = roundHalfAway(expectedHeavierDays), U = roundHalfAway(usualHeavierDays):
    N == 0 "None of the next 7 days look heavier than usual."; N == 1 "About 1 of the next 7 days may be
    heavier than usual."; else "About {N} of the next 7 days may be heavier than usual." Then
    " A typical week for you has about {U}."
  - Accuracy (when present): "Tested on your last {evaluated} check-ins, this outlook was typically off by
    about {typicalError} points, and within 10 points {within10 as whole percent}% of the time."
    When absent: "There isn't enough history yet to test how accurate this is for you."
  - Footnote: "The outlook extends the trend in your own check-ins. It is a general wellness estimate, not
    a diagnosis or a prediction of any medical condition." and a "How this works" link.
- "How this works" screen, five short paragraphs:
  1. "What goes in: only your own daily strain scores, the 0 to 100 summary of your morning answers."
  2. "How it projects: it compares two simple methods on your own history, a gently fading trend and your
     average for the last week, and uses whichever has predicted your past days better."
  3. "How accuracy is measured: it hides each recent day, predicts it from the days before, and compares.
     That is the accuracy figure you see."
  4. "What the range means: about 8 in 10 days should land inside it. 'Heavier than usual' means your own
     top quarter of days, and never below 40."
  5. "What it can't know: a schedule change, a bad night on call, or anything else that hasn't happened yet.
     It is a wellness estimate, not a forecast of your health."

### "What if"
Four cards, each opening a detail screen: "Take a real lunch break", "Get real downtime more evenings",
"Sleep a little better", "A minute of slow breathing".

Detail screen:
1. Description: lunch "Step away from work for a real lunch break."; downtime "Have an evening with work
   properly switched off."; sleep "{sleepStep == 1 ? 'Rate your sleep one point' : 'Rate your sleep a little'}
   better on the 1 to 5 scale."; breathing "Finish the one-minute breathing exercise."
2. Controls (lunch, breathing, downtime): steppers "Days a week now" and "Days a week you'd aim for"
   (0 to 7, aim is never below now), starting at defaultCurrentDays and min(7, now + 2).
3. Ready card:
   - "Your average strain over your last 30 days of check-ins: {averageNow}."
   - "With this change: about {averageAfter} (likely between {averageAfterLow} and {averageAfterHigh})."
   - "Heavier-than-usual days in a month: about {heavierNow} now, about {heavierAfter} with this change."
   - Source: research "Based on published research. Your own check-ins will sharpen this.";
     researchPlusYours "Based on published research and {n1 + n0} of your own days.";
     yours "Based on the pattern in your own check-ins."
   - Research scenarios also: "Studies measured short breaks or breathing practice against fatigue or
     stress, not this score, so the estimate assumes the effect on you is somewhere between none and the
     size seen in studies, most likely about half."
   - Downtime and sleep also: "About {directShare} points of this comes straight from how the score is
     built; the rest is how your other answers tend to differ." (one decimal when below 10)
   - Always: "An estimate, not a promise. Patterns in your own check-ins are not proof of cause."
4. Other statuses: NeedMoreData "This needs 10 check-ins from your last 30 days. You have {have}.";
   Stale "Check in today to bring this up to date."; NeedMoreOfEach "This needs at least 5 days with
   downtime and 5 without. You have {haveWith} and {haveWithout}."; NeedMoreHistory "This needs 14 check-ins
   from the last 90 days. You have {have}."; NeedMoreVariety "This needs at least 3 different sleep ratings.
   You have {have}."; AlreadyEveryDay "You already do this every day. Nice."; AlreadyAtTop "Your sleep
   ratings are already at the top of the scale."; NoClearPattern "Your own check-ins don't show a clear
   pattern for this yet. Here is what research found."
5. "What research found": EvidenceLibrary.tagged("whatif:lunch" etc.), each as wording + "(shortSource)",
   tappable to its Sources entry.

### "Careers and burnout: what studies found"
Field picker (Medicine, Nursing, Law, First response, Technology, Other; defaults to the saved field).
Intro: "These are findings about groups of people in published studies. They are not a forecast for you."
List `EvidenceLibrary.forField(field, "career")`. No calculation of any kind.

## Library: "By the numbers"
Above the articles: entries tagged `context`, grouped by topic in this order with these headings:
definition "What burnout is"; prevalence "How common it is"; sleep "Sleep"; breaks "Breaks";
recovery "Time off and recovery"; helps "What helps". Each row: wording + shortSource, opens Sources.

## Sources screen (Settings > About > Sources, and from every source line)
Header: "Every number in this app comes from a published source that was read and checked on
{checkedOn as a date}." Each entry: wording, figure, "Who was studied: {studied}", "Type of study:
{design}", the citation, a link that opens the browser, and "Read in: {source}".

## Revenue and retention

1. First check-in before the paywall: not onboarded -> onboarding; no access and no check-ins -> the first
   check-in, then Today with its nudge for that session, then the paywall on the next launch or when the user
   leaves Today; no access otherwise -> paywall; access -> tabs. (Simplest form both apps use: after
   onboarding a user with no check-ins and no access sees the check-in flow; once one check-in exists the
   paywall shows as usual.)
2. Paywall: keep everything. Add the trial timeline when a free trial is offered: "Today: full access,
   free." / "Day 5: we remind you the trial is ending." / "Day 7: your plan starts unless you cancel
   before then." Show under Yearly "{price/12} a month, billed yearly" from the store price. Add benefit
   lines "A 7-day outlook from your own check-ins" and "What if estimates backed by published research".
3. Trial reminder: when a purchase starts a free trial, schedule a local notification 5 days later,
   title "Your free trial ends in 2 days", body "You can keep going or cancel in your subscription
   settings." Cancel it when the app finds no active subscription.
4. Settings > Subscription > "Redeem a code": iOS offer-code sheet; Android opens
   https://play.google.com/redeem.
5. Settings > "Bring Burnout Guard to your team": email to `AppLinks.teamsEmail` (placeholder, EDIT ME),
   subject "Burnout Guard for our team". Footer: "Team plans are being set up. Employers would only ever
   see group summaries from people who opt in, never anyone's own check-ins."
6. Weekly recap: Settings > Reminders toggle "Sunday week in review" (off by default) schedules a local
   notification Sundays at 18:00, title "Your week in review", body "See how your week went in Trends.";
   tapping opens Trends.

## Not in scope
No server, accounts, analytics SDK, ads, or data selling. No personal career-outcome estimates.
