#!/usr/bin/env python3
"""Reference implementation of docs/NURSE-MAP.md (the burnout map engine).

Swift and Kotlin must reproduce these results to 1e-9. Regenerate the golden
cases with:

    python3 tools/nurse_map_engine.py --write-golden

Standard library only.
"""
import json
import math
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODEL = os.path.join(ROOT, "evidence", "nurse-map", "model.json")
GOLDEN = os.path.join(ROOT, "evidence", "golden", "nurse_map_cases.json")

FACTOR_ORDER = ["hours", "age", "years", "setting", "directCare", "sex", "staffing", "shift", "breaks"]
PLAN_BY_LEVEL = {
    1: ["unwind", "breathing-1"],
    2: ["paced-breathing", "protect-breaks"],
    3: ["muscle-relaxation", "body-scan", "plan-recovery"],
    4: ["talk-to-someone"],
}


def clamp(x, lo, hi):
    return min(max(x, lo), hi)


def load_model(path=MODEL):
    return json.load(open(path))


def meta_log_or(model, fid):
    for f in model["meta"]:
        if f["id"] == fid:
            return f["logOR"]
    raise KeyError(fid)


# Quick check (docs/NURSE-MAP.md section 12): the 4 highest-yield work-related items
# (indices into the 7), and the 5 work questions that carry nearly all of the survey
# model's signal. The rest of the profile is filled in from the national survey.
QUICK_ITEMS = [0, 1, 4, 6]
QUICK_AGE_MINUS_YEARS = 27      # weighted median of age minus years in nursing, NSSRN 2022


def cbi_score(answers):
    """answers: 7 entries 0..4, or None for an item not asked (Quick check). The score is
    the mean of the answered items on the 0 to 100 scale; at least 4 must be answered."""
    if len(answers) != 7 or any(a is not None and a not in (0, 1, 2, 3, 4) for a in answers):
        raise ValueError("seven answers 0..4 (or None) required")
    given = [(i, a) for i, a in enumerate(answers) if a is not None]
    if len(given) < 4:
        raise ValueError("at least four answers required")
    total = 0.0
    for i, a in given:
        total += (100 - 25 * a) if i == 3 else 25 * a
    return total / len(given)


def quick_answers(four):
    """The Quick check's 4 answers placed into the 7-item list, None elsewhere."""
    if len(four) != 4:
        raise ValueError("four answers required")
    out = [None] * 7
    for i, a in zip(QUICK_ITEMS, four):
        out[i] = a
    return out


def quick_profile(sex, age, hours_per_week, setting, years=None):
    """A full profile from the Quick check's work questions. Years in nursing is asked too;
    direct care is assumed unless the setting is not patient-facing (about 9 in 10 nurses in
    patient-facing settings give direct care), and shift, breaks and staffing stay unknown."""
    if years is None:
        years = max(0, min(50, age - QUICK_AGE_MINUS_YEARS))
    return {"sex": sex, "age": age, "yearsInNursing": years, "hoursPerWeek": hours_per_week,
            "setting": setting, "directCare": setting != "notPatientFacing",
            "shiftLength": "unknown", "breaks": "unknown", "patientsPerNurse": None}


def percentile(q, p):
    if p <= q[0]:
        return 0.0
    if p >= q[100]:
        return 100.0
    i = 0
    for j in range(100):
        if q[j] <= p:
            i = j
    # q[i] <= p < q[i+1]
    return i + (p - q[i]) / (q[i + 1] - q[i])


