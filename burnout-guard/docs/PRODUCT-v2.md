# Burnout Guard v2: product specification for the Outlook, What-if, Evidence and revenue features

Both platforms implement the same thing with the same wording. The math is in SPEC-engines.md.
The published numbers are in `burnout-guard/evidence/evidence.json` and reach code only through the
generated files (never typed by hand).

## Wording rules (binding on every string)

- General wellness education. No diagnosis, no medical advice, no symptom checker.
- The projection is called the **Outlook**. The estimate tool is called **What if**. Never "risk score",
  "high risk", "abnormal", "clinical", "diagnose", "treat", "predicts burnout", "medical-grade".
- Burnout is described the WHO way: an occupational phenomenon, not a medical condition.
- Never name a disease or disorder (depression, anxiety disorder, insomnia) as something the app detects.
- Every published number shown carries its source (authors, year) and opens the Sources screen entry.
- Research findings are about groups in studies. Say "in a study of ...", "was linked with", "may", "might".
  Use "reduces" or "lowers" only where the evidence entry has `causal: true`.
- Personal patterns are "patterns in your own check-ins, not proof of cause".
- No personal probability of leaving a job, leaving the profession, or retiring early is ever computed or shown.
  Career findings are shown only as what published studies of groups found.
- No em dashes in user-facing text. Plain, calm sentences.

## Data model changes

- CheckIn gains optional `tookLunchBreak` (true / false / not answered), about yesterday.
  - iOS: optional Codable field; old files decode as not answered.
  - Android: nullable column; because no Android version has shipped, change schema version 1 in place.
- New breathing log: the set of days on which the user finished the breathing exercise (all 6 breaths).
  - iOS: `breathingDays: [DayKey]` in StoredData (optional on decode). Android: a Room table.
  - Included in export and removed by "Delete all my data".
- Export JSON gains `tookLunchBreak` per check-in (omitted when not answered) and a top-level `breathingDays` array.
- Anonymous weekly insight payload: unchanged. The new fields never leave the device.

## Check-in flow change

Still five screens. Screen 5 becomes "Yesterday's recovery":
1. "Did you get real downtime yesterday?" Yes / Not really (required, unchanged).
2. Below it, optional: "And a real lunch break, away from work?" Yes / No / Didn't work yesterday (the last stores "not answered").
   Helper line: "Optional. It helps the What if tool learn from your own days."

## New tab: Outlook (between Trends and Library)

Tab order: Today, Trends, Outlook, Library, Settings.

### Section 1: "Your week ahead"
- Status needMoreData: card "Your outlook unlocks after 14 check-ins" with a progress bar (have / 14) and one line:
  "It needs enough of your own mornings to be worth showing."
- Status needRecentData: "Check in on a few more recent mornings to refresh your outlook."
- Status stale: "Check in to refresh your outlook."
- Status ready:
  - Headline from the week level: steady -> "A steady week ahead"; building -> "Strain may be building";
    heavyStretch -> "A heavier stretch may be ahead". Sub-line from direction: rising -> "Trending up from your recent average.";
    easing -> "Trending down from your recent average."; level -> "Close to your recent average."
  - A 7-day chart: the expected value per day as a line with points, the low-high range as a shaded band,
    a dashed line at the "heavier than your usual" threshold, weekday labels. Accessible description lists each day.
  - A row per day: weekday, expected strain (whole number), range "low to high", and a tag for
    likelyHeavier ("Likely heavier") or possiblyHeavier ("Could be heavier"); typical days have no tag.
  - "About N of the next 7 days may be heavier than your usual." (N = expectedHeavierDays rounded)
  - Accuracy line when available: "Looking back over your last {evaluated} check-ins, this outlook was typically off by about
    {typicalError} points, and within 10 points {within10 as percent} of the time." When not available:
    "There isn't enough history yet to measure how accurate this is for you."
  - Footnote: "The outlook extends the trend in your own check-ins. It is a general wellness estimate, not a diagnosis
    or a prediction of any medical condition." and a "How this works" link.
- "How this works" screen (plain language): what goes in (your own strain scores), the two methods (a damped trend,
  or your recent average when that has been more accurate for you), how accuracy is measured (by predicting days it
  had not seen yet and comparing), what the range means (about 8 in 10 days should land inside it), what "heavier
  than your usual" means (your own top quarter of days), and its limits (it cannot see a schedule change, a bad call
  night, or anything else that has not happened yet).

