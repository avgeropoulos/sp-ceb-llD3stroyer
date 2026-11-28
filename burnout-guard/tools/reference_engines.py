#!/usr/bin/env python3
"""Reference implementation of docs/ENGINES.md (Outlook and What-if).

This file is the arbiter: the Swift and Kotlin engines must reproduce what it
computes. Run it to regenerate evidence/golden/engine_cases.json:

    python3 tools/reference_engines.py --write-golden

It needs only the Python standard library.
"""
import datetime as _dt
import json
import math
import os
import sys

PHI = 0.9
Z80 = 1.2815515655446004
TOL = 1e-9

# Research inputs for the habit scenarios. Must match evidence/evidence.json
# (the ids are checked by tools/generate_evidence.py).
LUNCH_D = 0.35      # micro-breaks and fatigue, Albulescu et al. 2022 (evidence id microbreaks-fatigue)
BREATHING_D = 0.35  # breathwork and stress, Fincham et al. 2023 (evidence id breathwork-stress)


# ---------------------------------------------------------------- basics

def round_half_away(x):
    w = math.floor(abs(x))
    r = w + 1 if abs(x) - w >= 0.5 else w
    return float(r if x >= 0 else -r)


def clamp(x, lo, hi):
    return min(max(x, lo), hi)


def lsum(xs):
    s = 0.0
    for x in xs:
        s = s + x
    return s


def mean(xs):
    return lsum(xs) / len(xs)


def var(xs):
    n = len(xs)
    if n < 2:
        return 0.0
    m = mean(xs)
    return lsum([(x - m) * (x - m) for x in xs]) / (n - 1)


def sd(xs):
    return math.sqrt(var(xs))


def erf(x):
    t = 1.0 / (1.0 + 0.3275911 * abs(x))
    y = 1.0 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * math.exp(-x * x)
    return y if x >= 0 else -y


def Phi(x):
    return 0.5 * (1.0 + erf(x / math.sqrt(2.0)))


def day(s):
    return _dt.date.fromisoformat(s)


def days_between(a, b):
    """days(a - b)"""
    return (a - b).days


# ---------------------------------------------------------------- scores

def strain(c):
    sleep_part = (5 - c['sleep']) / 4.0
    energy_part = (5 - c['energy']) / 4.0
    mood_part = (5 - c['mood']) / 4.0
    body_part = min(c['signals'], 3) / 3.0
    downtime_part = 0.0 if c['downtime'] else 1.0
    total = 0.25 * sleep_part
    total = total + 0.20 * energy_part
    total = total + 0.25 * mood_part
    total = total + 0.15 * body_part
    total = total + 0.15 * downtime_part
    return round_half_away(total * 100)


def core_score(c):
    return (625 * (5 - c['sleep']) + 500 * (5 - c['energy']) + 625 * (5 - c['mood']) + 500 * min(c['signals'], 3)) / 100.0


def rest_score(c):
    return (500 * (5 - c['energy']) + 625 * (5 - c['mood']) + 500 * min(c['signals'], 3)) / 100.0


# ---------------------------------------------------------------- shared prep

def prepare(checkins, today):
    """Dedupe, drop future days, sort. Each check-in: dict with day (date), sleep, energy,
    mood, signals, downtime, lunch (True/False/None), recordedAt (sortable), order."""
    best = {}
    for i, c in enumerate(checkins):
        if c['day'] > today:
            continue
        key = c['day']
        cand = dict(c, _order=i)
        if key not in best:
            best[key] = cand
        else:
            cur = best[key]
            if (cand['recordedAt'], cand['_order']) >= (cur['recordedAt'], cur['_order']):
                best[key] = cand
    obs = sorted(best.values(), key=lambda c: c['day'])
    for c in obs:
        c['x'] = strain(c)
    return obs


def anchors(obs):
    L = obs[-1]['day']
    W = [c for c in obs if 0 <= days_between(L, c['day']) <= 89]
    B = [c for c in obs if 0 <= days_between(L, c['day']) <= 29]
    return L, W, B