def likelihood(model, profile):
    b = {k: v["beta"] for k, v in model["survey"]["coefficients"].items()}
    c = model["centering"]
    share = model["survey"]["femaleShare"]
    x_female = {"female": 1.0, "male": 0.0, "other": share}[profile["sex"]]
    a = (clamp(profile["age"], 20, 79) - 45) / 10
    y10 = (clamp(profile["yearsInNursing"], 0, 45) - 15) / 10
    h = clamp(profile["hoursPerWeek"], 0, 80)
    to40 = (min(h, 40) - 36) / 10
    over40 = max(h - 40, 0) / 10
    s = profile["setting"]
    xs = {"hospital": 1.0 if s == "hospital" else 0.0,
          "inpatient_other": 1.0 if s == "otherInpatient" else 0.0,
          "outpatient": 1.0 if s == "outpatient" else 0.0}
    care = 1.0 if profile["directCare"] else 0.0

    lp = (b["const"] + b["female"] * x_female + b["age10"] * a + b["age10_sq"] * a * a
          + b["years10"] * y10 + b["hours_to40_10"] * to40 + b["hours_over40_10"] * over40
          + b["hospital"] * xs["hospital"] + b["inpatient_other"] * xs["inpatient_other"]
          + b["outpatient"] * xs["outpatient"] + b["patient_care"] * care)

    terms = {
        "hours": b["hours_to40_10"] * ((min(h, 40) - 40) / 10) + b["hours_over40_10"] * over40,
        "age": b["age10"] * a + b["age10_sq"] * a * a,
        "years": b["years10"] * y10,
        "setting": (b["hospital"] * xs["hospital"] + b["inpatient_other"] * xs["inpatient_other"]
                    + b["outpatient"] * xs["outpatient"] - b["hospital"]),
        "directCare": b["patient_care"] * (care - 1),
        "sex": b["female"] * (x_female - share),
    }

    n = profile.get("patientsPerNurse")
    if n is not None:
        off = meta_log_or(model, "staffing") * (clamp(n, 1, 12) - c["staffingPatients"])
        lp += off
        terms["staffing"] = off
    shift = profile.get("shiftLength", "unknown")
    if shift != "unknown":
        off = (meta_log_or(model, "shift12") * ((1.0 if shift == "twelvePlus" else 0.0) - c["shift12Share"])
               + meta_log_or(model, "shift10") * ((1.0 if shift == "about10" else 0.0) - c["shift10Share"]))
        lp += off
        terms["shift"] = off
    br = profile.get("breaks", "unknown")
    if br != "unknown":
        off = (meta_log_or(model, "breaksRarely") * ((1.0 if br == "rarelyNever" else 0.0) - c["breaksRarelyShare"])
               + meta_log_or(model, "breaksSometimes") * ((1.0 if br == "sometimes" else 0.0) - c["breaksSometimesShare"]))
        lp += off
        terms["breaks"] = off

    p = 1 / (1 + math.exp(-lp))
    ordered = sorted(((k, terms[k]) for k in FACTOR_ORDER if k in terms),
                     key=lambda kv: -abs(kv[1]))  # sorted() is stable: ties keep FACTOR_ORDER
    factors = [{"id": k, "term": t, "multiplier": math.exp(t)} for k, t in ordered]
    return lp, p, factors


def level_for(score, pct):
    if score < 35:
        lvl = 1
    elif score < 50:
        lvl = 2
    elif score < 75:
        lvl = 3
    else:
        lvl = 4
    if pct >= 75 and lvl <= 2:
        lvl += 1
    return lvl


def plan_for(level):
    steps = []
    for lv in range(level, 0, -1):
        steps += PLAN_BY_LEVEL[lv]
    return steps


def evaluate(model, profile, answers):
    lp, p, factors = likelihood(model, profile)
    pct = percentile(model["survey"]["quantiles"], p)
    score = cbi_score(answers)
    lvl = level_for(score, pct)
    return {"linearPredictor": lp, "likelihood": p, "percentile": pct, "cbiScore": score,
            "level": lvl, "plan": plan_for(lvl), "factors": factors}


# ---------------------------------------------------------------------------------------------
# Projections: "Where you could be" (docs/NURSE-MAP.md section 9)
# ---------------------------------------------------------------------------------------------

WORK_CHANGES = ["breaks", "shift", "hours"]
# The one plan every screen projects with when none is saved (docs/SHIFTBLOOM-TRUST.md, SB-02):
# the snapshot, the paywall, Where you could be and What helps all use it.
STANDARD_PLAN_DAYS = 3


def work_changes_available(profile):
    """The work changes a nurse can choose, in display order."""
    out = []
    if profile.get("breaks", "unknown") in ("rarelyNever", "sometimes"):
        out.append("breaks")
    if profile.get("shiftLength", "unknown") in ("twelvePlus", "about10"):
        out.append("shift")
    if profile["hoursPerWeek"] > 40:
        out.append("hours")
    return out


def apply_changes(profile, changes):
    new = dict(profile)
    avail = work_changes_available(profile)
    for c in changes:
        if c not in avail:
            continue
        if c == "breaks":
            new["breaks"] = "alwaysUsually"
        elif c == "shift":
            new["shiftLength"] = "upTo8"
        elif c == "hours":
            new["hoursPerWeek"] = 40
    return new


def ramp(model, week):
    return min(week / model["projection"]["rampWeeks"], 1.0)


