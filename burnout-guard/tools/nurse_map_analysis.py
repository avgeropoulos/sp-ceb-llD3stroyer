#!/usr/bin/env python3
"""Builds the research behind Shiftbloom's burnout map.

Two parts, both reproducible:

1. A survey-weighted logistic model fitted to the public-use file of the 2022
   National Sample Survey of Registered Nurses (NSSRN, US Health Resources and
   Services Administration). Outcome: felt burned out "a few times a week" or
   "every day" during 2021 (question CV_BURNT_2021). Predictors: sex, age,
   years since first RN licence, weekly hours worked (band midpoints), work setting and direct
   patient care. Standard errors use the survey's 80 successive-difference
   replicate weights (variance = 4/80 * sum of squared differences).

2. A DerSimonian-Laird random-effects meta-analysis of published odds ratios
   for factors the survey did not ask about (patients per nurse, shift length,
   breaks), from evidence/nurse-map/studies.json.

The output, evidence/nurse-map/model.json, is what the apps use (copied into
Sources/BurnoutGuardCore/Resources and android/core/src/main/resources).

    # download https://data.hrsa.gov/DataDownload/NSSRN/GeneralPUF22/2022_NSSRN_PUF_Stata_Package.zip
    pip install pandas statsmodels
    python3 tools/nurse_map_analysis.py path/to/nssrn_2022_puf.dta

Without a data path it re-runs only the meta-analysis and keeps the survey
part of an existing model.json. With --sex-age path/to/puf.dta it adds only the
sex-by-age table and interaction test to the existing survey part.
"""
import json
import math
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STUDIES = os.path.join(ROOT, "evidence", "nurse-map", "studies.json")
OUT = os.path.join(ROOT, "evidence", "nurse-map", "model.json")
COPIES = [
    os.path.join(ROOT, "Sources", "BurnoutGuardCore", "Resources", "nurse-map-model.json"),
    os.path.join(ROOT, "android", "core", "src", "main", "resources", "nurse-map-model.json"),
]
Z = 1.959963984540054

FEATURES = [
    "const", "female", "age10", "age10_sq", "years10",
    "hours_to40_10", "hours_over40_10",
    "hospital", "inpatient_other", "outpatient", "patient_care",
]
FREQ_LABELS = {2: "Never", 3: "A few times a year", 4: "A few times a month", 5: "A few times a week", 6: "Every day"}
AGE_GROUPS = {1: "Under 30", 2: "30 to 34", 3: "35 to 39", 4: "40 to 44", 5: "45 to 49", 6: "50 to 54",
              7: "55 to 59", 8: "60 to 64", 9: "65 to 69", 10: "70 to 74", 11: "75 or older"}
YEARS_GROUPS = {1: "0 to 5", 2: "6 to 10", 3: "11 to 20", 4: "21 to 30", 5: "31 or more"}
HOURS_MIDPOINT = {1: 5.0, 10: 15.0, 20: 25.0, 30: 35.0, 40: 40.0, 41: 45.0, 50: 55.0, 60: 65.0, 70: 75.0, 80: 80.0}
SETTINGS = {1: "Hospital", 2: "Other inpatient", 3: "Outpatient", 4: "Not patient-facing"}


# ---------------------------------------------------------------- meta-analysis

def study_log_or(s):
    """(log OR, standard error) for one study. Risk differences are converted at the study's average rate."""
    if "or" in s:
        lo, hi = math.log(s["lo"]), math.log(s["hi"])
        return math.log(s["or"]), (hi - lo) / (2 * Z)
    p0 = s["baselinePercent"] / 100

    def to_log_or(rd):
        p1 = p0 + rd / 100
        return math.log((p1 / (1 - p1)) / (p0 / (1 - p0)))

    y = to_log_or(s["riskDifference"])
    return y, (to_log_or(s["rdHi"]) - to_log_or(s["rdLo"])) / (2 * Z)


def dersimonian_laird(ys, ses):
    w = [1 / se ** 2 for se in ses]
    fixed = sum(wi * yi for wi, yi in zip(w, ys)) / sum(w)
    q = sum(wi * (yi - fixed) ** 2 for wi, yi in zip(w, ys))
    k = len(ys)
    c = sum(w) - sum(wi ** 2 for wi in w) / sum(w)
    tau2 = max(0.0, (q - (k - 1)) / c) if k > 1 else 0.0
    wr = [1 / (se ** 2 + tau2) for se in ses]
    pooled = sum(wi * yi for wi, yi in zip(wr, ys)) / sum(wr)
    se = math.sqrt(1 / sum(wr))
    i2 = max(0.0, (q - (k - 1)) / q) if k > 1 and q > 0 else 0.0
    return pooled, se, tau2, i2, q, [wi / sum(wr) for wi in wr]


