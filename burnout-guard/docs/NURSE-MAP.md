# Shiftbloom: the burnout map

A nurse-app feature (`Edition.NURSE` only). The user answers a short profile and seven
questions about how they feel. The app puts them on a two-axis map, explains why, and
gives a plan whose steps get stronger as the map position gets heavier. Everything is
computed on the phone; nothing is sent anywhere.

The research is in `evidence/nurse-map/` and is rebuilt by `tools/nurse_map_analysis.py`
(see its docstring). The numbers the apps use are in `model.json`, bundled as
`nurse-map-model.json` in both cores. `tools/nurse_map_engine.py` is the reference
implementation of this document; Swift and Kotlin must match its golden cases
(`evidence/golden/nurse_map_cases.json`) to 1e-9.

Wording rules of PRODUCT-v2/v3 apply: no diagnosis, no em dashes, no health claims,
"shows a link, not cause" where relevant. The map describes where answers sit compared
with research; it never says the user "has burnout".

## 1. Inputs

`NurseProfile` (all stored on the phone, editable, exported and deleted with the rest):

| Field | Values | Notes |
| --- | --- | --- |
| `sex` | `female`, `male`, `other` | `other` covers "another way" and "prefer not to say" |
| `age` | whole years 18 to 80 | |
| `yearsInNursing` | whole years 0 to 50 | since first RN licence |
| `hoursPerWeek` | whole hours 0 to 100 | usual hours worked, including extra shifts |
| `setting` | `hospital`, `otherInpatient`, `outpatient`, `notPatientFacing` | other inpatient = nursing home, rehab, hospice, inpatient mental health |
| `directCare` | yes / no | spends most time on direct patient care |
| `shiftLength` | `upTo8`, `about10`, `twelvePlus`, `unknown` | usual shift; reuse the core `ShiftLength` cases plus unknown |
| `breaks` | `alwaysUsually`, `sometimes`, `rarelyNever`, `unknown` | able to take breaks on shift |
| `patientsPerNurse` | whole number 1 to 12, or unknown | usual patients per nurse on a shift; only asked when setting is hospital or other inpatient |

`Feelings` (the Copenhagen Burnout Inventory, work-related burnout scale, 7 items,
Kristensen et al. 2005; the inventory is published for free use; confirm before launch):

| # | Question (show exactly) | Answers (index 0..4) |
| --- | --- | --- |
| 1 | Do you feel worn out at the end of the working day? | frequency |
| 2 | Are you exhausted in the morning at the thought of another day at work? | frequency |
| 3 | Do you feel that every working hour is tiring for you? | frequency |
| 4 | Do you have enough energy for family and friends during leisure time? | frequency, REVERSED |
| 5 | Is your work emotionally exhausting? | degree |
| 6 | Does your work frustrate you? | degree |
| 7 | Do you feel burnt out because of your work? | degree |

Frequency answers, index 0..4: "Never or almost never", "Seldom", "Sometimes", "Often", "Always".
Degree answers, index 0..4: "To a very low degree", "To a low degree", "Somewhat", "To a high degree", "To a very high degree".
Nurse wording note: show "working day" as written (it is the validated wording); a helper line under question 2 says "Or before your next shift."