def threshold(W):
    v = sorted(c['x'] for c in W)
    m = len(v)
    if m < 2:
        return 40.0
    r = 0.75 * (m - 1)
    f = math.floor(r)
    c = min(f + 1, m - 1)
    p75 = v[f] + (r - f) * (v[c] - v[f])
    return max(p75, 40.0)


# ---------------------------------------------------------------- outlook

def phi_sum(j):
    p = 1.0
    s = 0.0
    for _ in range(j):
        p = p * PHI
        s = s + p
    return s


def fit_state(series, alpha, beta):
    n = len(series)
    burn = min(5, n)
    level = mean([x for _, x in series[:burn]])
    trend = 0.0
    sse = 0.0
    seen = 0
    values = {d: x for d, x in series}
    c = series[0][0]
    last = series[-1][0]
    while c <= last:
        pred = level + PHI * trend
        if c in values:
            e = values[c] - pred
            seen += 1
            if seen > burn:
                sse = sse + e * e
            level = pred + alpha * e
            trend = PHI * trend + beta * e
        else:
            level = pred
            trend = PHI * trend
        c = c + _dt.timedelta(days=1)
    return level, trend, sse


def fit_m1(series):
    best = None
    for alpha in (0.2, 0.35, 0.5, 0.7):
        for beta in (0.0, 0.05, 0.1):
            level, trend, sse = fit_state(series, alpha, beta)
            if best is None or sse < best[4] - TOL:
                best = (alpha, beta, level, trend, sse)
    return best[0], best[1], best[2], best[3]


def forecast(level, trend, h):
    return level + phi_sum(h) * trend


def m0(series):
    last = series[-1][0]
    return mean([x for d, x in series if 0 <= days_between(last, d) <= 6])


def outlook(checkins, today):
    obs = prepare(checkins, today)
    if not obs:
        return {'status': 'needMoreData', 'have': 0, 'need': 14, 'remaining': 14}
    L, W, B = anchors(obs)
    m = len(W)
    recent = len([c for c in obs if 0 <= days_between(L, c['day']) <= 13])
    remaining = max(14 - m, 7 - recent, 0)
    if m < 14:
        return {'status': 'needMoreData', 'have': m, 'need': 14, 'remaining': remaining}
    if days_between(today, L) > 3:
        return {'status': 'stale', 'lastDay': L.isoformat(), 'remaining': remaining}
    if recent < 7:
        return {'status': 'needRecentData', 'have': recent, 'need': 7, 'remaining': remaining}

    series = [(c['day'], c['x']) for c in W]
    cands = []
    for k in range(7, m):
        gap = days_between(series[k][0], series[k - 1][0])
        if gap <= 3:
            cands.append((k, gap))
    cands = cands[-30:]
    e1s, e0s = [], []
    for k, gap in cands:
        prefix = series[:k]
        a, b, lv, tr = fit_m1(prefix)
        e1s.append(series[k][1] - clamp(forecast(lv, tr, gap), 0.0, 100.0))
        e0s.append(series[k][1] - m0(prefix))
    evaluated = len(cands)
    accuracy = None
    if evaluated < 6:
        model = 'M0'
        sigma = max(4.0, sd([c['x'] for c in B]))
    else:
        mae1 = mean([abs(e) for e in e1s])
        mae0 = mean([abs(e) for e in e0s])
        model = 'M1' if (evaluated >= 12 and mae1 < 0.90 * mae0 - TOL) else 'M0'
        es = e1s if model == 'M1' else e0s
        sigma = max(4.0, math.sqrt(mean([e * e for e in es])))
        accuracy = {
            'evaluated': evaluated,
            'typicalError': mean([abs(e) for e in es]),
            'within10': len([e for e in es if abs(e) <= 10]) / evaluated,
            'baselineError': mae0,
        }

    T = threshold(W)
    if model == 'M1':
        alpha, beta, level, trend = fit_m1(series)
    else:
        alpha, beta, level, trend = 0.0, 0.0, None, None
        avg = m0(series)
    first = max(L + _dt.timedelta(days=1), today)
    days_out = []
    for i in range(7):
        target = first + _dt.timedelta(days=i)
        h = days_between(target, L)
        if model == 'M1':
            raw = forecast(level, trend, h)
            acc = 1.0
            for j in range(1, h):
                g = alpha + beta * phi_sum(j)
                acc = acc + g * g
            sigma_h = sigma * math.sqrt(acc)
        else:
            raw = avg
            sigma_h = sigma * math.sqrt(1.0 + (h - 1) * 0.0625)
        p = 1.0 - Phi((T - raw) / sigma)
        tag = 'likelyHeavier' if p >= 0.6 else ('possiblyHeavier' if p >= 0.4 else 'none')
        days_out.append({
            'day': target.isoformat(), 'h': h,
            'expected': clamp(raw, 0.0, 100.0),
            'low': clamp(raw - Z80 * sigma_h, 0.0, 100.0),
            'high': clamp(raw + Z80 * sigma_h, 0.0, 100.0),
            'pHeavier': p, 'tag': tag,
        })
    expected_heavier = lsum([d['pHeavier'] for d in days_out])
    usual = 7.0 * len([c for c in W if c['x'] >= T]) / m
    excess = expected_heavier - usual
    week_level = 'steady' if excess < 1.5 else ('building' if excess < 3.0 else 'heavyStretch')
    recent_avg = m0(series)
    change = days_out[-1]['expected'] - recent_avg
    direction = 'rising' if change >= 5 else ('easing' if change <= -5 else 'flat')
    return {
        'status': 'ready', 'remaining': remaining,
        'model': model, 'alpha': alpha, 'beta': beta, 'sigma': sigma, 'threshold': T,
        'origin': L.isoformat(), 'days': days_out,
        'expectedHeavierDays': expected_heavier, 'usualHeavierDays': usual,
        'weekLevel': week_level, 'recentAverage': recent_avg, 'direction': direction,
        'accuracy': accuracy,
    }