def meta_analysis(studies):
    out = []
    for f in studies["factors"]:
        ys, ses = zip(*[study_log_or(s) for s in f["studies"]])
        pooled, se, tau2, i2, q, weights = dersimonian_laird(list(ys), list(ses))
        out.append({
            "id": f["id"], "label": f["label"], "unit": f["unit"], "k": len(ys),
            "logOR": pooled, "se": se,
            "or": math.exp(pooled), "lo": math.exp(pooled - Z * se), "hi": math.exp(pooled + Z * se),
            "tau2": tau2, "i2": i2, "q": q,
            "studies": [{
                "id": s["id"], "label": s["label"], "nurses": s.get("nurses"),
                "or": math.exp(y), "lo": math.exp(y - Z * e), "hi": math.exp(y + Z * e),
                "weight": wt, "outcome": s["outcome"], "where": s["where"],
                "citation": s["citation"], "url": s["url"],
            } for s, y, e, wt in zip(f["studies"], ys, ses, weights)],
        })
    return out


# ---------------------------------------------------------------- survey model

def survey_part(path):
    import numpy as np
    import pandas as pd
    import statsmodels.api as sm

    df = pd.read_stata(path, convert_categoricals=False)
    d = df[df.cv_burnt_2021.between(2, 6)].copy()
    d["high"] = (d.cv_burnt_2021 >= 5).astype(int)
    d["yrs"] = 2022 - d.ed_frn_yr_puf
    W = "rkrnwgta"

    def wmean(x, w):
        return float(np.average(x, weights=w))

    prevalence = []
    for year in (2019, 2020, 2021):
        col = "cv_burnt_%d" % year
        e = df[df[col].between(2, 6)]
        dist = {FREQ_LABELS[c]: wmean(e[col] == c, e[W]) for c in range(2, 7)}
        prevalence.append({"year": year, "n": int(len(e)), "high": wmean(e[col] >= 5, e[W]), "distribution": dist})

    def by(col, labels):
        rows = []
        for code, label in labels.items():
            g = d[d[col] == code]
            if len(g):
                rows.append({"label": label, "n": int(len(g)), "high": wmean(g.high, g[W])})
        return rows

    # The public file gives weekly hours in bands, coded by each band's lower bound.
    hours_bands = [((1, 10), "Under 20"), ((20,), "20 to 29"), ((30,), "30 to 39"), ((40,), "40"),
                   ((41,), "41 to 49"), ((50,), "50 to 59"), ((60, 70, 80), "60 or more")]
    by_hours = []
    for codes, label in hours_bands:
        g = d[d.pn_hrs_wrk_puf.isin(codes)]
        by_hours.append({"label": label, "n": int(len(g)), "high": wmean(g.high, g[W])})
    by_sex = [{"label": lab, "n": int((d.sex == c).sum()), "high": wmean(d.high[d.sex == c], d[W][d.sex == c])}
              for c, lab in ((2, "Women"), (1, "Men"))]

    m = d[d.pn_hrs_wrk_puf.notna() & d.pn_empset_comb_puf.notna()].copy()
    X = pd.DataFrame(index=m.index)
    X["const"] = 1.0
    X["female"] = (m.sex == 2).astype(float)
    a = (m.age_puf - 45) / 10
    X["age10"] = a
    X["age10_sq"] = a ** 2
    X["years10"] = (m.yrs.clip(0, 45) - 15) / 10
    # Band midpoints: 1-9 -> 5, 10-19 -> 15, ..., 40 -> 40, 41-49 -> 45, ..., 80 and above -> 80.
    h = m.pn_hrs_wrk_puf.map(HOURS_MIDPOINT)
    X["hours_to40_10"] = (h.clip(upper=40) - 36) / 10
    X["hours_over40_10"] = (h - 40).clip(lower=0) / 10
    X["hospital"] = (m.pn_empset_comb_puf == 1).astype(float)
    X["inpatient_other"] = (m.pn_empset_comb_puf == 2).astype(float)
    X["outpatient"] = (m.pn_empset_comb_puf == 3).astype(float)
    X["patient_care"] = (m.pn_patcare == 1).astype(float)
    X = X[FEATURES]
    y = m.high.values

    def fit(w):
        w = w / w.mean()
        return sm.GLM(y, X, family=sm.families.Binomial(), freq_weights=w).fit().params.values

    beta = fit(m[W].values)
    reps = np.array([fit(m["%s%d" % (W, r)].values) for r in range(1, 81)])
    se = np.sqrt(4 / 80 * ((reps - beta) ** 2).sum(0))

    lp = X.values @ beta
    p = 1 / (1 + np.exp(-lp))
    w = m[W].values

    def wauc(yy, pp, ww):
        o = np.argsort(pp)
        yy, ww = yy[o], ww[o]
        pos, neg = ww * yy, ww * (1 - yy)
        return float((pos * (np.cumsum(neg) - neg / 2)).sum() / (pos.sum() * neg.sum()))

    rng = np.random.default_rng(7)
    fold = rng.integers(0, 5, len(m))
    cv = []
    for k in range(5):
        tr = fold != k
        ww = w[tr] / w[tr].mean()
        bb = sm.GLM(y[tr], X[tr], family=sm.families.Binomial(), freq_weights=ww).fit().params.values
        cv.append(wauc(y[~tr], 1 / (1 + np.exp(-(X.values[~tr] @ bb))), w[~tr]))

    dec = pd.qcut(p, 10, labels=False)
    calibration = [{"decile": int(k + 1), "predicted": wmean(p[dec == k], w[dec == k]),
                    "observed": wmean(y[dec == k], w[dec == k])} for k in range(10)]

    order = np.argsort(p)
    cw = np.cumsum(w[order]) / w.sum()
    quantiles = [float(p[order][min(np.searchsorted(cw, q / 100), len(p) - 1)]) for q in range(0, 101)]

    return {
        "name": "2022 National Sample Survey of Registered Nurses, public-use file",
        "publisher": "US Health Resources and Services Administration (HRSA), National Center for Health Workforce Analysis",
        "url": "https://data.hrsa.gov/topics/health-workforce/nursing-workforce-survey-data",
        "outcome": "Felt burned out from work a few times a week or every day during 2021",
        "respondents": int(len(d)),
        "modelled": int(len(m)),
        "femaleShare": wmean(X.female, w),
        "prevalence": prevalence,
        "byAgeGroup": by("age_gp_puf", AGE_GROUPS),
        "byYearsInNursing": by("nh_yrsnurs", YEARS_GROUPS),
        "bySetting": by("pn_empset_comb_puf", SETTINGS),
        "byWeeklyHours": by_hours,
        "bySex": by_sex,
        "coefficients": {f: {"beta": float(b), "se": float(s)} for f, b, s in zip(FEATURES, beta, se)},
        "auc": wauc(y, p, w),
        "cvAuc": cv,
        "calibration": calibration,
        "quantiles": quantiles,
    }


