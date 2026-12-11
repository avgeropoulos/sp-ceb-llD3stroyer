#!/usr/bin/env python3
"""Reference implementation of care points, streaks, shields and levels
(docs/NURSE-PROGRESS.md).

Swift and Kotlin must match the golden cases exactly:

    python3 tools/nurse_progress_engine.py --write-golden   # evidence/golden/nurse_progress_cases.json
"""
import datetime as dt
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GOLDEN = os.path.join(ROOT, "evidence", "golden", "nurse_progress_cases.json")

# kind: (points each, most counted per day)
POINTS = {
    "checkIn": (10, 1),
    "session": (10, 2),       # breathing, paced breathing, muscle relaxation, body scan
    "unwind": (5, 2),         # one of the three games, finished
    "goodThings": (10, 1),
    "sleepPlan": (5, 1),      # a planner save or a shift added to My shifts
    "hardShift": (10, 1),
    "mapResult": (20, 1),
    "ceLogged": (5, 1),
}
GOALS = [10, 20, 30, 50]
SHIELD_EVERY = 7
SHIELD_MAX = 2
LEVELS = [0, 50, 150, 300, 500, 800, 1200, 1700, 2300, 3000, 4000, 5000]
LEVEL_NAMES = ["Seed", "Sprout", "Seedling", "Leafy", "Budding", "Blooming", "Flourishing",
               "Thriving", "Rooted", "Evergreen", "Grove", "Forest"]


def day_points(events):
    """events: [{"date": ISO, "kind"}]. Returns {date: points} with the per-day caps applied."""
    counts, out = {}, {}
    for e in sorted(events, key=lambda e: (e["date"], e["kind"])):
        pts, cap = POINTS[e["kind"]]
        key = (e["date"], e["kind"])
        if counts.get(key, 0) >= cap:
            continue
        counts[key] = counts.get(key, 0) + 1
        out[e["date"]] = out.get(e["date"], 0) + pts
    return out


def level_for(total):
    """Returns (level number from 1, name, floor, next threshold)."""
    i = 0
    while i + 1 < len(LEVELS) and total >= LEVELS[i + 1]:
        i += 1
    if i == len(LEVELS) - 1:
        extra = (total - LEVELS[-1]) // 1000
        floor = LEVELS[-1] + extra * 1000
        name = LEVEL_NAMES[-1] if extra == 0 else "%s %d" % (LEVEL_NAMES[-1], extra + 1)
        return len(LEVELS) + extra, name, floor, floor + 1000
    return i + 1, LEVEL_NAMES[i], LEVELS[i], LEVELS[i + 1]


def on_time_off(day, time_off):
    """True when the date `day` falls inside one of the inclusive ISO ranges [{"start", "end"}]."""
    iso = day.isoformat()
    return any(r["start"] <= iso <= r["end"] for r in time_off)


def progress(events, today, goal, time_off=()):
    """The whole progress state on `today` (ISO), with the daily goal `goal`.

    Time off (docs/SHIFTBLOOM-TRUST.md, SB-10): `time_off` is a list of inclusive date ranges
    {"start", "end"} (ISO). A day inside one pauses the streak: when it earned points it still
    counts (the streak grows and can earn a shield), but when it earned none it is skipped, so it
    neither breaks the streak nor uses a shield. Points, the total and the level are unchanged.
    Today inside time off is never "atRisk".

    A day is active when it earned any points. The streak counts active days in a row;
    a missed day uses a shield if one is held (the streak carries on, the day itself adds
    nothing), otherwise the streak ends. A shield is earned each time the streak reaches a
    multiple of 7 active days (most 2 held). Today, until it is active, neither adds nor
    breaks the streak ("atRisk" is then true when the streak is above 0).
    """
    pts = day_points(events)
    t = dt.date.fromisoformat(today)
    total = sum(v for d, v in pts.items() if dt.date.fromisoformat(d) <= t)
    streak = best = shields = 0
    used = []
    if pts:
        d = min(dt.date.fromisoformat(k) for k in pts)
        while d <= t:
            iso = d.isoformat()
            if pts.get(iso, 0) > 0:
                streak += 1
                best = max(best, streak)
                if streak % SHIELD_EVERY == 0:
                    shields = min(SHIELD_MAX, shields + 1)
            elif d < t and on_time_off(d, time_off):
                pass                        # paused: no break, no shield used
            elif d < t:
                if streak > 0 and shields > 0:
                    shields -= 1
                    used.append(iso)
                else:
                    streak = 0
            d += dt.timedelta(days=1)
    today_pts = pts.get(today, 0)
    lv, name, floor, nxt = level_for(total)
    week_start = t - dt.timedelta(days=6)
    week = [pts.get((week_start + dt.timedelta(days=i)).isoformat(), 0) for i in range(7)]
    return {"total": total, "today": today_pts, "goal": goal, "goalMet": today_pts >= goal,
            "streak": streak, "bestStreak": best, "shields": shields, "shieldedDays": used,
            "atRisk": streak > 0 and today_pts == 0 and not on_time_off(t, time_off), "level": lv, "levelName": name,
            "levelFloor": floor, "nextLevelAt": nxt, "week": week}