def project(model, profile, answers, days_per_week, changes):
    pr = model["projection"]
    sd = pr["scoreSD"]
    s0 = cbi_score(answers)
    lp0, _, _ = likelihood(model, profile)
    q = model["survey"]["quantiles"]
    pct0 = percentile(q, 1 / (1 + math.exp(-lp0)))

    new_profile = apply_changes(profile, changes)
    lp1, p1, _ = likelihood(model, new_profile)
    pct1 = percentile(q, p1)
    work = (lp1 - lp0) * pr["oddsToEffectSize"] * sd          # score points, <= 0
    dose = min(max(days_per_week, 0) / pr["referenceDaysPerWeek"], 1.0)

    def series(program_scale, work_points):
        pts = []
        for w in range(pr["horizonWeeks"] + 1):
            r = ramp(model, w)
            mid = clamp(s0 + r * (pr["programG"] * sd * program_scale + work_points), 0, 100)
            lo = clamp(s0 + r * (pr["programGLo"] * sd * program_scale + work_points), 0, 100)
            hi = clamp(s0 + r * (pr["programGHi"] * sd * program_scale + work_points), 0, 100)
            pts.append({"week": w, "score": mid, "low": lo, "high": hi})
        return pts

    def scenario(sid, program_scale, work_points, pct):
        pts = series(program_scale, work_points)
        end = pts[-1]["score"]
        return {"id": sid, "percentile": pct, "points": pts, "endScore": end,
                "endLevel": level_for(end, pct), "change": end - s0}

    return {
        "startScore": s0, "startPercentile": pct0, "startLevel": level_for(s0, pct0),
        "dose": dose, "workPoints": work,
        "applied": [c for c in changes if c in work_changes_available(profile)],
        "scenarios": [
            scenario("none", 0.0, 0.0, pct0),
            scenario("program", 1.0, 0.0, pct0),
            scenario("plan", dose, work, pct1),
        ],
    }


# ---------------------------------------------------------------------------------------------
# Trust release (docs/SHIFTBLOOM-TRUST.md, SB-02): the whole numbers every headline uses, so
# no screen rounds on its own. Pure functions of the model and of project(); nothing new is
# estimated here.
# ---------------------------------------------------------------------------------------------

def round_half_away(x):
    """Swift's rounded(): halves go away from zero. Python's round() must not be used."""
    w = math.floor(abs(x))
    if abs(x) - w >= 0.5:
        w += 1
    return int(w) if x >= 0 else -int(w)


def trial_range(model):
    """X and Y of "In trials of similar programs, scores went down by about X to Y points on
    average": the pooled trial effect's 95% interval (programGHi, programGLo) in score points,
    as positive whole numbers, smaller first. The same numbers as What helps' program row."""
    pr = model["projection"]
    return {"low": round_half_away(-pr["programGHi"] * pr["scoreSD"]),
            "high": round_half_away(-pr["programGLo"] * pr["scoreSD"])}


def projection_summary(model, proj):
    """The whole numbers shown with a projection: today's score, the trial range, and each
    line's week-12 value with its band (none has no band: low = high = score)."""
    out = {"startScore": round_half_away(proj["startScore"]), "trialRange": trial_range(model), "lines": []}
    for sc in proj["scenarios"]:
        end = sc["points"][-1]
        out["lines"].append({"id": sc["id"], "endScore": round_half_away(end["score"]),
                             "endLow": round_half_away(end["low"]), "endHigh": round_half_away(end["high"]),
                             "endLevel": sc["endLevel"]})
    return out


def level_note(score, pct):
    """Why the level is what it is. scoreLevel is the level from the score alone; bumped is
    true when the work-pattern rule in level_for raised it (pct >= 75 and score level 1 or 2).
    percentWhole is the rounded percentile the explanation names."""
    lvl = level_for(score, pct)
    alone = level_for(score, 0.0)
    return {"level": lvl, "scoreLevel": alone, "bumped": lvl != alone, "percentWhole": round_half_away(pct)}


# ---------------------------------------------------------------------------------------------
# What helps (docs/NURSE-MAP.md section 10) and "out of 100 nurses" (section 11)
# ---------------------------------------------------------------------------------------------

HELP_ORDER = ["program", "breaks", "shift", "hours", "staffing"]
STAFFING_FEWER = 2


def per_hundred(model, odds_ratio):
    """Nurses out of 100 with high burnout if the national 2021 rate had this odds ratio applied."""
    base = max(model["survey"]["prevalence"], key=lambda y: y["year"])["high"]
    odds = base / (1 - base) * odds_ratio
    return 100 * odds / (1 + odds)


