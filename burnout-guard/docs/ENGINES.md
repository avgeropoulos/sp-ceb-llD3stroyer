# Outlook and What-if engines: exact specification

Swift (`Sources/BurnoutGuardCore`), Kotlin (`android/core`) and the Python reference
(`tools/reference_engines.py`) implement this text. The Python reference writes
`evidence/golden/engine_cases.json`; the Swift and Kotlin test suites must reproduce every
number in it to within 1e-9 and every status and label exactly.

## 0. Shared definitions

**Arithmetic.** IEEE double. Every sum is accumulated left to right in the stated order,
starting from 0.0. `clamp(x, lo, hi) = min(max(x, lo), hi)`. No output may be NaN or infinite.
`roundHalfAway(x)`: `w = floor(|x|)`; if `|x| - w >= 0.5` then `w + 1` else `w`; with the sign of x.
(This is Swift's `rounded()`. Kotlin's and Python's `round()` send halves to even and must not be used.)

**Days.** A day is a calendar date (year, month, day) with no time zone. `days(a - b)` is the
signed number of calendar days from b to a. `D + n` is calendar-day addition.

**Check-ins.** Fields: day, sleep, energy, mood (integers 1..5), signals (count of body signals),
hadDowntime (bool), tookLunchBreak (true, false or unknown; about yesterday, like hadDowntime).
Input check-ins are unique per day. If more than one exists for a day, keep the one with the latest
recordedAt (tie: the last in input order). Only check-ins with `day <= today` are used.
`obs` = those check-ins in ascending day order.

**Scores** (all three are exact multiples of 0.01, computed from integer hundredths):
- `strain` is the existing score: the value of
  `0.25*((5-sleep)/4.0) + 0.20*((5-energy)/4.0) + 0.25*((5-mood)/4.0) + 0.15*(min(signals,3)/3.0) + 0.15*(hadDowntime ? 0 : 1)`
  summed left to right, then `roundHalfAway(total * 100)`. This reproduces the shipped iOS score
  exactly, including the 39 answer combinations whose true value ends in .5 but whose double
  evaluates just below it.
- `core = (625*(5-sleep) + 500*(5-energy) + 625*(5-mood) + 500*min(signals,3)) / 100.0` (0..85),
  the score without the downtime item.
- `rest = (500*(5-energy) + 625*(5-mood) + 500*min(signals,3)) / 100.0` (0..60),
  the score without the sleep and downtime items.

**The series.** `x` of a check-in always means its `strain` as a double.

**Breathing log.** A set of days on which the user finished the breathing exercise. Days after
today are ignored.

**Statistics.** `mean` of an empty list is undefined and is never taken. Sample variance
`var(xs) = sum((x - mean)^2) / (n - 1)`, and 0 when n < 2. `sd = sqrt(var)`.

**Normal CDF.** `Phi(x) = 0.5 * (1 + erf(x / sqrt(2)))` with Abramowitz-Stegun 7.1.26:
`t = 1 / (1 + 0.3275911*|x|)`,
`y = 1 - (((((1.061405429*t - 1.453152027)*t) + 1.421413741)*t - 0.284496736)*t + 0.254829592)*t*exp(-x*x)`,
`erf(x) = y` for x >= 0 and `-y` for x < 0.

**Constants.** `Z80 = 1.2815515655446004`, `PHI = 0.9`.

**Anchors.** If obs is empty nothing below is computed: the Outlook is `needMoreData(have 0)` and
every What-if is `needMoreData(have 0)`. Otherwise `L` = the last day in obs.
`W` = check-ins with `0 <= days(L - day) <= 89`, `m = |W|`.
`B` = check-ins with `0 <= days(L - day) <= 29`, `nB = |B|`.

**Heavier threshold `T`.** Sort the x values of W ascending, `v[0..m-1]`. If m < 2, `T = 40`.
Else `r = 0.75*(m-1)`, `f = floor(r)`, `c = min(f+1, m-1)`, `p75 = v[f] + (r - f)*(v[c] - v[f])`,
`T = max(p75, 40)`. A day is *heavier than usual* when its x >= T.

## 1. Outlook

### 1.1 Status (first match wins)
1. obs empty, or `m < 14`: `needMoreData(have: m, need: 14)`.
2. `days(today - L) > 3`: `stale(lastDay: L)`.
3. `recent < 7`, where `recent` = check-ins with `0 <= days(L - day) <= 13`: `needRecentData(have: recent, need: 7)`.
4. Otherwise `ready`.
Every status also reports `remaining = max(14 - m, 7 - recent, 0)` (recent = 0 when obs is empty).

### 1.2 Model M1: damped trend, innovations form
`phiSum(j)`: `p = 1.0; s = 0.0; repeat j times { p = p*PHI; s = s + p }`; return s (0 for j = 0).
`fitState(series, alpha, beta)`, series = (day, x) pairs in day order, n >= 1:
- `burn = min(5, n)`; `level` = mean of the first burn x values; `trend = 0`; `sse = 0`; `seen = 0`.
- For each calendar day c from the first day to the last day of the series inclusive:
  `pred = level + PHI*trend`. If the series has a value v on day c: `e = v - pred`; `seen += 1`;
  if `seen > burn` then `sse += e*e`; `level = pred + alpha*e`; `trend = PHI*trend + beta*e`.
  Otherwise `level = pred`; `trend = PHI*trend`.
- Returns (level, trend, sse).
`forecast(level, trend, h) = level + phiSum(h)*trend` for h >= 1.
`fitM1(series)`: for alpha in [0.2, 0.35, 0.5, 0.7] (outer), beta in [0.0, 0.05, 0.1] (inner), in
that order; the first pair is the initial best; a later pair replaces the best only if its
`sse < bestSse - 1e-9`. Returns (alpha, beta, level, trend) of the best.

### 1.3 Model M0: recent average
`m0(series)` = mean of the x values whose day d satisfies `0 <= days(lastDay - d) <= 6`.

### 1.4 Backtest
Index W as `x[0..m-1]`, `d[0..m-1]`. A candidate target is any k >= 7 with
`gap = days(d[k] - d[k-1]) <= 3`. Keep the 30 candidates with the largest k, in ascending k.
For each: `prefix = W[0..k-1]`; `e1 = x[k] - clamp(forecast(fitM1(prefix), gap), 0, 100)`;
`e0 = x[k] - m0(prefix)`. `evaluated` = number kept.
- If `evaluated < 6`: model M0; `sigma = max(4, sd(x of B))`; no accuracy.
- Else `mae1 = mean(|e1|)`, `mae0 = mean(|e0|)`. Model M1 if `evaluated >= 12` and
  `mae1 < 0.90*mae0 - 1e-9`, else M0. With the chosen model's errors e:
  `sigma = max(4, sqrt(mean(e^2)))`; accuracy = (evaluated, typicalError = mean(|e|),
  within10 = count(|e| <= 10)/evaluated, baselineError = mae0).

### 1.5 Days
Fit the chosen model on all of W (M1: fitM1(W); M0: m0(W), and alpha = beta = 0).
`first = max(L + 1, today)`. The 7 targets are first .. first + 6; for each `h = days(target - L)`.
- `raw`: M1 `forecast(level, trend, h)`; M0 the recent average.
- `sigmaH`: M1 `sigma * sqrt(1 + sum_{j=1}^{h-1} (alpha + beta*phiSum(j))^2)` (sum in ascending j);
  M0 `sigma * sqrt(1 + (h - 1)*0.0625)`.
- `expected = clamp(raw, 0, 100)`, `low = clamp(raw - Z80*sigmaH, 0, 100)`, `high = clamp(raw + Z80*sigmaH, 0, 100)`.
- `pHeavier = 1 - Phi((T - raw) / sigma)` (one-step sigma, so distance in time alone never raises it).
- `tag`: `likelyHeavier` if pHeavier >= 0.6; `possiblyHeavier` if 0.4 <= pHeavier < 0.6; else none.
  (An ordinary day is about 0.25, so a tag means clearly above usual.)

### 1.6 Week
- `expectedHeavierDays = sum of pHeavier` over the 7 targets (in order).
- `usualHeavierDays = 7 * count(x of W >= T) / m`.
- `excess = expectedHeavierDays - usualHeavierDays`. `weekLevel`: `steady` if excess < 1.5,
  `building` if excess < 3.0, else `heavyStretch`. (Chosen by simulation: on trend-free histories
  3 to 4% of weeks are labelled other than steady; a fast decline is caught 93% of the time.)
- `recentAverage = m0(W)`; `change = expected(last target) - recentAverage`; `direction`: `rising` if
  change >= 5, `easing` if change <= -5, else `flat`.
- Output also: T, sigma, model, alpha, beta, accuracy, L.

## 2. What if

### 2.1 Baseline
`mu = mean(x of B)`; `s = max(6, sd(x of B))`; `heavierNow = 30 * count(x of B >= T) / nB`;
`H(y) = 1 - Phi((T - y) / s)`.
**Status order, every scenario:** (1) obs empty or `nB < 10`: `needMoreData(have: nB, need: 10)`;
(2) `days(today - L) > 3`: `stale(lastDay: L)`; (3) the scenario's own checks below, in the order
written; (4) `noClearPattern` when the central `shift <= 0`; (5) `ready`.

### 2.2 Habit scenarios: lunch break and breathing
Research inputs: `d > 0` (standardized effect, positive = helps), from the evidence file.
Studies measured short breaks or breathing practice against same-day fatigue or stress, not this
score, so the starting point assumes the effect here lies between none and the studied size,
most likely half of it:
`priorMean = 0.5*d*s`; `priorSd = priorMean / Z80` (its 80% range is 0 to d*s).
**Pairs.** Lunch: every check-in in W whose tookLunchBreak is known; outcome = its x; the habit was
done if true. Breathing: only if the log has a day on or before L; `first` = the earliest log day;
for every check-in X in W with `X.day - 1 >= first`: done if `X.day - 1` is in the log; outcome = x of X.
`g1` = outcomes after done days (n1), `g0` = after not-done days (n0).
**Combine.** If `n1 >= 5` and `n0 >= 5`: `observed = mean(g0) - mean(g1)`;
`se = max(1, sqrt(var(g1)/n1 + var(g0)/n0))`; `w0 = 1/priorSd^2`; `w1 = min(1/se^2, w0)`;
`shift = (w0*priorMean + w1*observed)/(w0 + w1)`; `shiftSd = sqrt(1/(w0 + w1))`; source `researchPlusYours`.
Else `shift = priorMean`, `shiftSd = priorSd`, source `research`.
`shiftLow = max(0, shift - Z80*shiftSd)`, `shiftHigh = shift + Z80*shiftSd`.
**Days per week.** Integers. Default `currentDays`: among pairs whose check-in X has
`0 <= days(L - X.day) <= 13`, n = count, k = done count; if n >= 7 then
`currentDays = floor((14*k + n) / (2*n))` (integer arithmetic), else 0 for breathing and 2 for lunch.
Default `targetDays = min(7, currentDays + 2)`. Scenario check (3): `currentDays == 7`:
`alreadyEveryDay`. Inputs with `targetDays < currentDays` are raised to currentDays.
**Projection** with `c = currentDays/7`, `g = targetDays/7`, for q in (shift, shiftLow, shiftHigh):
`averageAfter(q) = clamp(mu - q*(g - c), 0, 100)`.
For q = shift only: `muWithout = mu + c*q`, `muWith = muWithout - q`;
`before = c*H(muWith) + (1-c)*H(muWithout)`; `after = g*H(muWith) + (1-g)*H(muWithout)`;
`heavierAfter = heavierNow` if before == 0, else `clamp(heavierNow * after / before, 0, 30)`.
Outputs: averageNow = mu, averageAfter (central, low = averageAfter(shiftHigh), high = averageAfter(shiftLow)),
heavierNow, heavierAfter, source, n1, n0, currentDays, targetDays.

### 2.3 Downtime (from your own check-ins)
Check (3): `g1` = core of W check-ins with hadDowntime, `g0` = core of those without; if n1 < 5 or
n0 < 5: `needMoreOfEach(haveWith: n1, haveWithout: n0, need: 5)`.
`feel = mean(g0) - mean(g1)`; `se = max(1, sqrt(var(g1)/n1 + var(g0)/n0))`.
Per extra downtime day: `shift = 15 + feel`; `shiftLow = max(0, shift - Z80*se)`; `shiftHigh = shift + Z80*se`.
Default `currentDays` = the integer formula of 2.2 over hadDowntime of B check-ins with
`0 <= days(L - day) <= 13` (n >= 7, else 2); `alreadyEveryDay` as in 2.2; projection as in 2.2.
Extra output: `directShare = 15*(g - c)`.

### 2.4 Sleep (from your own check-ins)
Check (3): `m < 14`: `needMoreHistory(have: m, need: 14)`; then distinct sleep values in W < 3:
`needMoreVariety(have: distinct, need: 3)`; then `k = clamp(5 - mean(sleep of B), 0, 1)`;
if k == 0: `alreadyAtTop`.
Least squares of rest on sleep over W (ascending day order): `ms = mean(sleep)`, `mr = mean(rest)`,
`sxx = sum((sleep - ms)^2)`, `slope = sum((sleep - ms)*(rest - mr)) / sxx`, `intercept = mr - slope*ms`,
`rv = sum((rest - intercept - slope*sleep)^2) / (m - 2)`, `seSlope = max(0.25, sqrt(rv/sxx))`.
Per point of better sleep: `shift = 6.25 - slope`; `shiftLow = max(0, shift - Z80*seSlope)`;
`shiftHigh = shift + Z80*seSlope`.
For q in (shift, shiftLow, shiftHigh): `averageAfter(q) = clamp(mu - q*k, 0, 100)`.
`heavierAfter = heavierNow` if H(mu) == 0, else `clamp(heavierNow * H(mu - shift*k) / H(mu), 0, 30)`.
Extra outputs: `k`, `directShare = 6.25*k`.

## 3. Display
Whole numbers are `roundHalfAway`. A range shows low to high after rounding.