SEX_AGE_BANDS = [("Under 30", 0, 30), ("30 to 39", 30, 40), ("40 to 49", 40, 50), ("50 to 59", 50, 60),
                 ("60 or older", 60, 200)]


def sex_age_part(path):
    """Burnout by sex within age bands, with 95% CIs from the replicate weights, and a test
    of whether a sex-by-age term belongs in the model (docs/NURSE-MAP.md section 13)."""
    import numpy as np
    import pandas as pd
    import statsmodels.api as sm

    df = pd.read_stata(path, convert_categoricals=False)
    d = df[df.cv_burnt_2021.between(2, 6)].copy()
    d["high"] = (d.cv_burnt_2021 >= 5).astype(int)
    d["yrs"] = 2022 - d.ed_frn_yr_puf
    W = "rkrnwgta"
    reps = ["%s%d" % (W, r) for r in range(1, 81)]

    def est(g):
        m = float(np.average(g.high, weights=g[W]))
        r = np.array([np.average(g.high, weights=g[c]) for c in reps])
        se = float(np.sqrt(4 / 80 * ((r - m) ** 2).sum()))
        return {"n": int(len(g)), "high": m, "lo": max(0.0, m - Z * se), "hi": min(1.0, m + Z * se)}

    rows = []
    for label, lo, hi in SEX_AGE_BANDS:
        band = d[(d.age_puf >= lo) & (d.age_puf < hi)]
        rows.append({"label": label, "minAge": lo, "maxAge": hi - 1 if hi < 200 else None,
                     "women": est(band[band.sex == 2]), "men": est(band[band.sex == 1]), "all": est(band)})

    # The interaction test, on the model's own sample and features (as in survey_part).
    m = d[d.pn_hrs_wrk_puf.notna() & d.pn_empset_comb_puf.notna()].copy()
    X = pd.DataFrame(index=m.index)
    X["const"] = 1.0
    X["female"] = (m.sex == 2).astype(float)
    a = (m.age_puf - 45) / 10
    X["age10"] = a
    X["age10_sq"] = a ** 2
    X["years10"] = (m.yrs.clip(0, 45) - 15) / 10
    h = m.pn_hrs_wrk_puf.map(HOURS_MIDPOINT)
    X["hours_to40_10"] = (h.clip(upper=40) - 36) / 10
    X["hours_over40_10"] = (h - 40).clip(lower=0) / 10
    X["hospital"] = (m.pn_empset_comb_puf == 1).astype(float)
    X["inpatient_other"] = (m.pn_empset_comb_puf == 2).astype(float)
    X["outpatient"] = (m.pn_empset_comb_puf == 3).astype(float)
    X["patient_care"] = (m.pn_patcare == 1).astype(float)
    X = X[FEATURES]
    Xi = X.copy()
    Xi["female_x_age10"] = X.female * X.age10
    y = m.high.values
    w = m[W].values

    def fit(XX, yy, ww):
        ww = ww / ww.mean()
        return sm.GLM(yy, XX, family=sm.families.Binomial(), freq_weights=ww).fit().params.values

    b = fit(Xi, y, w)
    rb = np.array([fit(Xi, y, m[c].values) for c in reps])
    se = float(np.sqrt(4 / 80 * ((rb[:, -1] - b[-1]) ** 2).sum()))

    def wauc(yy, pp, ww):
        o = np.argsort(pp)
        yy, ww = yy[o], ww[o]
        pos, neg = ww * yy, ww * (1 - yy)
        return float((pos * (np.cumsum(neg) - neg / 2)).sum() / (pos.sum() * neg.sum()))

    fold = np.random.default_rng(7).integers(0, 5, len(m))

    def cv(XX):
        pr = np.zeros(len(m))
        for k in range(5):
            tr = fold != k
            pr[~tr] = XX.values[~tr] @ fit(XX[tr], y[tr], w[tr])
        return wauc(y, pr, w)

    return rows, {"beta": float(b[-1]), "se": float(se), "z": float(b[-1] / se),
                  "cvAucWithout": cv(X), "cvAucWith": cv(Xi), "kept": False,
                  "note": "Significant but adds almost no accuracy, so the map's equation stays without it; the table is shown as context."}


