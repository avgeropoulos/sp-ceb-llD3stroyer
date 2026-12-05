#!/usr/bin/env python3
"""Reference implementation of the shift sleep planner (docs/NURSE-HOOK.md, part 3).

Given one shift, it lays out the hours around it: when to stop caffeine, when to wind
down, when to sleep and wake, and the night-shift extras (a nap on a break, sunglasses
on the way home, a drowsy-driving check). All times are whole minutes counted from
midnight at the start of the day the shift starts, so they can be negative (the evening
before) or 1440 and over (the next day).

Swift and Kotlin must match the golden cases exactly (whole minutes, same order):

    python3 tools/shift_sleep_engine.py --write-golden   # evidence/golden/shift_sleep_cases.json
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GOLDEN = os.path.join(ROOT, "evidence", "golden", "shift_sleep_cases.json")

SLEEP_MINUTES = 7 * 60          # seven-hours-sleep (Watson 2015)
CAFFEINE_GAP = 6 * 60           # caffeine-six-hours (Drake 2013)
WIND_DOWN = 30                  # wind-down before sleep, and settling in after getting home
GET_READY = 60                  # from waking to leaving for a day shift
LONG_SHIFT = 12 * 60            # 12 hours or more counts as long (night-shift-driving, James 2023)
MIN_LENGTH, MAX_LENGTH = 4 * 60, 16 * 60
MAX_COMMUTE = 180

KINDS = ("day", "evening", "night")
# Ties on the same minute keep this order.
ORDER = ["shiftStart", "nap", "shiftEnd", "sunglasses", "driveCheck",
         "caffeineCutoff", "windDown", "sleep", "wake"]


def shift_length(start, end):
    """Minutes from start to end on a 24-hour clock; an end at or before the start is the next day."""
    length = (end - start) % 1440
    return length if length else 1440


def plan(kind, start, end, commute):
    """kind: day | evening | night; start, end: minute of the day 0..1439; commute: minutes.

    Returns {"length", "sleepStart", "sleepEnd", "items": [{"id", "minute"}]} or raises
    ValueError for a shift shorter than 4 or longer than 16 hours.
    """
    if kind not in KINDS:
        raise ValueError("kind")
    if not (0 <= start < 1440 and 0 <= end < 1440):
        raise ValueError("time")
    length = shift_length(start, end)
    if not (MIN_LENGTH <= length <= MAX_LENGTH):
        raise ValueError("length")
    commute = max(0, min(MAX_COMMUTE, commute))
    shift_start, shift_end = start, start + length

    if kind == "day":
        # Sleep the night before, waking in time to get ready and travel in.
        wake = shift_start - commute - GET_READY
        sleep = wake - SLEEP_MINUTES
    else:
        # Sleep after the shift, once home and settled.
        sleep = shift_end + commute + WIND_DOWN
        wake = sleep + SLEEP_MINUTES

    items = [
        ("caffeineCutoff", sleep - CAFFEINE_GAP),
        ("windDown", sleep - WIND_DOWN),
        ("sleep", sleep),
        ("wake", wake),
        ("shiftStart", shift_start),
        ("shiftEnd", shift_end),
    ]
    if kind == "night":
        items.append(("nap", shift_start + length // 2))     # night-shift-naps; shown as "on a break"
        items.append(("sunglasses", shift_end))               # morning-light-nurses
    if kind == "night" or length >= LONG_SHIFT:
        items.append(("driveCheck", shift_end))               # night-shift-driving
    rank = {k: i for i, k in enumerate(ORDER)}
    items.sort(key=lambda it: (it[1], rank[it[0]]))
    return {"length": length, "sleepStart": sleep, "sleepEnd": wake,
            "items": [{"id": i, "minute": m} for i, m in items]}


# ---------------------------------------------------------------------------------------------
# My shifts: a two-week schedule (docs/NURSE-SHIFTS.md)
# ---------------------------------------------------------------------------------------------

QUICK_RETURN = 11 * 60          # quick-returns: 11 hours or less between shifts
NIGHT_RUN_ALERT = 3             # night-run-fatigue, rest-after-nights
REST_AFTER_RUN = 55 * 60        # rest-after-nights: the longer break in the study


def schedule(shifts):
    """shifts: [{"day": int (0 = today), "kind", "start", "end"}], any order, at most one per day.

    Returns {"shifts": [... sorted by day, each with its "plan"], "nightRuns": [{"firstDay",
    "nights", "restMinutes" (or None if no later shift)}], "quickReturns": [{"fromDay",
    "toDay", "gapMinutes"}], "overlaps": [{"fromDay", "toDay"}]}. Minutes in "plan" are
    relative to each shift's own start day, as in plan().
    """
    out = []
    for sh in sorted(shifts, key=lambda x: x["day"]):
        p = plan(sh["kind"], sh["start"], sh["end"], sh.get("commute", 30))
        out.append(dict(sh, plan=p, absStart=sh["day"] * 1440 + sh["start"],
                        absEnd=sh["day"] * 1440 + sh["start"] + p["length"]))
    quick, overlaps = [], []
    for a, b in zip(out, out[1:]):
        gap = b["absStart"] - a["absEnd"]
        if gap < 0:
            overlaps.append({"fromDay": a["day"], "toDay": b["day"]})
        elif gap <= QUICK_RETURN:
            quick.append({"fromDay": a["day"], "toDay": b["day"], "gapMinutes": gap})
    runs, i = [], 0
    while i < len(out):
        if out[i]["kind"] != "night":
            i += 1
            continue
        j = i
        while j + 1 < len(out) and out[j + 1]["kind"] == "night" and out[j + 1]["day"] == out[j]["day"] + 1:
            j += 1
        n = j - i + 1
        if n >= NIGHT_RUN_ALERT:
            rest = out[j + 1]["absStart"] - out[j]["absEnd"] if j + 1 < len(out) else None
            runs.append({"firstDay": out[i]["day"], "nights": n, "restMinutes": rest})
        i = j + 1
    clean = [{k: v for k, v in sh.items() if k not in ("absStart", "absEnd")} for sh in out]
    return {"shifts": clean, "nightRuns": runs, "quickReturns": quick, "overlaps": overlaps}


def golden():
    H = lambda h, m=0: h * 60 + m
    cases = [
        ("night-7p-730a", "night", H(19), H(7, 30), 30),
        ("night-11p-7a-long-drive", "night", H(23), H(7), 60),
        ("night-no-commute", "night", H(19), H(7), 0),
        ("day-7a-730p", "day", H(7), H(19, 30), 30),
        ("day-8h-short-commute", "day", H(7), H(15), 15),
        ("day-early-6a", "day", H(6), H(14, 30), 45),
        ("evening-3p-1130p", "evening", H(15), H(23, 30), 30),
        ("evening-12h-ends-after-midnight", "evening", H(14), H(2, 30), 20),
        ("evening-starts-at-midnight-edge", "evening", H(16), H(0), 10),
        ("commute-clamped", "night", H(18, 45), H(7, 15), 500),
        ("negative-commute-clamped", "day", H(9), H(17), -20),
        ("tie-order", "night", H(20), H(8), 0),
        ("sixteen-hours", "night", H(15), H(7), 30),
        ("four-hours", "evening", H(18), H(22), 25),
    ]
    out = [{"name": n, "kind": k, "start": s, "end": e, "commute": c, "expected": plan(k, s, e, c)}
           for n, k, s, e, c in cases]
    invalid = [{"name": n, "kind": k, "start": s, "end": e, "commute": c}
               for n, k, s, e, c in [("too-short", "day", H(9), H(12), 30),
                                     ("too-long", "night", H(18), H(10, 30), 30),
                                     ("same-start-end", "night", H(19), H(19), 30)]]
    S = lambda day, kind, s0, e0, c=30: {"day": day, "kind": kind, "start": s0, "end": e0, "commute": c}
    D, E, N = (lambda d: S(d, "day", H(7), H(19))), (lambda d: S(d, "evening", H(15), H(23, 30))), \
        (lambda d: S(d, "night", H(19), H(7)))
    sched = [
        ("empty", []),
        ("three-nights-then-days-off", [N(1), N(2), N(3), D(7)]),
        ("four-nights-no-later-shift", [N(0), N(1), N(2), N(3)]),
        ("two-nights-no-alert", [N(2), N(3), D(6)]),
        ("broken-run", [N(0), N(1), D(3), N(4), N(5), N(6)]),
        ("evening-then-early-day-quick-return", [E(0), S(1, "day", H(7), H(15))]),
        ("night-then-day-same-day-overlap", [N(0), S(1, "day", H(6), H(14))]),
        ("exactly-eleven-hours", [S(0, "day", H(7), H(19, 0)), S(1, "day", H(6), H(14))]),
        ("unsorted-input", [D(5), N(2), N(1), N(3)]),
        ("mixed-fortnight", [D(0), D(1), N(4), N(5), N(6), E(9), D(10), N(12), N(13)]),
    ]
    sched_cases = [{"name": n, "shifts": sh, "expected": schedule(sh)} for n, sh in sched]
    return {"about": "Generated by tools/shift_sleep_engine.py --write-golden. Minutes from midnight "
                     "on the day the shift starts. Invalid cases must be rejected.",
            "cases": out, "invalidCases": invalid, "scheduleCases": sched_cases}


def main():
    g = golden()
    for c in g["invalidCases"]:
        try:
            plan(c["kind"], c["start"], c["end"], c["commute"])
            raise SystemExit("invalid case accepted: " + c["name"])
        except ValueError:
            pass
    if "--write-golden" in sys.argv:
        open(GOLDEN, "w").write(json.dumps(g, indent=1) + "\n")
    fmt = lambda m: "%s%02d:%02d" % ({-1: "-", 0: " ", 1: "+"}[m // 1440 if m // 1440 in (-1, 0, 1) else 1],
                                    (m % 1440) // 60, m % 60)
    for c in g["scheduleCases"]:
        e = c["expected"]
        print("schedule %-36s runs=%s quick=%s overlaps=%s" % (c["name"], e["nightRuns"], e["quickReturns"], e["overlaps"]))
    for c in g["cases"]:
        print("%-34s %s" % (c["name"], "  ".join("%s %s" % (i["id"], fmt(i["minute"])) for i in c["expected"]["items"])))


if __name__ == "__main__":
    main()
