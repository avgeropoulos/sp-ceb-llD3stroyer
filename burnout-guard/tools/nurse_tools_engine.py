#!/usr/bin/env python3
"""Reference implementation of the nurse tools (docs/NURSE-TOOLS.md): hours and pay,
"Should I pick up this shift?", and license and certification tracking.

Swift and Kotlin must match the golden cases (money to the cent, hours to the minute):

    python3 tools/nurse_tools_engine.py --write-golden   # evidence/golden/nurse_tools_cases.json
"""
import datetime as dt
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import nurse_map_engine as nm            # noqa: E402
import shift_sleep_engine as ss          # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GOLDEN = os.path.join(ROOT, "evidence", "golden", "nurse_tools_cases.json")

OVERTIME_AFTER = 40 * 60      # minutes a week, US federal rule (FLSA); many employers differ
OVERTIME_RATE = 1.5


def cents(x):
    """Round half away from zero to the cent, returned as an integer number of cents."""
    v = x * 100
    return int(v + 0.5) if v >= 0 else -int(-v + 0.5)


# ---------------------------------------------------------------------------------------------
# Hours and pay
# ---------------------------------------------------------------------------------------------

def paid_minutes(shift, unpaid_break):
    length = ss.shift_length(shift["start"], shift["end"])
    return max(0, length - max(0, unpaid_break))


def weekday(date_str):
    return dt.date.fromisoformat(date_str).weekday()      # Monday 0 .. Sunday 6


def week_index(date_str, week_starts, anchor):
    """Index of the pay week holding date_str. week_starts: 0 Monday .. 6 Sunday.
    anchor: any ISO date; weeks are counted from the week containing it."""
    d = dt.date.fromisoformat(date_str)
    a = dt.date.fromisoformat(anchor)
    a_start = a - dt.timedelta(days=(a.weekday() - week_starts) % 7)
    return (d - a_start).days // 7


def pay(shifts, settings):
    """shifts: [{"date": ISO, "kind", "start", "end"}]. A shift belongs to the date it starts.
    settings: {"baseRate", "eveningDiff", "nightDiff", "weekendDiff" (all per hour), "unpaidBreak"
    (minutes), "weekStarts" (0..6), "overtime" (bool)}.

    Returns {"minutes", "regularMinutes", "overtimeMinutes", "baseCents", "overtimeCents",
    "differentialCents", "totalCents", "weeks": [{"week", "minutes", "overtimeMinutes"}]}.
    Overtime: paid minutes over 40 hours in a pay week, taken from the latest shifts of
    that week, at 1.5 times the base rate. Differentials are paid per hour on top, not
    multiplied by overtime. Weekend = the shift starts on Saturday or Sunday.
    """
    base = settings["baseRate"]
    if not shifts:
        return {"minutes": 0, "regularMinutes": 0, "overtimeMinutes": 0, "baseCents": 0,
                "overtimeCents": 0, "differentialCents": 0, "totalCents": 0, "weeks": []}
    anchor = min(s["date"] for s in shifts)
    by_week = {}
    for s in sorted(shifts, key=lambda s: (s["date"], s["start"])):
        by_week.setdefault(week_index(s["date"], settings["weekStarts"], anchor), []).append(s)
    total = regular = overtime = 0
    diff_money = 0.0
    weeks = []
    for w in sorted(by_week):
        mins = [paid_minutes(s, settings["unpaidBreak"]) for s in by_week[w]]
        wk_total = sum(mins)
        wk_ot = max(0, wk_total - OVERTIME_AFTER) if settings["overtime"] else 0
        total += wk_total
        overtime += wk_ot
        regular += wk_total - wk_ot
        weeks.append({"week": w, "minutes": wk_total, "overtimeMinutes": wk_ot})
        for s, m in zip(by_week[w], mins):
            rate = 0.0
            if s["kind"] == "evening":
                rate += settings["eveningDiff"]
            elif s["kind"] == "night":
                rate += settings["nightDiff"]
            if weekday(s["date"]) >= 5:
                rate += settings["weekendDiff"]
            diff_money += rate * m / 60
    base_c = cents(base * regular / 60)
    ot_c = cents(base * OVERTIME_RATE * overtime / 60)
    diff_c = cents(diff_money)
    return {"minutes": total, "regularMinutes": regular, "overtimeMinutes": overtime,
            "baseCents": base_c, "overtimeCents": ot_c, "differentialCents": diff_c,
            "totalCents": base_c + ot_c + diff_c, "weeks": weeks}


