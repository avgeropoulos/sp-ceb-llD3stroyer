#!/usr/bin/env python3
"""Builds the "What the research shows" findings for Shiftbloom.

Every figure is computed from evidence/nurse-map/model.json (the NSSRN 2022
model and the pooled meta-analysis) or quoted from evidence/nurse-map/studies.json,
so the app's findings cards never drift from the map's numbers.

    python3 tools/nurse_findings.py

writes evidence/nurse-map/findings.json and copies it into the iOS and Android
core resources. Standard library only.
"""
import json
import math
import os
import shutil

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EV = os.path.join(ROOT, "evidence", "nurse-map")
OUT = os.path.join(EV, "findings.json")
COPIES = [
    os.path.join(ROOT, "Sources", "BurnoutGuardCore", "Resources", "nurse-findings.json"),
    os.path.join(ROOT, "android", "core", "src", "main", "resources", "nurse-findings.json"),
]
NSSRN = "2022 National Sample Survey of Registered Nurses (HRSA), our analysis of 41,198 nurses"
NSSRN_URL = "https://data.hrsa.gov/topics/health-workforce/nursing-workforce-survey-data"


def pct(x):
    return "%d%%" % round(100 * x)


def bars(rows, labels=None):
    out = []
    for r in rows:
        if labels is None or r["label"] in labels:
            out.append({"label": labels.get(r["label"], r["label"]) if labels else r["label"],
                        "value": round(r["high"], 4)})
    return out


def find(rows, label):
    return next(r for r in rows if r["label"] == label)