Plus one comparison question, not part of the score (it is the national survey's question):
"Over the past month, how often have you felt burned out from your work?" index 0..4:
"Never", "A few times a year", "A few times a month", "A few times a week", "Every day".

## 2. The two axes

### Across: work-pattern likelihood (0 to 100%)

(The map plot now places the dot by the percentile of this likelihood; see docs/NURSE-NAV.md §6.)

The estimated chance that a US registered nurse with this work pattern felt burned out a
few times a week or more. Logistic: `p = 1 / (1 + exp(-LP))`.

`LP = Σ β_f · x_f + offsets`, with β from `model.survey.coefficients`:

| Feature | x |
| --- | --- |
| `const` | 1 |
| `female` | female 1, male 0, other `model.survey.femaleShare` |
| `age10` | `a = (clamp(age, 20, 79) - 45) / 10` |
| `age10_sq` | `a²` |
| `years10` | `(clamp(yearsInNursing, 0, 45) - 15) / 10` |
| `hours_to40_10` | `h = clamp(hoursPerWeek, 0, 80)`; `(min(h, 40) - 36) / 10` |
| `hours_over40_10` | `max(h - 40, 0) / 10` |
| `hospital`, `inpatient_other`, `outpatient` | 1 for the matching setting, else 0 (`notPatientFacing` is the reference) |
| `patient_care` | 1 if `directCare` |

Offsets, using pooled log odds ratios `L(id) = model.meta[id].logOR` and `c = model.centering`
(each offset is zero for a typical nurse, so an unknown answer adds nothing):

- staffing (only when `patientsPerNurse` is known): `L(staffing) · (clamp(n, 1, 12) - c.staffingPatients)`
- shift (only when known): `L(shift12) · ([twelvePlus] - c.shift12Share) + L(shift10) · ([about10] - c.shift10Share)`
- breaks (only when known): `L(breaksRarely) · ([rarelyNever] - c.breaksRarelyShare) + L(breaksSometimes) · ([sometimes] - c.breaksSometimesShare)`

`[x]` is 1 when true, else 0.

`nationalPercentile`: where `p` falls among US nurses' survey-model estimates.
`q = model.survey.quantiles` (101 values, q[0] is the minimum, q[100] the maximum, non-decreasing).
If `p <= q[0]` → 0; if `p >= q[100]` → 100; else find the largest `i` with `q[i] <= p`
(then `q[i+1] > p`) and return `i + (p - q[i]) / (q[i+1] - q[i])`. The UI rounds half away from zero.

`factors`: one row per factor that applies, each an odds multiplier against a typical nurse,
`exp(term)`, sorted by `|term|` descending (ties keep the order below). Shown as
"about 1.4 times the odds" (two significant figures) or "about 0.7 times". The UI lists only
factors whose multiplier is below 0.95 or above 1.05, at most five, and says "Close to typical"
when none are:

| id | term |
| --- | --- |
| `hours` | `β_to40·((min(h,40) - 40)/10) + β_over40·(max(h-40,0)/10)` (typical: 40 hours) |
| `age` | `β_age10·a + β_age10_sq·a²` (typical: 45) |
| `years` | `β_years10·((clamp(y,0,45) - 15)/10)` (typical: 15 years) |
| `setting` | `Σβ_setting·x_setting - β_hospital` (typical: hospital) |
| `directCare` | `β_patient_care·(x - 1)` (typical: direct care) |
| `sex` | `β_female·(x_female - femaleShare)` |
| `staffing`, `shift`, `breaks` | the offsets above, when known |

### Up: how you feel (0 to 100)

`cbiScore` = mean of the 7 item scores, where an answer with index `k` scores `25·k`, except
item 4 scores `100 - 25·k`. All 7 answers are required. Bands from the published scoring:
under 50 "low", 50 to 74 "moderate", 75 to 99 "high", 100 "severe". Show the band only as
"Studies using this questionnaire call scores of 50 to 74 moderate" style sentences, never "you have".

## 3. Level and plan

`level` (1 to 4):

1. From the score: `cbiScore < 35` → 1; `< 50` → 2; `< 75` → 3; otherwise 4.
   (35 is this app's own early-warning line, not a published cut-off; say so in "How this works".)
2. If `nationalPercentile >= 75` and the level is 1 or 2, add 1.

| Level | Name | Map colour |
| --- | --- | --- |
| 1 | Steady | green |
| 2 | Watch | yellow |
| 3 | Strained | orange |
| 4 | Heavy | red-orange (not alarm red) |

`plan(level)`: ordered step ids. Each level keeps the steps below it and puts its own first.

| Level | Steps added (in order) |
| --- | --- |
| 1 | `unwind` (the three games), `breathing-1` (existing one-minute breathing) |
| 2 | `paced-breathing` (4 min), `protect-breaks` (break reminder) |
| 3 | `muscle-relaxation` (8 min), `body-scan` (6 min), `plan-recovery` |
| 4 | `talk-to-someone` |

So level 4 is `[talk-to-someone, muscle-relaxation, body-scan, plan-recovery, paced-breathing, protect-breaks, unwind, breathing-1]`.

Step copy (title / one line):
- `unwind`: "Unwind for a minute" / "Three light games for a short break."
- `breathing-1`: "One-minute breathing" / "A slow breath in, a longer breath out."
- `paced-breathing`: "Four minutes of paced breathing" / "Breathe in for 4, hold for 4, out for 6. The app keeps time."
- `protect-breaks`: "Protect your next break" / "Set a reminder to step away for a few minutes on your next shift."
- `muscle-relaxation`: "Muscle relaxation, 8 minutes" / "Tense and release one muscle group at a time."
- `body-scan`: "A guided body scan, 6 minutes" / "Move your attention slowly from head to feet."
- `plan-recovery`: "Plan some recovery" / "Ideas for time off, your schedule and asking for support."
- `talk-to-someone`: "Talk with someone you trust" / "A counselor, your employee assistance program, or your doctor can help you think this through."

Level 4 also shows, above the plan: "If you are in crisis or thinking about harming yourself,
call or text 988 in the US, or your local emergency number." with a call button (tel:988).
Every level shows the wellness disclaimer.

`plan-recovery` opens a short page: three short cards (no medical claims):
1. "Time off": "Look at your next four weeks and choose one stretch of days off to protect."
2. "Your schedule": "Nurses with more say over their shift length reported less exhaustion. If you can, ask about self-scheduling or a different shift pattern." + the `schedule-choice` evidence.
3. "Staffing and breaks": "Research links heavy patient loads and missed breaks with burnout. Raising it with your manager, a unit council or your union is not complaining; it is part of the picture." + staffing evidence.

`talk-to-someone` opens a page: "Many employers offer a free, confidential employee assistance
program (EAP). Your HR page or badge card usually lists the number." Then "A licensed
counselor or therapist", "Your primary care doctor", "A peer support group for nurses", the
988 line, and the `interventions-nurses-2024` evidence.

## 4. Guided sessions

A shared timed-step player (big text, a progress ring, pause and stop, screen kept on,
haptic tick on step change, Reduce Motion respected). Completing `paced-breathing`,
`muscle-relaxation` or `body-scan` records today in the breathing log (counts for What if).

- `paced-breathing`: 240 s of cycles: "Breathe in" 4 s, "Hold" 4 s, "Breathe out" 6 s (17 full
  cycles = 238 s, then "Done" 2 s). The circle grows on "in", holds, shrinks on "out".
- `muscle-relaxation` (480 s): "Get comfortable, sitting or lying down." 20 s; then for each of
  hands and forearms, upper arms, shoulders, face, chest and stomach, legs, feet:
  "Tense your {group}... hold." 7 s, "Let go. Notice the difference." 23 s
  (7 groups x 30 s = 210 s); then "Now go round again, more gently." 10 s and the same 7 groups
  with "Tense lightly" 5 s / "Release" 25 s (210 s); then "Breathe normally and rest." 30 s. Total 480 s.
  If any part is painful, the first screen says: "Skip any area that hurts."
- `body-scan` (360 s): "Settle in and close your eyes if you like." 20 s; then 8 areas, 40 s each:
  top of your head, face and jaw, neck and shoulders, arms and hands, chest and breathing,
  stomach and back, hips and legs, feet; "Notice the area. If it feels tight, let it soften."
  Then "Notice your whole body, then open your eyes." 20 s. Total 360 s.

Steps are data (`GuidedSession(id, title, steps: [(text, seconds)])`) in core, so they can
later move into the content pack.

## 5. Screens (nurse app)

Layout and entry points are now set by docs/NURSE-NAV.md (the My plan tab, the "Where you
are" card, the square map with quadrant labels and its axis titles). Where this section
disagrees with it, NURSE-NAV.md wins.

1. **Entry points**: a card on Today below the Unwind card, "Where am I on the burnout map?"
   with the MAP illustration, and a row in Trends ("Burnout map").
2. **Questions**: two short pages. "About your work" (profile, prefilled from last time; each
   question has "Not sure" where the table allows unknown) and "How you've been feeling"
   (the 7 items, one at a time, plus the comparison question). About 2 minutes.
3. **Your map**: a square plot. X axis "Work-pattern likelihood" 0 to 100%, Y axis "How you
   feel (score)" 0 to 100. Four horizontal bands for the levels' score ranges (0-35, 35-50,
   50-75, 75-100) in soft level colours, with a dashed vertical line at the US median
   (`p` at q[50]) and a shaded strip right of the 75th percentile (`q[75]`). The user's
   dot, plus up to the last 6 earlier results as a faded trail with arrows. Accessible
   summary: "Your score is {s} of 100 and your work-pattern likelihood is {p}%, higher than
   about {pct}% of US nurses. Level {n}: {name}."
   Below: the level card, the plan, "Why you're here" (the factors list), and "Compared
   with nurses nationally" (the comparison answer next to the 2021 national distribution).
4. **How this works**: the equation written out, data sources, the meta-analysis forest
   plot, honest limits (see §7), and the charts in §6.
5. Retake any time; a gentle prompt on Today after 14 days since the last result.

Results stored: `{date, cbiScore, likelihood, percentile, level}` (keep the last 24) and
the profile. On-device only, excluded from backups, included in Export, removed by Delete.

## 6. Research charts ("What the research shows", on How this works and in the Library)

All from `model.json`; each has a one-sentence takeaway and its source line.
1. "Burnout among US nurses jumped in 2020": share feeling burned out a few times a week
   or more, 2019 vs 2020 vs 2021 (`survey.prevalence`). Bars.
2. "Younger and newer nurses report more burnout": by age group and by years in nursing. Bars.
3. "Long weeks go with more burnout": by weekly hours band. Bars.
4. "Every extra patient adds up": odds of high burnout vs patients per nurse, curve
   `OR(n) = exp(L(staffing)·(n - 4))` for n = 4..10 with the 95% band from the pooled CI.
5. "Our meta-analysis": forest plot for each pooled factor (studies as squares sized by
   weight with CI whiskers, pooled diamond), with k and I².
6. "Where hospital nurses stand": by setting. Bars.

## 7. Honest limits (shown on How this works)

- The work-pattern model separates nurses only modestly (AUC about 0.65, checked by
  five-fold cross-validation, and well calibrated). How you feel matters more than any
  work fact, which is why it is the up axis.
- The survey asked about 2021, a pandemic year; the national rate was 27% in 2019.
- Studies show links, not cause. Effects from other studies are added as if they apply on
  top of the US survey; that is an assumption.
- The map is a reflection tool, not a diagnosis.

## 8. Wording for the level card

- 1 Steady: "Your answers sit in the steady zone. Keep the small habits that help."
- 2 Watch: "Some signs of strain. A few minutes of recovery each day can help you stay ahead of it."
- 3 Strained: "Your answers are in the range studies call moderate. It's worth making room for stronger recovery and looking at what's driving it."
- 4 Heavy: "Your answers are in the range studies call high. You don't have to handle this alone: talking with someone is a strong next step."

## 9. Where you could be (projections)

A chart on the map screen, below the level card, with three lines over the next 12 weeks,
all in work-related burnout score points (the up axis). Reference: `project()` in
tools/nurse_map_engine.py; golden cases in `projectionCases` of
evidence/golden/nurse_map_cases.json (tolerance 1e-9). Inputs come from `projection` in
the model file.

Let S0 be today's score, SD = `scoreSD` (22.28), g, gLo, gHi = `programG`, `programGLo`,
`programGHi` (-0.71, -1.27, -0.14), r(w) = min(w / `rampWeeks`, 1) for weeks w = 0..12.

1. **If nothing changes** (`none`): S0 every week. No band. Dot stays where it is.
2. **With a typical program** (`program`): S0 + r(w) x g x SD, band from gLo and gHi.
   This is the average change in trials of nurse burnout programs (mindfulness, yoga,
   relaxation, support groups) against groups who carried on as usual.
3. **Your plan with Burnout Guard** (`plan`): the nurse chooses
   - practice days a week, 0 to 7 (default 3); dose = min(days / `referenceDaysPerWeek`, 1);
   - any of the work changes available to them (`work_changes_available`, in this order):
     `breaks` (if breaks are rarely/never or sometimes): "Take my breaks on most shifts";
     `shift` (if shifts are about 10 or 12+ hours): "Shifts of 8 hours or less";
     `hours` (if over 40 hours a week): "Cap my week at 40 hours".
     Changes that are not available are ignored.
   Work points = (lp after changes - lp today) x `oddsToEffectSize` x SD (zero or less),
   where lp is the map's linear predictor. The line is
   S0 + r(w) x (g x SD x dose + work points), band from gLo and gHi with the same work points.
   The dot's across position moves to the percentile after the changes.

Every value is clamped to 0..100. For each line show the week-12 score and its level
(`level_for(score, percentile of that line)`), for example "Level 3 now, about Level 2 by
week 12". A small map under the chart shows the three end points (hollow for none, outline
for program, filled for plan) with today's dot.

Labels and wording (no promises, no em dashes):

- Title: "Where you could be"
- Line names: "If nothing changes", "With a typical program", "Your plan"
- Under the chart: "Estimates from studies of nurses, not a prediction for you. The
  program line is the average change in trials of burnout programs. Your plan uses the
  same trials, scaled by how often you plan to practice, plus the work changes you picked,
  using the survey links on this map. Burnout Guard itself has not been tested in a trial."
- How this works adds a "Projections" card with the three formulas in plain words, the
  sources (Jiménez-García 2026 for g; Sikaras 2022 for SD; Chinn 2000 for turning odds
  into points) and the assumptions: the change builds over 8 weeks then holds; practice
  above 6 days a week adds nothing; work changes are links, not proven causes.
- Accessibility summary: "If nothing changes, about S0. With a typical program, about X by
  week 12. With your plan, about Y by week 12."
- The plan's days and work changes are saved with the map (not exported to anyone else)
  and included in Export, cleared by Delete.

## 10. What helps (ranked for you)

The answer to "what can I do that the evidence says lowers burnout?", one tap away.
Reference: `what_helps()` in tools/nurse_map_engine.py; golden cases `whatHelpsCases`.

**Where it lives (easy to find):**
- Today: a card "What helps you most" right below the burnout map card, showing the top
  two items (name, "about N points lower", evidence chip) and "See what helps".
- Map screen: a prominent button "What helps you most" directly under the level card.
- Library: first row of the nurse section, "What helps: ranked for you".
- Nurse app only. Works before the map is taken (profile = null): then only `program`
  is ranked, and a card says "Take the 2-minute map to see which work changes would help
  you most" with a button.

**Ranked list** (one horizontal bar chart, longest bar at the top, all in the same unit):
"Points lower on your burnout score (0 to 100)". Each row:
- plain name and the points ("about 16 points lower"), whole numbers; the program row
  shows its range as a whisker ("likely 3 to 28");
- evidence chip: `pooledTrials` "Trials, pooled" (strongest), `pooledSurveys`
  "Surveys, pooled", `surveys` "Survey link";
- one plain sentence of why, and an action button.

| id | Name | Why (plain) | Action |
| --- | --- | --- | --- |
| program | "A relaxation or mindfulness routine" | "In trials, nurses who did programs like this for about 8 weeks scored lower than nurses who did not." | "Start a guided session" (opens the guided sessions: paced breathing, muscle relaxation, body scan) |
| breaks | "Take your breaks on most shifts" | "Nurses who could take their breaks had lower burnout than those who rarely could." | "Remind me to take a break" (the existing 4-hour break reminder) + "Add to my plan" |
| shift | "Shifts of 8 hours or less" | "Nurses on shorter shifts reported less burnout than nurses on 12-hour shifts." | "How to ask for it" (the plan-recovery page) + "Add to my plan" |
| hours | "Cap your week at 40 hours" | "Burnout rose with every extra hour past 40 in the national survey." | "How to ask for it" + "Add to my plan" |
| staffing | "{n} fewer patients per nurse on your unit" | "Units with fewer patients per nurse had less burnout in every study we pooled." | "Talk to someone about it" (talk-to-someone page) |

"Add to my plan" toggles that work change in the saved projection plan (§9) and shows
"In your plan" when on. The program row shows "In your plan: N days a week".

**Also showed promise** (below the ranked list, no bars, because their results are on
other scales): from `interventions` in the model, grouped: muscle relaxation
(pmr-covid-nurses, pmr-icu-nurses) with "Try muscle relaxation"; supervision and peer
support (interventions-nurses-2024) with "Talk to someone"; a say in your schedule
(schedule-choice) with "How to ask for it". Each shows its `wording` and source line.

Footer: "Points are estimates on the up axis of your map, from studies of nurses. Trials
test a program directly; surveys show links, not proof. Burnout Guard itself has not been
tested in a trial."

## 11. Plain-language charts

Every chart in the nurse app follows these rules:
- Title is the finding in plain words. Under it, one bold line "What this means for you:"
  plus a sentence (the chart's takeaway, written for a tired nurse on a break).
- Axis labels in everyday words; no "odds ratio", "k", "I²", "log" or "CI" in the main
  view. Technical detail goes into a collapsed "See the numbers" section under the chart.
- Effects of work factors are shown as "out of 100 nurses": with the 2021 national rate
  (51%), a factor with odds ratio R gives `per_hundred(R)` nurses with high burnout
  (golden `perHundredCases`). Example: rarely getting breaks, 63 out of 100 instead of 51.
- The forest plot becomes a simple chart "What raises burnout, out of 100 nurses": one
  row per pooled factor, a dot at 51 (typical) and a dot at `per_hundred(OR)` joined by a
  line, labelled "+N nurses". The full forest plot moves into "See the numbers".
- The staffing curve's y axis becomes "Nurses out of 100 with high burnout" (per_hundred
  of the curve's odds ratio vs 4 patients, using 4 patients as the 51% baseline).
- The map plot: a "You" label beside the dot; axis titles "How burned out you feel" (up)
  and "How hard your work pattern is, compared with US nurses" (across); a one-line key
  under it: "Up and to the right is harder. Your plan below shows how to move down."
- Every chart keeps an accessibility summary that states the takeaway in words.

## 12. Quick check and Full check

People shouldn't feel they must answer many questions, so the map offers two lengths. The
Quick check asks only the highest-yield questions. Reference: `quick_profile`,
`quick_answers` and `cbi_score` in tools/nurse_map_engine.py; golden cases in
`quickCases` of evidence/golden/nurse_map_cases.json.

| | Quick check | Full check |
| --- | --- | --- |
| Work questions | sex, age, years in nursing, hours per week, setting (5) | all 9 in section 1 |
| How you feel | items 1, 2, 5 and 7 (4) | all 7, plus the national comparison question |
| Total | 9 questions, about 1 minute | 17 questions, about 3 minutes |

**Why these items.** The choice was tested on the 2022 national survey (NSSRN, 41,198 nurses
with complete answers, survey weights, model coefficients as in section 2). In the Quick
check, direct care is assumed unless the setting is not patient-facing (about 9 in 10 nurses
in patient-facing settings give direct care), and the model's female share stands in for
"other".

| Work questions asked | AUC | Agreement with full model (r) | "Heavier than X of 100" differs by: median, 80th, 90th centile |
| --- | --- | --- | --- |
| All six survey questions (full model) | 0.644 | 1.000 | 0, 0, 0 |
| Sex, age, years, hours, setting (Quick check) | 0.641 | 0.983 | 0, 0, 6 |
| Age, years, hours, setting | 0.636 | 0.962 | 4, 8, 24 |
| Years, hours, setting | 0.634 | 0.938 | 5, 15, 26 |

Sex is one tap but carries real signal, so it stays in. Age and years overlap, but both
are needed to keep the percentile steady. Shift length, breaks and staffing come from
other studies, not the survey, so they stay "unknown" in the Quick check. The Full check
asks them, and What helps then ranks them.

For the 4 feelings items, the Copenhagen Burnout Inventory work-related scale has
Cronbach's alpha 0.89 in 928 US hospital nurses (Montgomery 2021, which also notes the
CBI is free to use). If the items are treated as equally strong, 4 of the 7 items give
a score that correlates about 0.96 with the full 7-item score. The 4 chosen items avoid
the reversed item (4), which usually loads weakest, and cover both answer scales. The
score is the mean of the answered items on the same 0 to 100 scale, so the levels,
projections and What helps all work unchanged.

**On screen**
- The questions start with a choice:
  - "Quick check": "9 questions, about a minute. Nearly as accurate."
  - "Full check": "17 questions, about 3 minutes. The most accurate, and it unlocks shift,
    break and staffing advice."
- The free snapshot starts on the Quick check.
- The result records which check was used. After a Quick check, the Where you are card shows
  "From a Quick check" with a link, "Take the Full check for the most accurate map".
- The Full check prefills everything the user already answered.
- Retakes default to the check used last time.
- History dots don't distinguish the two checks.

## 13. Nurses like you (sex and age)

Context from the national survey: how common frequent burnout was among nurses of the
user's sex and age. Reference: `nurses_like_you` in tools/nurse_map_engine.py; golden
cases in `likeYouCases`. The table is `survey.bySexAge` in model.json, built by
`tools/nurse_map_analysis.py --sex-age <puf.dta>`, with 95% CIs from the 80 replicate
weights.

**What the data shows (NSSRN 2022, burned out a few times a week or more in 2021)**

| Age | Women | Men |
| --- | --- | --- |
| Under 30 | 60% (57 to 63) | 60% (49 to 71) |
| 30 to 39 | 59% (57 to 61) | 56% (51 to 62) |
| 40 to 49 | 54% (52 to 56) | 47% (41 to 54) |
| 50 to 59 | 48% (46 to 50) | 41% (35 to 46) |
| 60 or older | 38% (36 to 40) | 29% (24 to 34) |

- Burnout eases with age for both sexes, but more slowly for women. There is no gap
  under 30, and about 9 points at 60 or older.
- In the model, a sex-by-age term is clearly non-zero (beta 0.19 per 10 years for women,
  SE 0.06, z 3.0). It barely changes cross-validated accuracy, though (AUC 0.6458 with it,
  0.6450 without; `survey.sexAgeInteraction`). So the map's equation stays as it is, and
  this is shown as context, not as a different score.
- The survey only records women and men. For "other", the line uses all nurses of that age.

**On screen**
- The snapshot and the Where you are card get one line under the takeaway, from
  `nurses_like_you(...).text`. For example: "Among US women nurses aged 40 to 49, 54% felt
  burned out a few times a week or more in 2021 (men the same age: 47%)." It uses
  the saved profile's sex and age.
- Hard truths gets a new card, "For women, burnout eases less with age"
  (tools/nurse_findings.py, `gender-age`).
- Wording: it's a group figure from 2021, not a prediction about the user. Under the line, a
  small note: "A national survey figure, not a prediction about you."