def extra_shift(model, profile, shifts, extra, settings):
    """"Should I pick up this shift?" for one extra shift added to the same pay week.

    Returns {"addedMinutes", "addedCents" (pay with it minus pay without, so overtime
    counts), "weekMinutesBefore", "weekMinutesAfter", "pctBefore", "pctAfter",
    "hoursPerWeekBefore", "hoursPerWeekAfter"} where the percentile uses the map profile's
    usual hours plus the extra shift's paid hours (rounded to whole hours, max 100);
    pct fields are None without a profile.
    """
    anchor = min([s["date"] for s in shifts] + [extra["date"]])
    w = week_index(extra["date"], settings["weekStarts"], anchor)
    same_week = [s for s in shifts if week_index(s["date"], settings["weekStarts"], anchor) == w]
    before = pay(same_week, settings)
    after = pay(same_week + [extra], settings)
    added = paid_minutes(extra, settings["unpaidBreak"])
    out = {"addedMinutes": added, "addedCents": after["totalCents"] - before["totalCents"],
           "weekMinutesBefore": before["minutes"], "weekMinutesAfter": after["minutes"],
           "pctBefore": None, "pctAfter": None, "hoursPerWeekBefore": None, "hoursPerWeekAfter": None}
    if profile is not None:
        q = model["survey"]["quantiles"]
        h0 = profile["hoursPerWeek"]
        h1 = min(100, h0 + int(added / 60 + 0.5))
        _, p0, _ = nm.likelihood(model, profile)
        _, p1, _ = nm.likelihood(model, dict(profile, hoursPerWeek=h1))
        out.update(pctBefore=nm.percentile(q, p0), pctAfter=nm.percentile(q, p1),
                   hoursPerWeekBefore=h0, hoursPerWeekAfter=h1)
    return out


# ---------------------------------------------------------------------------------------------
# License and certifications
# ---------------------------------------------------------------------------------------------

REMIND_DAYS = [90, 30, 7]


def add_years(d, years):
    try:
        return d.replace(year=d.year + years)
    except ValueError:                       # 29 February
        return d.replace(year=d.year + years, day=28)