### Section 2: "What if"
Four cards, each opening a detail screen: "Take a real lunch break", "Get real downtime more evenings",
"Sleep a little better", "A minute of slow breathing".
Detail screen layout:
1. One-sentence description of the change.
2. Controls: for habit scenarios two steppers, "Days a week now" and "Days a week you'd aim for" (0 to 7; aim >= now).
   Sleep has no controls ("one point better on the 1 to 5 scale").
3. Result card when available:
   - "Your 30-day average strain: {averageNow} now, about {averageAfter} with this change (range {low} to {high})."
   - "Heavier-than-usual days in a month: about {before} now, about {after} with this change."
   - Source line: research -> "Based on published research. Your own check-ins will sharpen this.";
     researchPlusYours -> "Based on published research and {n1 + n0} of your own days.";
     downtime and sleep -> "Based on the pattern in your own check-ins."
   - For downtime and sleep also: "{direct} points of this come straight from how the score is built; the rest is how
     the rest of your morning tends to differ."
   - Caveat line, always: "An estimate, not a promise. Patterns in your own check-ins are not proof of cause."
4. When not available: the reason (needs 10 check-ins in the last 30 days; needs at least 5 days of each kind; needs
   more variety in sleep ratings), with counts.
5. "What research found" list: the evidence entries tagged for this scenario, each as its consumer wording plus source,
   tappable to the Sources entry.

### Section 3: "Careers and burnout: what studies found"
- A field picker (Medicine, Nursing, Law, First response, Technology, Other; shared with the optional field setting).
- The evidence entries tagged `career` for that field (plus those tagged for all fields), each as consumer wording plus
  source. Intro line: "These are findings about groups of people in published studies. They are not a forecast for you."
- No calculation of any kind in this section.

## Library addition: "By the numbers"
A section above the articles listing evidence entries tagged `context` (prevalence by field, sleep, breaks, recovery,
what helps), grouped by topic, each with source.

## Sources screen (Settings > About > Sources, and reachable from every source line)
Every evidence entry: consumer wording, the figure, who was studied, study type in plain words, full citation, link
(opens the browser), and "Checked against the original on {date}". Header: "Every number in this app comes from a
published source that was read and checked."

## Revenue and retention changes

1. **First check-in before the paywall.** After onboarding, a user without access who has no check-ins does the first
   check-in, sees its result screen (their nudge), then the paywall. Root order: not onboarded -> onboarding;
   no access and no check-ins -> first check-in; no access -> paywall; else tabs.
2. **Paywall**: headline unchanged; add a three-step trial timeline when a free trial is offered
   ("Today: full access, free." / "Day 5: we remind you the trial is ending." / "Day 7: your plan starts unless you cancel.");
   show the per-month equivalent under Yearly ("$8.25 a month, billed yearly", computed from the store price);
   add the benefit lines "A 7-day outlook from your own check-ins" and "What-if estimates backed by published research";
   keep every existing disclosure, Restore, Terms, Privacy.
3. **Trial reminder**: when a purchase starts a free trial, schedule one local notification 5 days later:
   title "Your free trial ends in 2 days", body "You can keep going or cancel in your subscription settings."
   Cancel it if the user has no entitlement when the app next refreshes.
4. **Offer and promo codes**: Settings > Subscription > "Redeem a code" (iOS: the system offer-code sheet;
   Android: open the Google Play redeem link).
5. **Teams**: Settings > "Bring Burnout Guard to your team", opening an email to the address in AppLinks
   (placeholder, EDIT ME) with subject "Burnout Guard for our team". One line under it:
   "Employers only ever get group-level summaries, and only if each person opts in."
6. **Weekly recap**: an optional local notification on Sundays at 18:00, "Your week in review is ready", opening
   Trends. Toggle in Settings > Reminders, off by default, requires notification permission.
7. **Milestone progress**: the Outlook locked card shows progress toward 14 check-ins (item above); Today shows
   "Outlook unlocks in N more check-ins" under the streak line until it unlocks.

## Not in scope
No server, no accounts, no analytics SDK, no ads, no selling or sharing data. No personal career-outcome estimates.