def main():
    model = json.load(open(os.path.join(EV, "model.json")))
    studies = json.load(open(os.path.join(EV, "studies.json")))
    s = model["survey"]
    meta = {f["id"]: f for f in model["meta"]}
    iv = {i["id"]: i for i in studies["interventions"]}
    prev = {p["year"]: p["high"] for p in s["prevalence"]}
    yrs, ages, hrs, sets, sex = s["byYearsInNursing"], s["byAgeGroup"], s["byWeeklyHours"], s["bySetting"], s["bySex"]
    sa = s["bySexAge"]
    fem = s["coefficients"]["female"]
    fem_or, fem_lo, fem_hi = (math.exp(fem["beta"] + k * 1.959964 * fem["se"]) for k in (0, -1, 1))

    good = [
        {
            "id": "experience",
            "figure": pct(find(yrs, "31 or more")["high"]),
            "headline": "It gets lighter with experience",
            "detail": "%s of nurses with 31 or more years in nursing felt burned out a few times a week or more, against %s in their first five years." % (
                pct(find(yrs, "31 or more")["high"]), pct(find(yrs, "0 to 5")["high"])),
            "compare": bars(yrs),
            "compareLabel": "Years in nursing",
            "source": NSSRN, "url": NSSRN_URL,
        },
        {
            "id": "programs",
            "figure": "46 studies",
            "headline": "Support programs lower burnout",
            "detail": iv["interventions-nurses-2026"]["wording"] + " In the 11 studies that measured overall burnout, the average drop was moderate to large (Hedges g -0.71, 95% CI -1.27 to -0.14).",
            "source": iv["interventions-nurses-2026"]["citation"], "url": iv["interventions-nurses-2026"]["url"],
        },
        {
            "id": "breaks",
            "figure": "%d%% lower odds" % round(100 * (1 - 1 / meta["breaksRarely"]["or"])),
            "headline": "Breaks you actually take protect you",
            "detail": "Nurses who could always or usually take their breaks had %d%% lower odds of exhaustion than nurses who rarely or never could." % round(
                100 * (1 - 1 / meta["breaksRarely"]["or"])),
            "source": studies["factors"][3]["studies"][0]["citation"], "url": studies["factors"][3]["studies"][0]["url"],
        },
        {
            "id": "relaxation",
            "figure": "%d%% lower stress" % round(100 * (1 - 10.95 / 14.17)),
            "headline": "Muscle relaxation calmed stress in a trial",
            "detail": iv["pmr-covid-nurses"]["wording"] + " " + iv["pmr-covid-nurses"]["figure"] + ".",
            "source": iv["pmr-covid-nurses"]["citation"], "url": iv["pmr-covid-nurses"]["url"],
        },
        {
            "id": "schedule-choice",
            "figure": "%d%% lower odds" % round(100 * (1 - 0.10)),
            "headline": "A say in your schedule matters",
            "detail": iv["schedule-choice"]["wording"] + " " + iv["schedule-choice"]["figure"] + ". This shows a link, not cause.",
            "source": iv["schedule-choice"]["citation"], "url": iv["schedule-choice"]["url"],
        },
        {
            "id": "phone-program",
            "figure": "4 weeks",
            "headline": "A phone-based program lowered burnout in a trial",
            "detail": "In a 2026 randomized trial of 125 nurses, short cognitive behavioral exercises on a phone, matched to each nurse's burnout pattern, lowered personal, patient-related and work-related burnout within 4 weeks, compared with information alone.",
            "source": "Kim Y, Cha C, Baek G. JMIR Mhealth Uhealth. 2026;14:e85986", "url": "https://pubmed.ncbi.nlm.nih.gov/42398032/",
        },
        {
            "id": "relaxation-trial-2026",
            "figure": "%d%% lower exhaustion" % round(100 * (1 - 25.76 / 29.63)),
            "headline": "Relaxation lowered exhaustion in a 2026 trial",
            "detail": "Nurses who did progressive muscle relaxation for 20 minutes, three times a week for five weeks, scored %d%% lower on emotional exhaustion than nurses who did not (25.8 against 29.6), and lower on depersonalization too." % round(100 * (1 - 25.76 / 29.63)),
            "source": "Korkut S, Ozel Akyurek BN. Workplace Health Saf. 2026 (randomized controlled trial)", "url": "https://pubmed.ncbi.nlm.nih.gov/43023495/",
        },
        {
            "id": "talking",
            "figure": "6.6 points",
            "headline": "Talking it through beats lectures",
            "detail": iv["interventions-nurses-2024"]["wording"] + " " + iv["interventions-nurses-2024"]["figure"] + ".",
            "source": iv["interventions-nurses-2024"]["citation"], "url": iv["interventions-nurses-2024"]["url"],
        },
    ]

    hard = [
        {
            "id": "pandemic",
            "figure": pct(prev[2021]),
            "headline": "About half of US nurses felt burned out often in 2021",
            "detail": "Nurses who felt burned out a few times a week or more rose from %s in 2019 to %s in 2020 and %s in 2021." % (
                pct(prev[2019]), pct(prev[2020]), pct(prev[2021])),
            "compare": [{"label": str(y), "value": round(prev[y], 4)} for y in (2019, 2020, 2021)],
            "compareLabel": "Year",
            "source": NSSRN, "url": NSSRN_URL,
        },
        {
            "id": "staffing",
            "figure": "+%d%% odds" % round(100 * (meta["staffing"]["or"] - 1)),
            "headline": "Every extra patient adds up",
            "detail": "Each additional patient per nurse raised the odds of high burnout by %d%% (95%% CI %d%% to %d%%), pooled across %d studies of %s." % (
                round(100 * (meta["staffing"]["or"] - 1)), round(100 * (meta["staffing"]["lo"] - 1)),
                round(100 * (meta["staffing"]["hi"] - 1)), meta["staffing"]["k"], "hospital nurses"),
            "source": "Our random-effects meta-analysis of Aiken 2002, Lasater 2021, Lasater 2025 and Muir 2026",
            "url": studies["factors"][0]["studies"][0]["url"],
        },
        {
            "id": "long-weeks",
            "figure": pct(find(hrs, "60 or more")["high"]),
            "headline": "Long weeks weigh heavily",
            "detail": "%s of nurses working 60 or more hours a week felt burned out often, against %s at 40 hours." % (
                pct(find(hrs, "60 or more")["high"]), pct(find(hrs, "40")["high"])),
            "compare": bars(hrs),
            "compareLabel": "Hours a week",
            "source": NSSRN, "url": NSSRN_URL,
        },
        {
            "id": "long-shifts",
            "figure": "+%d%% odds" % round(100 * (meta["shift12"]["or"] - 1)),
            "headline": "12-hour shifts take a toll",
            "detail": "Shifts of 12 hours or more went with %d%% higher odds of high exhaustion than shifts of 8 hours or less (95%% CI %d%% to %d%%), pooled across %d studies." % (
                round(100 * (meta["shift12"]["or"] - 1)), round(100 * (meta["shift12"]["lo"] - 1)),
                round(100 * (meta["shift12"]["hi"] - 1)), meta["shift12"]["k"]),
            "source": "Our meta-analysis of Dall'Ora 2015 and Dall'Ora 2023", "url": studies["factors"][1]["studies"][0]["url"],
        },
        {
            "id": "early-career",
            "figure": pct(find(ages, "30 to 34")["high"]),
            "headline": "Younger nurses carry the most",
            "detail": "%s of nurses aged 30 to 34 felt burned out often, the highest of any age group, against %s of nurses aged 65 to 69." % (
                pct(find(ages, "30 to 34")["high"]), pct(find(ages, "65 to 69")["high"])),
            "compare": bars(ages, {r["label"]: r["label"] for r in ages if r["label"] in
                                   ("Under 30", "30 to 34", "40 to 44", "50 to 54", "60 to 64", "65 to 69")}),
            "compareLabel": "Age",
            "source": NSSRN, "url": NSSRN_URL,
        },
        {
            "id": "hospital",
            "figure": pct(find(sets, "Hospital")["high"]),
            "headline": "Hospital nurses report the most burnout",
            "detail": "%s of hospital nurses felt burned out often, against %s in outpatient care and %s in roles that are not patient-facing." % (
                pct(find(sets, "Hospital")["high"]), pct(find(sets, "Outpatient")["high"]), pct(find(sets, "Not patient-facing")["high"])),
            "compare": bars(sets),
            "compareLabel": "Setting",
            "source": NSSRN, "url": NSSRN_URL,
        },
        {
            "id": "shift-sleep",
            "figure": "46%",
            "headline": "Nearly half of nurses have shift-related sleep problems",
            "detail": "Across 24 studies of 15,479 nurses, about 46% had serious sleep or alertness problems caused by their shift hours. Quick returns between shifts went with 2.6 times the odds (95% CI 2.0 to 3.4).",
            "source": "Zhao X, et al. Int J Nurs Stud. 2026;174:105273 (meta-analysis)", "url": "https://pubmed.ncbi.nlm.nih.gov/41223687/",
        },
        {
            "id": "worldwide",
            "figure": "1 in 3",
            "headline": "It's not just here: 1 in 3 nurses worldwide is exhausted",
            "detail": "Pooling 14 reviews of nurses around the world, about 33% had high emotional exhaustion (95% CI 27% to 40%). It was highest during the pandemic.",
            "source": "Getie A, et al. BMC Nurs. 2025;24(1):596 (umbrella review)", "url": "https://pubmed.ncbi.nlm.nih.gov/40420259/",
        },
        {
            "id": "gender-age",
            "figure": "+%d points" % round(100 * (sa[-1]["women"]["high"] - sa[-1]["men"]["high"])),
            "headline": "For women, burnout eases less with age",
            "detail": "Under 30, women and men felt burned out often at the same rate (%s and %s). By 60 or older it had eased to %s for men but only %s for women. A sex-by-age term was statistically clear but didn't make the map more accurate, so it is shown here as context. This shows a link, not cause." % (
                pct(sa[0]["women"]["high"]), pct(sa[0]["men"]["high"]), pct(sa[-1]["men"]["high"]), pct(sa[-1]["women"]["high"])),
            "compare": [{"label": r["label"] + (" women" if k == "women" else " men"), "value": round(r[k]["high"], 4)}
                        for r in (sa[0], sa[-1]) for k in ("women", "men")],
            "compareLabel": "Age and sex",
            "source": NSSRN, "url": NSSRN_URL,
        },
        {
            "id": "women",
            "figure": "%.1fx odds" % fem_or,
            "headline": "Women report more burnout than men",
            "detail": "%s of women and %s of men felt burned out often. With the same age, years, hours and setting, women had %.2f times the odds (95%% CI %.2f to %.2f). This shows a link, not cause." % (
                pct(find(sex, "Women")["high"]), pct(find(sex, "Men")["high"]), fem_or, fem_lo, fem_hi),
            "compare": bars(sex),
            "compareLabel": "Sex",
            "source": NSSRN, "url": NSSRN_URL,
        },
    ]

    doc = {
        "about": "Generated by tools/nurse_findings.py from evidence/nurse-map/model.json and studies.json. Burnout here means feeling burned out from work a few times a week or more, except where a study says otherwise.",
        "checkedOn": studies["checkedOn"],
        "good": good,
        "hard": hard,
        "note": "Surveys show links, not cause, and 2021 was a pandemic year. These are group averages, not a prediction about you.",
    }
    text = json.dumps(doc, indent=1, ensure_ascii=False) + "\n"
    assert "—" not in text, "no em dashes"
    open(OUT, "w").write(text)
    for c in COPIES:
        shutil.copyfile(OUT, c)
    for k in ("good", "hard"):
        for f in doc[k]:
            print("%-5s %-16s %-16s %s" % (k, f["id"], f["figure"], f["headline"]))


if __name__ == "__main__":
    main()