# ---------------------------------------------------------------- what if

def _baseline(obs, today):
    if not obs:
        return None, {'status': 'needMoreData', 'have': 0, 'need': 10}
    L, W, B = anchors(obs)
    nB = len(B)
    if nB < 10:
        return None, {'status': 'needMoreData', 'have': nB, 'need': 10}
    if days_between(today, L) > 3:
        return None, {'status': 'stale', 'lastDay': L.isoformat()}
    T = threshold(W)
    xs = [c['x'] for c in B]
    base = {
        'L': L, 'W': W, 'B': B, 'T': T,
        'mu': mean(xs), 's': max(6.0, sd(xs)),
        'heavierNow': 30.0 * len([x for x in xs if x >= T]) / nB,
    }
    return base, None


def _H(base, y):
    return 1.0 - Phi((base['T'] - y) / base['s'])


def _default_days(flags, fallback):
    n = len(flags)
    k = len([f for f in flags if f])
    if n >= 7:
        return (14 * k + n) // (2 * n)
    return fallback


def _project(base, shift, low, high, current, target):
    target = max(target, current)
    c = current / 7.0
    g = target / 7.0
    mu = base['mu']

    def avg_after(q):
        return clamp(mu - q * (g - c), 0.0, 100.0)

    mu_without = mu + c * shift
    mu_with = mu_without - shift
    before = c * _H(base, mu_with) + (1.0 - c) * _H(base, mu_without)
    after = g * _H(base, mu_with) + (1.0 - g) * _H(base, mu_without)
    hn = base['heavierNow']
    heavier_after = hn if before == 0 else clamp(hn * after / before, 0.0, 30.0)
    return {
        'averageNow': mu, 'averageAfter': avg_after(shift),
        'averageAfterLow': avg_after(high), 'averageAfterHigh': avg_after(low),
        'heavierNow': hn, 'heavierAfter': heavier_after,
        'currentDays': current, 'targetDays': target,
    }