def credential_status(cred, ce_entries, today):
    """cred: {"id", "name", "expires": ISO, "ceHoursRequired" (number or None), "cycleYears"
    (int, default 2)}. ce_entries: [{"date": ISO, "hours": number, "credentialId"}].

    Returns {"daysLeft", "state": "expired" | "dueSoon" (<= 30 days) | "upcoming" (<= 90) | "ok",
    "ceHours" (sum of this credential's entries dated after expires - cycleYears and on or
    before expires), "ceRemaining" (max 0) or None, "hoursPerMonth" (ceRemaining spread over
    the months left, rounded up to 0.5; 0 if nothing remains; None if expired or no
    requirement), "reminders": the ISO dates 90, 30 and 7 days before expiry that are after today}.
    """
    exp = dt.date.fromisoformat(cred["expires"])
    t = dt.date.fromisoformat(today)
    days = (exp - t).days
    state = "expired" if days < 0 else "dueSoon" if days <= 30 else "upcoming" if days <= 90 else "ok"
    start = add_years(exp, -cred.get("cycleYears", 2))
    hours = sum(e["hours"] for e in ce_entries
                if e["credentialId"] == cred["id"] and start < dt.date.fromisoformat(e["date"]) <= exp)
    req = cred.get("ceHoursRequired")
    remaining = per_month = None
    if req is not None:
        remaining = max(0.0, req - hours)
        if days >= 0:
            months = max(1.0, days / 30.4375)
            per_month = 0.0 if remaining == 0 else -(-remaining / months // 0.5) * 0.5
    reminders = [(exp - dt.timedelta(days=n)).isoformat() for n in REMIND_DAYS
                 if exp - dt.timedelta(days=n) > t]
    return {"daysLeft": days, "state": state, "ceHours": round(hours, 4),
            "ceRemaining": None if remaining is None else round(remaining, 4),
            "hoursPerMonth": per_month, "reminders": reminders}


# ---------------------------------------------------------------------------------------------

def golden():
    H = lambda h, m=0: h * 60 + m
    S = {"baseRate": 42.5, "eveningDiff": 2.0, "nightDiff": 4.75, "weekendDiff": 3.0,
         "unpaidBreak": 30, "weekStarts": 6, "overtime": True}
    D = lambda d: {"date": d, "kind": "day", "start": H(7), "end": H(19)}
    N = lambda d: {"date": d, "kind": "night", "start": H(19), "end": H(7)}
    E = lambda d: {"date": d, "kind": "evening", "start": H(15), "end": H(23, 30)}
    pay_cases = [
        ("empty", [], S),
        ("three-days", [D("2026-12-07"), D("2026-12-08"), D("2026-12-09")], S),
        ("four-nights-overtime", [N("2026-12-07"), N("2026-12-08"), N("2026-12-09"), N("2026-12-10")], S),
        ("weekend-and-evening", [D("2026-12-05"), E("2026-12-06"), N("2026-12-12")], S),
        ("two-weeks-monday-start", [D("2026-12-06"), D("2026-12-07"), D("2026-12-08"), D("2026-12-09"),
                                    D("2026-12-13"), D("2026-12-14")], dict(S, weekStarts=0)),
        ("no-overtime-rule", [N("2026-12-07"), N("2026-12-08"), N("2026-12-09"), N("2026-12-10")],
         dict(S, overtime=False)),
        ("no-break-odd-rate", [D("2026-12-07"), N("2026-12-08")], dict(S, unpaidBreak=0, baseRate=38.17)),
        ("break-longer-than-shift", [{"date": "2026-12-07", "kind": "day", "start": H(9), "end": H(13)}],
         dict(S, unpaidBreak=300)),
    ]
    model = nm.load_model()
    prof = {"sex": "female", "age": 31, "yearsInNursing": 6, "hoursPerWeek": 36, "setting": "hospital",
            "directCare": True, "shiftLength": "twelvePlus", "breaks": "sometimes", "patientsPerNurse": 5}
    three = [N("2026-12-07"), N("2026-12-08"), N("2026-12-09")]
    extra_cases = [
        ("fourth-night-into-overtime", prof, three, N("2026-12-11"), S),
        ("day-in-quiet-week", prof, [D("2026-12-07")], D("2026-12-09"), S),
        ("no-profile", None, three, D("2026-12-12"), S),
        ("hours-cap-100", dict(prof, hoursPerWeek=95), three, N("2026-12-11"), S),
        ("other-week", prof, three, N("2026-12-14"), S),
    ]
    creds = [
        ("rn-license-on-track", {"id": "rn", "name": "RN license", "expires": "2027-06-30", "ceHoursRequired": 30,
                                 "cycleYears": 2},
         [{"date": "2025-08-01", "hours": 10, "credentialId": "rn"}, {"date": "2026-03-15", "hours": 7.5, "credentialId": "rn"},
          {"date": "2025-06-30", "hours": 20, "credentialId": "rn"}, {"date": "2026-04-01", "hours": 3, "credentialId": "bls"}],
         "2026-12-06"),
        ("due-soon-done", {"id": "rn", "name": "RN license", "expires": "2026-12-31", "ceHoursRequired": 15,
                           "cycleYears": 2}, [{"date": "2026-01-10", "hours": 16, "credentialId": "rn"}], "2026-12-06"),
        ("bls-no-ce", {"id": "bls", "name": "BLS", "expires": "2027-02-01", "ceHoursRequired": None}, [], "2026-12-06"),
        ("expired", {"id": "acls", "name": "ACLS", "expires": "2026-11-30", "ceHoursRequired": 8, "cycleYears": 2},
         [], "2026-12-06"),
        ("leap-day-cycle", {"id": "rn", "name": "RN", "expires": "2028-02-29", "ceHoursRequired": 24, "cycleYears": 3},
         [{"date": "2025-02-28", "hours": 5, "credentialId": "rn"}, {"date": "2025-03-01", "hours": 4, "credentialId": "rn"}],
         "2026-12-06"),
        ("expires-today", {"id": "rn", "name": "RN", "expires": "2026-12-06", "ceHoursRequired": 20, "cycleYears": 2},
         [{"date": "2026-12-06", "hours": 2, "credentialId": "rn"}], "2026-12-06"),
    ]
    return {
        "about": "Generated by tools/nurse_tools_engine.py --write-golden. Money in integer cents.",
        "payCases": [{"name": n, "shifts": sh, "settings": st, "expected": pay(sh, st)} for n, sh, st in pay_cases],
        "extraShiftCases": [{"name": n, "profile": p, "shifts": sh, "extra": ex, "settings": st,
                             "expected": extra_shift(model, p, sh, ex, st)} for n, p, sh, ex, st in extra_cases],
        "credentialCases": [{"name": n, "credential": c, "ceEntries": e, "today": t,
                             "expected": credential_status(c, e, t)} for n, c, e, t in creds],
    }


def main():
    g = golden()
    if "--write-golden" in sys.argv:
        open(GOLDEN, "w").write(json.dumps(g, indent=1) + "\n")
    for c in g["payCases"]:
        e = c["expected"]
        print("pay %-26s %5.1fh (OT %4.1fh) $%8.2f" % (c["name"], e["minutes"] / 60, e["overtimeMinutes"] / 60, e["totalCents"] / 100))
    for c in g["extraShiftCases"]:
        e = c["expected"]
        print("extra %-28s +%4.1fh +$%7.2f pct %s -> %s" % (c["name"], e["addedMinutes"] / 60, e["addedCents"] / 100,
                                                             e["pctBefore"] and round(e["pctBefore"]), e["pctAfter"] and round(e["pctAfter"])))
    for c in g["credentialCases"]:
        e = c["expected"]
        print("cred %-22s %s" % (c["name"], e))


if __name__ == "__main__":
    main()
