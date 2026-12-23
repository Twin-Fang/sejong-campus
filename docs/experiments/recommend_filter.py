"""recurring-notice.md 10절. fit은 장학에서 값을 정해 frozen.json에 얼리고, confirm은 국제교류에 한 번 돌린다.

실행: <scikit-learn이 있는 python> recommend_filter.py fit
      <python> recommend_filter.py confirm
"""
import json
import math
import sys
from statistics import median

from by_type import REST, TYPES, type_of
from recurring_notice import DATA, OUT, WITHIN, calls_only, error, series_of, write_csv

YEARS = range(2016, 2027)
FROZEN = OUT / "frozen.json"
RESULT = OUT / "confirm-results.csv"
PASS_RATE, PASS_SERIES, MIN_COVER = 0.8, 20, 0.3


def examples(path):
    rows = [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines() if line]
    out = []
    for name, v in series_of(calls_only(rows)).items():
        for year in YEARS:
            if year in v and year - 1 in v and any(y < year - 1 for y in v):
                doy = [v[y].timetuple().tm_yday for y in sorted(v) if y < year]
                kind = type_of(name)
                spread = max(doy[-3:]) - min(doy[-3:])
                x = [spread, abs(doy[-1] - doy[-2]), len(doy), *[int(kind == t) for t, _ in TYPES]]
                out.append({"series": name, "actual": v[year], "doy": doy, "spread": spread, "x": x})
    return out


def probability(model, x):
    z = model["intercept"] + sum(w * v for w, v in zip(model["coef"], x))
    return 1 / (1 + math.exp(-z))


def apply(config, ex, model):
    """추천하지 않으면 None, 추천하면 1년 중 며칠째인지."""
    kind, value = config
    doy = ex["doy"]
    if kind == "AR":
        usual = median(doy)
        return usual + value * (doy[-1] - usual)
    if kind == "흔들림" and ex["spread"] > value:
        return None
    if kind == "회귀" and probability(model, ex["x"]) < value:
        return None
    return doy[-1]


def measure(config, data, model):
    hits, series = [], set()
    for ex in data:
        guess = apply(config, ex, model)
        if guess is not None:
            hits.append(error(guess, ex["actual"]) <= WITHIN)
            series.add(ex["series"])
    return {"건수": len(hits), "비율": round(sum(hits) / len(hits), 3) if hits else 0.0, "공지 수": len(series)}


def choose(scores, total):
    good = [k for k, s in enumerate(scores) if s["비율"] >= PASS_RATE]
    if good:
        return max(good, key=lambda k: (scores[k]["건수"], scores[k]["비율"]))
    wide = [k for k, s in enumerate(scores) if s["건수"] >= MIN_COVER * total]
    return max(wide, key=lambda k: (scores[k]["비율"], scores[k]["건수"]))


CONFIGS = [("작년 날짜", None),
           *[("AR", p / 4) for p in range(-2, 5)],
           *[("흔들림", t) for t in (7, 10, 14, 21, 30, 45)],
           *[("회귀", t) for t in (0.6, 0.7, 0.8)]]
HEADER = ["방법", "값", "추천 건수", "14일 안 비율", "추천 공지 수"]


def table(configs, scores):
    return [[kind, value, s["건수"], s["비율"], s["공지 수"]] for (kind, value), s in zip(configs, scores)]


def fit():
    from sklearn.linear_model import LogisticRegression

    data = examples(DATA)
    hit = [error(ex["doy"][-1], ex["actual"]) <= WITHIN for ex in data]
    clf = LogisticRegression(max_iter=1000).fit([ex["x"] for ex in data], hit)
    model = {"intercept": float(clf.intercept_[0]), "coef": [float(w) for w in clf.coef_[0]]}
    scores = [measure(c, data, model) for c in CONFIGS]
    best = choose(scores, len(data))
    FROZEN.write_text(json.dumps({"model": model, "chosen": CONFIGS[best], "train_total": len(data)}, ensure_ascii=False, indent=1))
    write_csv("fit-results.csv", HEADER, table(CONFIGS, scores))
    for row in table(CONFIGS, scores):
        print(*row)
    print(f"대상 {len(data)}건, 뽑힌 것: {CONFIGS[best]}")


def confirm():
    if RESULT.exists():
        sys.exit("이미 확인했다. 확인은 한 번만 한다(10절).")
    frozen = json.loads(FROZEN.read_text())
    data = examples(DATA.with_name("exchange-history.jsonl"))
    scores = [measure(c, data, frozen["model"]) for c in CONFIGS]
    write_csv(RESULT.name, HEADER, table(CONFIGS, scores))
    kind, value = frozen["chosen"]
    s = scores[CONFIGS.index((kind, value))]
    print(f"국제교류 대상 {len(data)}건")
    for row in table(CONFIGS, scores):
        print(*row)
    passed = s["비율"] >= PASS_RATE and s["공지 수"] >= PASS_SERIES
    print(f"뽑힌 것 {kind} {value}: {s['비율']:.1%}, 공지 {s['공지 수']}개 → {'합격' if passed else '불합격'}")


if __name__ == "__main__":
    assert apply(("AR", 1.0), {"doy": [10, 20, 60]}, None) == 60 and apply(("AR", 0.0), {"doy": [10, 20, 60]}, None) == 20
    assert apply(("흔들림", 7), {"doy": [10, 20], "spread": 10}, None) is None
    assert choose([{"비율": 0.9, "건수": 5}, {"비율": 0.81, "건수": 9}, {"비율": 0.7, "건수": 20}], 20) == 1
    {"fit": fit, "confirm": confirm}[sys.argv[1]]()