def whatif_habit(kind, checkins, today, breathing_days=(), current=None, target=None):
    obs = prepare(checkins, today)
    base, status = _baseline(obs, today)
    if status:
        return status
    L, W = base['L'], base['W']
    d = LUNCH_D if kind == 'lunch' else BREATHING_D
    prior_mean = 0.5 * d * base['s']
    prior_sd = prior_mean / Z80

    pairs = []  # (checkin, done)
    if kind == 'lunch':
        for c in W:
            if c.get('lunch') is not None:
                pairs.append((c, bool(c['lunch'])))
        fallback = 2
    else:
        log = sorted(x for x in set(breathing_days) if x <= today)
        if log and log[0] <= L:
            first = log[0]
            logset = set(log)
            for c in W:
                prev = c['day'] - _dt.timedelta(days=1)
                if prev >= first:
                    pairs.append((c, prev in logset))
        fallback = 0

    recent_flags = [done for c, done in pairs if 0 <= days_between(L, c['day']) <= 13]
    default_current = _default_days(recent_flags, fallback)
    cur = default_current if current is None else current
    if cur == 7:
        return {'status': 'alreadyEveryDay'}
    tgt = min(7, cur + 2) if target is None else target

    g1 = [c['x'] for c, done in pairs if done]
    g0 = [c['x'] for c, done in pairs if not done]
    n1, n0 = len(g1), len(g0)
    if n1 >= 5 and n0 >= 5:
        observed = mean(g0) - mean(g1)
        se = max(1.0, math.sqrt(var(g1) / n1 + var(g0) / n0))
        w0 = 1.0 / (prior_sd * prior_sd)
        w1 = min(1.0 / (se * se), w0)
        shift = (w0 * prior_mean + w1 * observed) / (w0 + w1)
        shift_sd = math.sqrt(1.0 / (w0 + w1))
        source = 'researchPlusYours'
    else:
        shift, shift_sd, source = prior_mean, prior_sd, 'research'
    if shift <= 0:
        return {'status': 'noClearPattern', 'source': source, 'n1': n1, 'n0': n0}
    low = max(0.0, shift - Z80 * shift_sd)
    high = shift + Z80 * shift_sd
    out = _project(base, shift, low, high, cur, tgt)
    out.update({'status': 'ready', 'source': source, 'n1': n1, 'n0': n0,
                'shift': shift, 'shiftLow': low, 'shiftHigh': high,
                'defaultCurrentDays': default_current})
    return out


def whatif_downtime(checkins, today, current=None, target=None):
    obs = prepare(checkins, today)
    base, status = _baseline(obs, today)
    if status:
        return status
    L, W, B = base['L'], base['W'], base['B']
    g1 = [core_score(c) for c in W if c['downtime']]
    g0 = [core_score(c) for c in W if not c['downtime']]
    n1, n0 = len(g1), len(g0)
    if n1 < 5 or n0 < 5:
        return {'status': 'needMoreOfEach', 'haveWith': n1, 'haveWithout': n0, 'need': 5}
    flags = [c['downtime'] for c in B if 0 <= days_between(L, c['day']) <= 13]
    default_current = _default_days(flags, 2)
    cur = default_current if current is None else current
    if cur == 7:
        return {'status': 'alreadyEveryDay'}
    tgt = min(7, cur + 2) if target is None else target
    feel = mean(g0) - mean(g1)
    se = max(1.0, math.sqrt(var(g1) / n1 + var(g0) / n0))
    shift = 15.0 + feel
    if shift <= 0:
        return {'status': 'noClearPattern', 'source': 'yours', 'n1': n1, 'n0': n0}
    low = max(0.0, shift - Z80 * se)
    high = shift + Z80 * se
    out = _project(base, shift, low, high, cur, tgt)
    out.update({'status': 'ready', 'source': 'yours', 'n1': n1, 'n0': n0,
                'shift': shift, 'shiftLow': low, 'shiftHigh': high,
                'defaultCurrentDays': default_current,
                'directShare': 15.0 * (out['targetDays'] / 7.0 - cur / 7.0)})
    return out


