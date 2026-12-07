#!/usr/bin/env python3
"""Reference implementation of calendar import and milestones (docs/NURSE-CALENDAR.md).

Swift and Kotlin must match the golden cases exactly:

    python3 tools/nurse_calendar_engine.py --write-golden   # evidence/golden/nurse_calendar_cases.json
"""
import datetime as dt
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GOLDEN = os.path.join(ROOT, "evidence", "golden", "nurse_calendar_cases.json")

MIN_MINUTES, MAX_MINUTES = 4 * 60, 16 * 60


# ---------------------------------------------------------------------------------------------
# Calendar import
# ---------------------------------------------------------------------------------------------

def kind_for_start(minute):
    """Day if it starts 04:00 to 10:59, evening 11:00 to 17:59, otherwise night."""
    if 4 * 60 <= minute < 11 * 60:
        return "day"
    if 11 * 60 <= minute < 18 * 60:
        return "evening"
    return "night"


def import_events(events, existing_dates, today, days=14):
    """events: [{"title", "start": "YYYY-MM-DDTHH:MM", "end": same, "allDay": bool}] in local time.
    existing_dates: ISO dates that already have a shift in My shifts.

    Returns {"shifts": [{"date", "kind", "start", "end"}], "skipped": [{"title", "reason"}]}
    for events starting today .. today + days - 1. Reasons: "allDay", "tooShort",
    "tooLong", "outsideRange", "sameDay" (a second event on a date already taken in
    this import), "alreadyScheduled" (the date has a shift in My shifts). Events are
    taken in start order; the first one on a date wins.
    """
    t0 = dt.date.fromisoformat(today)
    last = t0 + dt.timedelta(days=days - 1)
    shifts, skipped, taken = [], [], set()
    for e in sorted(events, key=lambda e: (e["start"], e["end"], e["title"])):
        if e.get("allDay"):
            skipped.append({"title": e["title"], "reason": "allDay"})
            continue
        s = dt.datetime.fromisoformat(e["start"])
        f = dt.datetime.fromisoformat(e["end"])
        mins = int((f - s).total_seconds() // 60)
        d = s.date()
        if not (t0 <= d <= last):
            skipped.append({"title": e["title"], "reason": "outsideRange"})
            continue
        if mins < MIN_MINUTES:
            skipped.append({"title": e["title"], "reason": "tooShort"})
            continue
        if mins > MAX_MINUTES:
            skipped.append({"title": e["title"], "reason": "tooLong"})
            continue
        iso = d.isoformat()
        if iso in existing_dates:
            skipped.append({"title": e["title"], "reason": "alreadyScheduled"})
            continue
        if iso in taken:
            skipped.append({"title": e["title"], "reason": "sameDay"})
            continue
        taken.add(iso)
        sm = s.hour * 60 + s.minute
        shifts.append({"date": iso, "kind": kind_for_start(sm), "start": sm,
                       "end": (sm + mins) % 1440})
    return {"shifts": shifts, "skipped": skipped}


# ---------------------------------------------------------------------------------------------
# Milestones
# ---------------------------------------------------------------------------------------------

MILESTONES = [
    # id, threshold rule
    ("firstCheckIn", "checkIns >= 1"),
    ("checkIns7", "checkIns >= 7"),
    ("checkIns30", "checkIns >= 30"),
    ("checkIns100", "checkIns >= 100"),
    ("streak7", "bestStreak >= 7"),
    ("streak30", "bestStreak >= 30"),
    ("firstMap", "mapResults >= 1"),
    ("mapDown5", "mapDrop >= 5"),
    ("mapDown10", "mapDrop >= 10"),
    ("goodThings10", "goodThings >= 10"),
    ("goodThings50", "goodThings >= 50"),
    ("sessions10", "sessionDays >= 10"),
    ("shiftsPlanned10", "plannedShifts >= 10"),
    ("hardShiftCare", "hardShifts >= 1"),
]


def best_streak(dates):
    """Longest run of consecutive calendar days in a list of ISO dates (duplicates ignored)."""
    days = sorted({dt.date.fromisoformat(d) for d in dates})
    best = run = 0
    prev = None
    for d in days:
        run = run + 1 if prev is not None and (d - prev).days == 1 else 1
        best = max(best, run)
        prev = d
    return best


def milestones(stats):
    """stats: {"checkInDates": [ISO], "mapScores": [numbers, oldest first], "goodThings": int,
    "sessionDays": int, "plannedShifts": int, "hardShifts": int}.

    Returns {"reached": [ids in table order], "next": id or None (the first not reached in
    table order, skipping hardShiftCare, which is never shown as a goal), "values": {...}}.
    mapDrop = round(first score) - round(lowest later score), 0 with fewer than 2 results;
    rounding is half away from zero.
    """
    def whole(x):
        return int(x + 0.5) if x >= 0 else -int(-x + 0.5)
    scores = stats["mapScores"]
    drop = 0
    if len(scores) >= 2:
        drop = max(0, whole(scores[0]) - min(whole(s) for s in scores[1:]))
    v = {"checkIns": len(set(stats["checkInDates"])), "bestStreak": best_streak(stats["checkInDates"]),
         "mapResults": len(scores), "mapDrop": drop, "goodThings": stats["goodThings"],
         "sessionDays": stats["sessionDays"], "plannedShifts": stats["plannedShifts"],
         "hardShifts": stats["hardShifts"]}
    reached = []
    for mid, rule in MILESTONES:
        name, op, n = rule.split()
        if v[name] >= int(n):
            reached.append(mid)
    nxt = next((mid for mid, _ in MILESTONES if mid not in reached and mid != "hardShiftCare"), None)
    return {"reached": reached, "next": nxt, "values": v}


def golden():
    ev = lambda title, s, e, all_day=False: {"title": title, "start": s, "end": e, "allDay": all_day}
    imports = [
        ("empty", [], [], "2026-12-07"),
        ("typical-roster", [ev("Night 7p-7a", "2026-12-08T19:00", "2026-12-09T07:00"),
                            ev("Day", "2026-12-10T07:00", "2026-12-10T19:30"),
                            ev("Eve", "2026-12-12T15:00", "2026-12-12T23:30")], [], "2026-12-07"),
        ("skips", [ev("Staff meeting", "2026-12-08T09:00", "2026-12-08T10:00"),
                   ev("Vacation", "2026-12-09T00:00", "2026-12-10T00:00", True),
                   ev("Double", "2026-12-11T07:00", "2026-12-12T00:00"),
                   ev("Next month", "2027-01-15T07:00", "2027-01-15T19:00"),
                   ev("Yesterday", "2026-12-06T07:00", "2026-12-06T19:00")], [], "2026-12-07"),
        ("same-day-and-existing", [ev("B shift", "2026-12-08T19:00", "2026-12-09T07:00"),
                                   ev("A shift", "2026-12-08T07:00", "2026-12-08T15:00"),
                                   ev("Taken", "2026-12-10T07:00", "2026-12-10T19:00")], ["2026-12-10"], "2026-12-07"),
        ("kind-boundaries", [ev("a", "2026-12-07T03:59", "2026-12-07T12:00"), ev("b", "2026-12-08T04:00", "2026-12-08T12:00"),
                             ev("c", "2026-12-09T10:59", "2026-12-09T19:00"), ev("d", "2026-12-10T11:00", "2026-12-10T19:00"),
                             ev("e", "2026-12-11T17:59", "2026-12-12T02:00"), ev("f", "2026-12-12T18:00", "2026-12-13T02:00")],
         [], "2026-12-07"),
        ("last-day-of-range-and-16h", [ev("Long", "2026-12-20T07:00", "2026-12-20T23:00"),
                                       ev("Past range", "2026-12-21T07:00", "2026-12-21T19:00")], [], "2026-12-07"),
    ]
    import_cases = [{"name": n, "events": e, "existingDates": x, "today": t, "expected": import_events(e, x, t)}
                    for n, e, x, t in imports]
    st = lambda **k: dict({"checkInDates": [], "mapScores": [], "goodThings": 0, "sessionDays": 0,
                           "plannedShifts": 0, "hardShifts": 0}, **k)
    run = lambda start, n: [(dt.date.fromisoformat(start) + dt.timedelta(days=i)).isoformat() for i in range(n)]
    ms = [
        ("new", st()),
        ("first-week", st(checkInDates=run("2026-12-01", 7))),
        ("gappy-month", st(checkInDates=run("2026-11-01", 5) + run("2026-11-07", 6) + run("2026-11-14", 25))),
        ("duplicates", st(checkInDates=["2026-12-01", "2026-12-01", "2026-12-02"])),
        ("map-drops", st(checkInDates=run("2026-10-01", 40), mapScores=[64.4, 58.5, 54.4, 57])),
        ("map-rounding", st(mapScores=[59.5, 49.5])),
        ("map-rises", st(mapScores=[40, 55, 60])),
        ("lots", st(checkInDates=run("2026-01-01", 120), mapScores=[70, 50], goodThings=52, sessionDays=12,
                    plannedShifts=10, hardShifts=2)),
        ("hard-shift-only", st(hardShifts=1)),
    ]
    milestone_cases = [{"name": n, "stats": s, "expected": milestones(s)} for n, s in ms]
    return {"about": "Generated by tools/nurse_calendar_engine.py --write-golden.",
            "importCases": import_cases, "milestoneCases": milestone_cases}


def main():
    g = golden()
    if "--write-golden" in sys.argv:
        open(GOLDEN, "w").write(json.dumps(g, indent=1) + "\n")
    for c in g["importCases"]:
        e = c["expected"]
        print("import %-28s %s | skipped %s" % (c["name"], [(s["date"][5:], s["kind"], s["start"], s["end"]) for s in e["shifts"]],
                                               [(s["title"], s["reason"]) for s in e["skipped"]]))
    for c in g["milestoneCases"]:
        e = c["expected"]
        print("milestones %-14s next=%-14s %s" % (c["name"], e["next"], e["reached"]))


if __name__ == "__main__":
    main()