def what_helps(model, profile):
    """Ranked ways to lower burnout, in score points (higher = bigger drop). profile may be None."""
    pr = model["projection"]
    sd, k = pr["scoreSD"], pr["oddsToEffectSize"]
    items = [{"id": "program", "points": -pr["programG"] * sd, "low": -pr["programGHi"] * sd,
              "high": -pr["programGLo"] * sd, "evidence": "pooledTrials", "inPlanChange": None}]
    if profile is not None:
        lp0, _, _ = likelihood(model, profile)
        for c in work_changes_available(profile):
            lp1, _, _ = likelihood(model, apply_changes(profile, [c]))
            pts = (lp0 - lp1) * k * sd
            items.append({"id": c, "points": pts, "low": pts, "high": pts, "evidence": "surveys", "inPlanChange": c})
        n = profile.get("patientsPerNurse")
        if n is not None and profile["setting"] in ("hospital", "otherInpatient"):
            n_c = clamp(n, 1, 12)
            fewer = min(STAFFING_FEWER, n_c - 1)
            if fewer > 0:
                f = next(m for m in model["meta"] if m["id"] == "staffing")
                pts = f["logOR"] * fewer * k * sd
                items.append({"id": "staffing", "points": pts, "low": math.log(f["lo"]) * fewer * k * sd,
                              "high": math.log(f["hi"]) * fewer * k * sd, "evidence": "pooledSurveys",
                              "inPlanChange": None, "fewerPatients": fewer})
    order = {h: i for i, h in enumerate(HELP_ORDER)}
    items.sort(key=lambda it: (-round(it["points"], 9), order[it["id"]]))
    return items


# ---------------------------------------------------------------------------------------------
# Nurses like you (docs/NURSE-MAP.md section 13): context from the national survey by sex and age
# ---------------------------------------------------------------------------------------------

def nurses_like_you(model, sex, age):
    """The national survey's share of nurses who felt burned out a few times a week or more in
    2021, for the user's age band, by sex. Returns {"band", "share", "lo", "hi", "otherShare",
    "text"} where otherShare is the other sex's share (None for "other")."""
    rows = model["survey"]["bySexAge"]
    row = next(r for r in rows if age >= r["minAge"] and (r["maxAge"] is None or age <= r["maxAge"]))
    band = row["label"][0].lower() + row["label"][1:]
    pct = lambda x: int(100 * x + 0.5)
    if sex == "female":
        me, other, who, other_who = row["women"], row["men"], "women nurses", "men"
    elif sex == "male":
        me, other, who, other_who = row["men"], row["women"], "men nurses", "women"
    else:
        me, other, who, other_who = row["all"], None, "nurses", None
    ages = band if band.startswith("under") else "aged " + band
    text = "Among US %s %s, %d%% felt burned out a few times a week or more in 2021" % (who, ages, pct(me["high"]))
    text += (" (%s the same age: %d%%)." % (other_who, pct(other["high"]))) if other else "."
    return {"band": row["label"], "share": me["high"], "lo": me["lo"], "hi": me["hi"],
            "otherShare": other["high"] if other else None, "text": text}