def whatif_sleep(checkins, today):
    obs = prepare(checkins, today)
    base, status = _baseline(obs, today)
    if status:
        return status
    W, B = base['W'], base['B']
    m = len(W)
    if m < 14:
        return {'status': 'needMoreHistory', 'have': m, 'need': 14}
    distinct = len(set(c['sleep'] for c in W))
    if distinct < 3:
        return {'status': 'needMoreVariety', 'have': distinct, 'need': 3}
    k = clamp(5.0 - mean([float(c['sleep']) for c in B]), 0.0, 1.0)
    if k == 0:
        return {'status': 'alreadyAtTop'}
    xs = [float(c['sleep']) for c in W]
    ys = [rest_score(c) for c in W]
    ms, mr = mean(xs), mean(ys)
    sxx = lsum([(x - ms) * (x - ms) for x in xs])
    slope = lsum([(x - ms) * (y - mr) for x, y in zip(xs, ys)]) / sxx
    intercept = mr - slope * ms
    rv = lsum([(y - intercept - slope * x) * (y - intercept - slope * x) for x, y in zip(xs, ys)]) / (m - 2)
    se = max(0.25, math.sqrt(rv / sxx))
    shift = 6.25 - slope
    if shift <= 0:
        return {'status': 'noClearPattern', 'source': 'yours', 'n1': m, 'n0': 0}
    low = max(0.0, shift - Z80 * se)
    high = shift + Z80 * se
    mu = base['mu']
    hn = base['heavierNow']
    h_now = _H(base, mu)
    heavier_after = hn if h_now == 0 else clamp(hn * _H(base, mu - shift * k) / h_now, 0.0, 30.0)
    return {
        'status': 'ready', 'source': 'yours', 'n1': m, 'n0': 0,
        'shift': shift, 'shiftLow': low, 'shiftHigh': high, 'k': k, 'directShare': 6.25 * k,
        'averageNow': mu, 'averageAfter': clamp(mu - shift * k, 0.0, 100.0),
        'averageAfterLow': clamp(mu - high * k, 0.0, 100.0),
        'averageAfterHigh': clamp(mu - low * k, 0.0, 100.0),
        'heavierNow': hn, 'heavierAfter': heavier_after,
    }


# ---------------------------------------------------------------- golden cases

class Lcg:
    """Deterministic generator so the golden file is stable (no library RNG)."""

    def __init__(self, seed):
        self.state = seed & 0xFFFFFFFF

    def next(self):
        self.state = (1664525 * self.state + 1013904223) & 0xFFFFFFFF
        return self.state / 4294967296.0

    def gauss(self):
        u1 = max(self.next(), 1e-12)
        u2 = self.next()
        return math.sqrt(-2.0 * math.log(u1)) * math.cos(2 * math.pi * u2)


def synth(seed, n_days, end, level=3.3, trend=0.0, noise=0.8, skip=0.15, lunch_rate=0.5,
          lunch_effect=0.0, downtime_rate=0.6, weekly=0.0):
    """Synthetic check-in history ending on `end` (a date)."""
    r = Lcg(seed)
    out = []
    start = end - _dt.timedelta(days=n_days - 1)
    for i in range(n_days):
        d = start + _dt.timedelta(days=i)
        if i != n_days - 1 and r.next() < skip:
            continue
        lunch = r.next() < lunch_rate
        down = r.next() < downtime_rate
        wk = weekly * math.sin(2 * math.pi * (d.toordinal() % 7) / 7)
        base = level + trend * i + wk + (lunch_effect if lunch else 0.0) + (0.4 if down else 0.0)

        def ans():
            return int(clamp(round_half_away(base + noise * r.gauss()), 1, 5))
        lunch_answer = None if r.next() < 0.2 else lunch
        out.append({'day': d, 'sleep': ans(), 'energy': ans(), 'mood': ans(),
                    'signals': int(clamp(round_half_away(1.2 - 0.3 * (base - 3) + noise * r.gauss()), 0, 6)),
                    'downtime': down, 'lunch': lunch_answer, 'recordedAt': i, 'order': i})
    return out


def _jsonable(c):
    return {'day': c['day'].isoformat(), 'sleep': c['sleep'], 'energy': c['energy'], 'mood': c['mood'],
            'signals': c['signals'], 'downtime': c['downtime'], 'lunch': c['lunch'], 'recordedAt': c['recordedAt']}