def main():
    studies = json.load(open(STUDIES))
    if len(sys.argv) > 2 and sys.argv[1] == "--sex-age":
        # Add only the sex-by-age table and interaction test to the existing model.
        survey = json.load(open(OUT))["survey"]
        survey["bySexAge"], survey["sexAgeInteraction"] = sex_age_part(sys.argv[2])
    elif len(sys.argv) > 1:
        survey = survey_part(sys.argv[1])
        survey["bySexAge"], survey["sexAgeInteraction"] = sex_age_part(sys.argv[1])
    else:
        survey = json.load(open(OUT))["survey"]
    model = {
        "version": 1,
        "about": "Built by tools/nurse_map_analysis.py. See docs/NURSE-MAP.md.",
        "checkedOn": studies["checkedOn"],
        "survey": survey,
        "meta": meta_analysis(studies),
        "centering": studies["centering"],
        "interventions": studies["interventions"],
        "projection": studies["projection"],
    }
    text = json.dumps(model, indent=1, ensure_ascii=False) + "\n"
    for path in [OUT] + COPIES:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, "w").write(text)
    for f in model["meta"]:
        print("%-16s k=%d OR %.2f (%.2f to %.2f) I2=%.0f%%" % (f["id"], f["k"], f["or"], f["lo"], f["hi"], 100 * f["i2"]))
    print("AUC %.3f  CV %s" % (survey["auc"], ", ".join("%.3f" % a for a in survey["cvAuc"])))


if __name__ == "__main__":
    main()