def golden_cases(model):
    P = lambda **k: dict({"sex": "female", "age": 45, "yearsInNursing": 15, "hoursPerWeek": 40,
                          "setting": "hospital", "directCare": True, "shiftLength": "unknown",
                          "breaks": "unknown", "patientsPerNurse": None}, **k)
    cases = [
        ("typical", P(), [2, 2, 2, 2, 2, 2, 2]),
        ("new-grad-nights-heavy", P(age=24, yearsInNursing=1, hoursPerWeek=60, shiftLength="twelvePlus",
                                     breaks="rarelyNever", patientsPerNurse=8), [3, 3, 3, 3, 3, 3, 3]),
        ("steady-outpatient", P(sex="male", age=58, yearsInNursing=30, hoursPerWeek=32, setting="outpatient",
                                 shiftLength="upTo8", breaks="alwaysUsually", patientsPerNurse=None), [1, 0, 0, 4, 1, 1, 0]),
        ("other-sex-mid", P(sex="other", age=36, yearsInNursing=8, hoursPerWeek=48, setting="otherInpatient",
                            shiftLength="about10", breaks="sometimes", patientsPerNurse=6), [2, 1, 2, 2, 2, 1, 1]),
        ("bump-by-pattern", P(age=27, yearsInNursing=3, hoursPerWeek=72, shiftLength="twelvePlus",
                              breaks="rarelyNever", patientsPerNurse=12), [1, 1, 1, 3, 1, 1, 1]),
        ("severe", P(age=41, yearsInNursing=12, hoursPerWeek=40), [4, 4, 4, 0, 4, 4, 4]),
        ("non-patient-facing", P(age=63, yearsInNursing=40, hoursPerWeek=20, setting="notPatientFacing",
                                 directCare=False), [0, 0, 0, 4, 0, 0, 0]),
        ("clamps", P(age=18, yearsInNursing=50, hoursPerWeek=100, patientsPerNurse=1), [2, 3, 1, 1, 3, 2, 4]),
        ("old-clamp", P(age=80, yearsInNursing=0, hoursPerWeek=0, patientsPerNurse=12), [1, 2, 3, 2, 1, 0, 2]),
        ("boundary-35", P(), [1, 1, 2, 2, 1, 2, 1]),
        ("boundary-50", P(), [2, 2, 2, 2, 2, 2, 2]),
        ("boundary-75", P(), [3, 3, 3, 1, 3, 3, 3]),
    ]
    out = []
    for name, prof, ans in cases:
        out.append({"name": name, "profile": prof, "answers": ans, "expected": evaluate(model, prof, ans)})
    pct_cases = [{"p": p, "expected": percentile(model["survey"]["quantiles"], p)}
                 for p in (0.0, 0.01, model["survey"]["quantiles"][0], 0.3, 0.45, 0.5,
                           model["survey"]["quantiles"][50], 0.62, 0.7, model["survey"]["quantiles"][100], 0.95)]
    proj = [
        ("typical-3-days", P(), [2, 2, 2, 2, 2, 2, 2], 3, []),
        ("heavy-all-changes", P(age=24, yearsInNursing=1, hoursPerWeek=60, shiftLength="twelvePlus",
                                breaks="rarelyNever", patientsPerNurse=8), [3, 3, 3, 1, 3, 3, 3], 6, ["breaks", "shift", "hours"]),
        ("breaks-only-daily", P(hoursPerWeek=36, shiftLength="twelvePlus", breaks="sometimes"), [3, 2, 3, 2, 2, 3, 2], 7,
         ["breaks"]),
        ("no-practice-hours", P(hoursPerWeek=52), [2, 3, 2, 2, 3, 2, 2], 0, ["hours"]),
        ("unavailable-changes-ignored", P(hoursPerWeek=32, shiftLength="upTo8", breaks="alwaysUsually"), [1, 1, 1, 3, 1, 1, 1], 2,
         ["breaks", "shift", "hours"]),
        ("floor-clamp", P(hoursPerWeek=70, shiftLength="about10", breaks="rarelyNever"), [0, 0, 1, 4, 0, 0, 0], 6,
         ["breaks", "shift", "hours"]),
        ("severe-unknowns", P(age=38, yearsInNursing=10, hoursPerWeek=44), [4, 4, 4, 0, 4, 4, 4], 4, ["hours", "shift"]),
    ]
    proj_cases = [{"name": n, "profile": pf, "answers": a, "daysPerWeek": d, "changes": ch,
                   "available": work_changes_available(pf), "expected": project(model, pf, a, d, ch)}
                  for n, pf, a, d, ch in proj]
    helps = [("no-map", None)] + [(n, pf) for n, pf, _a, _d, _c in proj] + [
        ("staffing-one-patient", P(patientsPerNurse=2, breaks="sometimes")),
        ("staffing-outpatient-ignored", P(setting="outpatient", patientsPerNurse=8, hoursPerWeek=50)),
        ("staffing-ten", P(patientsPerNurse=10, hoursPerWeek=48, shiftLength="about10")),
    ]
    help_cases = [{"name": n, "profile": pf, "expected": what_helps(model, pf)} for n, pf in helps]
    hundred = [{"oddsRatio": r, "expected": per_hundred(model, r)} for r in (1.0, 1.22, 1.26, 1.61, 0.5, 2.0)]
    like_you = [{"sex": sx, "age": ag, "expected": nurses_like_you(model, sx, ag)}
                for sx, ag in [("female", 24), ("male", 29), ("female", 30), ("male", 45), ("other", 52),
                               ("female", 59), ("male", 60), ("female", 80), ("other", 18)]]
    quick = [
        ("quick-typical", ("female", 41, 40, "hospital", 12), [2, 2, 2, 2]),
        ("quick-heavy-new-grad", ("female", 25, 60, "hospital", 2), [3, 4, 3, 4]),
        ("quick-outpatient-male", ("male", 55, 32, "outpatient", 28), [1, 0, 1, 0]),
        ("quick-not-patient-facing", ("other", 62, 24, "notPatientFacing", 35), [0, 1, 0, 1]),
        ("quick-years-defaulted", ("female", 30, 48, "otherInpatient", None), [2, 3, 2, 3]),
    ]
    quick_cases = []
    for n, (sx, ag, hr, st, yr), four in quick:
        prof = quick_profile(sx, ag, hr, st, yr)
        quick_cases.append({"name": n, "input": {"sex": sx, "age": ag, "hoursPerWeek": hr, "setting": st,
                                                "yearsInNursing": yr, "answers": four},
                            "profile": prof, "answers": quick_answers(four),
                            "expected": evaluate(model, prof, quick_answers(four))})
    # Trust release (docs/SHIFTBLOOM-TRUST.md, SB-02). Integers: compare exactly.
    summary_cases = [{"name": c["name"], "expected": projection_summary(model, c["expected"])} for c in proj_cases]
    # The paywall and Where you could be share one plan: the saved one, else 3 days a week and no changes.
    shared_plan = [
        ("typical-standard-plan", P(), [2, 2, 2, 2, 2, 2, 2]),
        ("bumped-standard-plan", P(age=27, yearsInNursing=3, hoursPerWeek=72, shiftLength="twelvePlus",
                                   breaks="rarelyNever", patientsPerNurse=12), [1, 1, 1, 3, 1, 1, 1]),
        ("severe-standard-plan", P(age=41, yearsInNursing=12, hoursPerWeek=40), [4, 4, 4, 0, 4, 4, 4]),
    ]
    for n, pf, a in shared_plan:
        summary_cases.append({"name": n, "profile": pf, "answers": a, "daysPerWeek": STANDARD_PLAN_DAYS, "changes": [],
                              "expected": projection_summary(model, project(model, pf, a, STANDARD_PLAN_DAYS, []))})
    level_notes = [{"score": s, "percentile": p, "expected": level_note(s, p)} for s, p in [
        (20.0, 50.0), (20.0, 74.99), (20.0, 75.0), (34.99, 80.0), (35.0, 74.6), (38.0, 75.2), (49.99, 96.4),
        (50.0, 90.0), (74.99, 99.0), (75.0, 99.0), (0.0, 100.0), (100.0, 0.0)]]
    return {"about": "Generated by tools/nurse_map_engine.py --write-golden from evidence/nurse-map/model.json.",
            "tolerance": 1e-9, "cases": out, "percentileCases": pct_cases, "projectionCases": proj_cases,
            "whatHelpsCases": help_cases, "perHundredCases": hundred, "quickCases": quick_cases, "likeYouCases": like_you,
            "quickItems": QUICK_ITEMS, "quickAgeMinusYears": QUICK_AGE_MINUS_YEARS,
            "standardPlan": {"daysPerWeek": STANDARD_PLAN_DAYS, "changes": []},
            "trialRange": trial_range(model), "projectionSummaryCases": summary_cases, "levelNoteCases": level_notes}