def golden_cases():
    end = _dt.date(2026, 11, 28)
    specs = [
        ('empty', [], end, {}),
        ('few', synth(1, 10, end), end, {}),
        ('steady-60', synth(2, 60, end), end, {}),
        ('rising-45', synth(3, 45, end, level=4.2, trend=-0.05), end, {}),
        ('easing-45', synth(4, 45, end, level=2.0, trend=0.05), end, {}),
        ('weekly-90', synth(5, 120, end, weekly=0.7), end, {}),
        ('noisy-sparse-80', synth(6, 80, end, noise=1.4, skip=0.45), end, {}),
        ('stale', synth(7, 60, end - _dt.timedelta(days=5)), end, {}),
        ('one-day-gap-today', synth(8, 50, end - _dt.timedelta(days=2)), end, {}),
        ('lunch-helps', synth(9, 70, end, lunch_effect=0.6, lunch_rate=0.4), end, {}),
        ('lunch-custom-days', synth(10, 70, end, lunch_rate=0.3), end, {'current': 1, 'target': 5}),
        ('flat-answers', [{'day': end - _dt.timedelta(days=i), 'sleep': 4, 'energy': 4, 'mood': 4, 'signals': 0,
                           'downtime': True, 'lunch': True, 'recordedAt': i, 'order': i} for i in range(30)], end, {}),
        ('all-downtime', synth(11, 40, end, downtime_rate=1.0), end, {}),
        ('top-sleep', [{'day': end - _dt.timedelta(days=i), 'sleep': 5, 'energy': 3 + i % 3, 'mood': 3 + (i // 2) % 3,
                        'signals': i % 2, 'downtime': i % 3 != 0, 'lunch': None, 'recordedAt': i, 'order': i}
                       for i in range(30)], end, {}),
    ]
    # Duplicate-day and future-day handling.
    dup = synth(12, 30, end)
    dup.append(dict(dup[-3], sleep=1, energy=1, mood=1, recordedAt=999, order=999))
    dup.append(dict(dup[-1], day=end + _dt.timedelta(days=2), recordedAt=1000, order=1000))
    specs.append(('duplicates-and-future', dup, end, {}))
    breathing = {
        'lunch-helps': [end - _dt.timedelta(days=i) for i in range(1, 60, 2)],
        'weekly-90': [end - _dt.timedelta(days=i) for i in range(1, 40, 3)],
    }
    cases = []
    for name, cis, today, opts in specs:
        bd = breathing.get(name, [])
        cases.append({
            'name': name,
            'today': today.isoformat(),
            'checkIns': [_jsonable(c) for c in cis],
            'breathingDays': [d.isoformat() for d in bd],
            'options': opts,
            'outlook': outlook(cis, today),
            'lunch': whatif_habit('lunch', cis, today, current=opts.get('current'), target=opts.get('target')),
            'breathing': whatif_habit('breathing', cis, today, breathing_days=bd),
            'downtime': whatif_downtime(cis, today),
            'sleep': whatif_sleep(cis, today),
        })
    return cases


def strain_table():
    rows = []
    for s in range(1, 6):
        for e in range(1, 6):
            for mo in range(1, 6):
                for sig in range(0, 4):
                    for dt in (True, False):
                        c = {'sleep': s, 'energy': e, 'mood': mo, 'signals': sig, 'downtime': dt}
                        rows.append([s, e, mo, sig, dt, strain(c), core_score(c), rest_score(c)])
    return rows


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    if '--write-golden' in sys.argv:
        out = {
            'about': 'Generated by tools/reference_engines.py from docs/ENGINES.md. Do not edit.',
            'constants': {'lunchD': LUNCH_D, 'breathingD': BREATHING_D},
            'strainTable': strain_table(),
            'cases': golden_cases(),
        }
        path = os.path.join(root, 'evidence', 'golden', 'engine_cases.json')
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w') as f:
            json.dump(out, f, indent=1, sort_keys=True)
            f.write('\n')
        print('wrote', path, len(out['cases']), 'cases')
    else:
        for case in golden_cases():
            o = case['outlook']
            print(case['name'], o['status'], o.get('weekLevel'), o.get('model'),
                  '| lunch', case['lunch']['status'], '| breathe', case['breathing']['status'],
                  '| down', case['downtime']['status'], '| sleep', case['sleep']['status'])


if __name__ == '__main__':
    main()
