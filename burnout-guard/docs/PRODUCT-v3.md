# Burnout Guard v3: week in review, feedback, widget, store readiness

Same wording rules as PRODUCT-v2.md (wellness only, no diagnosis, no em dashes,
whole numbers rounded half away from zero).

## Week in review

Logic: `WeekReview.make(checkIns, breathingDays, today)` in both cores.

Where: a card at the top of Trends, "Your week in review" with the date range and the
headline, opening the full screen. The Sunday recap notification opens Trends, so the
card is the first thing seen.

Screen title "Your week in review", sub-line "{firstDay} to {lastDay}" (e.g. "Nov 23 to Nov 29").

Headline:
- noCheckIns "No check-ins this week yet."
- firstWeek "Your first week of check-ins."
- lighter "A lighter week than the one before."
- similar "Much like the week before."
- heavier "A heavier week than the one before."

Rows (hide a row whose value is missing):
- "Check-ins: {checkIns} of 7"
- "Average strain: {averageStrain}" plus " (the week before: {previousAverageStrain})" when present
- "Sleep {averageSleep} · Energy {averageEnergy} · Mood {averageMood}" (one decimal, "out of 5")
- "Days with real downtime: {downtimeDays} of {checkIns}"
- "Lunch breaks: {lunchBreakDays} of {lunchAnswered} days answered" (only when lunchAnswered > 0)
- "Breathing sessions: {breathingSessions}"
- "Lightest day: {weekday}" and "Toughest day: {weekday}" (only when present)

Card "One thing for next week":
- checkIn "Check in on a few mornings so next week has something to show."
- downtime "Plan one evening with work properly switched off."
- sleep "Protect a wind-down time before bed on a few nights."
- lunch "Take a real lunch break on two more days."
- keepGoing "Keep doing what's working, and notice what that is."

Footer: the standard disclaimer.

## Send feedback

Settings > About > "Send feedback": opens an email to `links.supportEmail` from the content
file (fall back to teamsEmail), subject "Burnout Guard feedback", body two blank lines then
"App: {platform} {versionName} (build {build}), {OS name} {OS version}". Nothing else about
the user or their check-ins is included.

## Android home-screen widget

"Burnout Guard" widget, 2x1 or wider. Private by design: it never shows scores, moods or nudges.
- Not checked in today: "Good morning" and a "Check in" button that opens the app straight into
  the check-in flow.
- Checked in today: "Checked in today" and "{n} mornings in a row" (hide when n < 2).
- Updates when a check-in is saved or deleted, and after midnight.

## Store readiness

- Store screenshots: phone, light theme, sample data, 1080 x 1920 (9:16) PNG: Today with a nudge,
  Outlook, What if (lunch), Trends with the week card, Library "By the numbers", Week in review.
- Google Play release: a signed Android App Bundle built by CI with the owner's upload key
  (repository secrets), see docs/RELEASING.md.