def main():
    model = load_model()
    g = golden_cases(model)
    if "--write-golden" in sys.argv:
        os.makedirs(os.path.dirname(GOLDEN), exist_ok=True)
        open(GOLDEN, "w").write(json.dumps(g, indent=1) + "\n")
    for c in g["cases"]:
        e = c["expected"]
        print("%-22s p=%.3f pct=%5.1f score=%5.1f level=%d plan=%s top=%s" % (
            c["name"], e["likelihood"], e["percentile"], e["cbiScore"], e["level"], e["plan"][0],
            ", ".join("%s x%.2f" % (f["id"], f["multiplier"]) for f in e["factors"][:3])))
    for c in g["whatHelpsCases"]:
        print("helps %-28s %s" % (c["name"], "  ".join("%s %.1f" % (i["id"], i["points"]) for i in c["expected"])))
    print("per 100:", ", ".join("%.2f->%.1f" % (c["oddsRatio"], c["expected"]) for c in g["perHundredCases"]))
    for c in g["projectionCases"]:
        e = c["expected"]
        print("%-28s start %5.1f L%d | %s" % (c["name"], e["startScore"], e["startLevel"], "  ".join(
            "%s %5.1f L%d (%+.1f)" % (sc["id"], sc["endScore"], sc["endLevel"], sc["change"]) for sc in e["scenarios"])))


if __name__ == "__main__":
    main()