def golden():
    E = lambda d, k: {"date": d, "kind": k}
    days = lambda start, n: [(dt.date.fromisoformat(start) + dt.timedelta(days=i)).isoformat() for i in range(n)]
    cases = [
        ("new", [], "2026-12-07", 20),
        ("first-check-in", [E("2026-12-07", "checkIn")], "2026-12-07", 20),
        ("caps", [E("2026-12-07", k) for k in ["checkIn", "checkIn", "session", "session", "session", "unwind",
                                                   "unwind", "unwind", "goodThings", "sleepPlan", "sleepPlan",
                                                   "hardShift", "mapResult", "ceLogged"]], "2026-12-07", 50),
        ("streak-at-risk-today", [E(d, "checkIn") for d in days("2026-12-01", 6)], "2026-12-07", 20),
        ("broken-without-shield", [E(d, "checkIn") for d in days("2026-12-01", 3)] +
         [E(d, "checkIn") for d in days("2026-12-06", 2)], "2026-12-07", 10),
        ("shield-saves-one-day", [E(d, "checkIn") for d in days("2026-11-20", 7)] +
         [E(d, "checkIn") for d in days("2026-11-28", 3)], "2026-11-30", 10),
        ("two-shields-two-gaps", [E(d, "session") for d in days("2026-10-01", 14)] +
         [E(d, "session") for d in days("2026-10-17", 5)], "2026-10-21", 20),
        ("three-day-gap-two-shields", [E(d, "checkIn") for d in days("2026-10-01", 14)] +
         [E(d, "checkIn") for d in days("2026-10-18", 2)], "2026-10-19", 20),
        ("shield-cap", [E(d, "checkIn") for d in days("2026-01-01", 30)], "2026-01-30", 20),
        ("future-events-ignored", [E("2026-12-07", "checkIn"), E("2026-12-09", "mapResult")], "2026-12-07", 10),
        ("level-boundaries", [E(d, "mapResult") for d in days("2026-01-01", 15)] +
         [E(d, "checkIn") for d in days("2026-01-01", 15)], "2026-01-15", 30),
        ("forest-beyond", [E(d, k) for d in days("2025-01-01", 120) for k in
                           ["checkIn", "session", "session", "goodThings", "mapResult"]], "2025-04-30", 50),
    ]
    level_cases = [{"total": n, "expected": list(level_for(n))}
                   for n in [0, 49, 50, 149, 150, 4999, 5000, 5999, 6000, 12345]]
    # Time off (docs/SHIFTBLOOM-TRUST.md, SB-10). A separate key, so older readers of "cases" are unaffected.
    R = lambda a, b: {"start": a, "end": b}
    time_off_cases = [
        ("time-off-gap-paused", [E(d, "checkIn") for d in days("2026-12-01", 5)] +
         [E(d, "checkIn") for d in days("2026-12-12", 2)], "2026-12-13", 20, [R("2026-12-06", "2026-12-11")]),
        ("time-off-active-days-count", [E(d, "checkIn") for d in days("2026-12-01", 10)], "2026-12-10", 10,
         [R("2026-12-04", "2026-12-08")]),
        ("time-off-today-not-at-risk", [E(d, "checkIn") for d in days("2026-12-14", 6)], "2026-12-20", 20,
         [R("2026-12-20", "2027-01-10")]),
        ("time-off-keeps-shields", [E(d, "checkIn") for d in days("2026-11-01", 7)] +
         [E(d, "checkIn") for d in days("2026-11-20", 2)], "2026-11-21", 10, [R("2026-11-08", "2026-11-19")]),
        ("time-off-gap-after-ends-breaks", [E(d, "checkIn") for d in days("2026-12-01", 3)] +
         [E("2026-12-08", "checkIn")], "2026-12-08", 10, [R("2026-12-04", "2026-12-05")]),
        ("time-off-shield-after", [E(d, "checkIn") for d in days("2026-10-01", 7)] +
         [E(d, "checkIn") for d in days("2026-10-12", 1)], "2026-10-12", 10, [R("2026-10-08", "2026-10-10")]),
        ("time-off-two-ranges", [E(d, "session") for d in days("2026-09-01", 2)] + [E("2026-09-05", "session")] +
         [E("2026-09-09", "session")], "2026-09-09", 10, [R("2026-09-03", "2026-09-04"), R("2026-09-06", "2026-09-08")]),
        ("time-off-empty-is-unchanged", [E(d, "checkIn") for d in days("2026-12-01", 3)] +
         [E(d, "checkIn") for d in days("2026-12-06", 2)], "2026-12-07", 10, []),
        ("time-off-future-range-ignored", [E(d, "checkIn") for d in days("2026-12-01", 3)] +
         [E(d, "checkIn") for d in days("2026-12-06", 2)], "2026-12-07", 10, [R("2026-12-20", "2027-01-10")]),
    ]
    return {"about": "Generated by tools/nurse_progress_engine.py --write-golden.",
            "points": {k: list(v) for k, v in POINTS.items()}, "levels": LEVELS, "levelNames": LEVEL_NAMES,
            "cases": [{"name": n, "events": e, "today": t, "goal": g, "expected": progress(e, t, g)}
                      for n, e, t, g in cases],
            "levelCases": level_cases,
            "timeOffCases": [{"name": n, "events": e, "today": t, "goal": g, "timeOff": r, "expected": progress(e, t, g, r)}
                             for n, e, t, g, r in time_off_cases]}


def main():
    g = golden()
    if "--write-golden" in sys.argv:
        open(GOLDEN, "w").write(json.dumps(g, indent=1) + "\n")
    for c in g["cases"]:
        e = c["expected"]
        print("%-26s total=%5d today=%3d goal=%s streak=%3d best=%3d shields=%d used=%s risk=%s L%d %s" % (
            c["name"], e["total"], e["today"], e["goalMet"], e["streak"], e["bestStreak"], e["shields"],
            e["shieldedDays"], e["atRisk"], e["level"], e["levelName"]))
    print([c["expected"] for c in g["levelCases"]])
    for c in g["timeOffCases"]:
        e = c["expected"]
        print("%-30s streak=%3d best=%3d shields=%d used=%s risk=%s" % (
            c["name"], e["streak"], e["bestStreak"], e["shields"], e["shieldedDays"], e["atRisk"]))


if __name__ == "__main__":
    main()
