"""가중치를 바꿔 보는 샌드박스. 값은 TUNE 해에서만 고르고, 고를 때 쓰지 않은 CHECK 해에서 확인한다.

각 해의 추정에는 그 전 해까지의 자료만 쓴다. 실행: <python> sandbox.py
"""
import json
from statistics import median

from recurring_notice import DATA, WITHIN, calls_only, error, series_of, write_csv

TUNE, CHECK = range(2016, 2023), range(2023, 2026)  # 2026은 첫 실험에서 이미 봤으므로 뺀다


def window(n):
    return lambda doy: median(doy[-n:])


def smooth(alpha):
    def guess(doy):
        s = doy[0]
        for v in doy[1:]:
            s = alpha * v + (1 - alpha) * s
        return s
    return guess


# n은 "올라온 해" 최근 n개다
CANDIDATES = {**{f"최근 {n}번": window(n) for n in (1, 2, 3, 5)}, "전체": median,
              **{f"지수평활 {a / 10}": smooth(a / 10) for a in range(1, 10)}}


def score(series, years):
    """첫 실험과 같은 대상(그해와 전해에 올라왔고 그 전에도 있음)을 해마다 모은다."""
    errors = {name: [] for name in CANDIDATES}
    for year in years:
        for v in series.values():
            if year in v and year - 1 in v and any(y < year - 1 for y in v):
                doy = [v[y].timetuple().tm_yday for y in sorted(v) if y < year]
                for name, f in CANDIDATES.items():
                    errors[name].append(error(f(doy), v[year]))
    return {name: (len(e), sum(x <= WITHIN for x in e) / len(e), median(e)) for name, e in errors.items()}


def main():
    rows = [json.loads(line) for line in DATA.read_text(encoding="utf-8").splitlines() if line]
    series = series_of(calls_only(rows))
    tune, check = score(series, TUNE), score(series, CHECK)
    best = max(tune, key=lambda k: (tune[k][1], -tune[k][2]))
    write_csv("sandbox-results.csv",
              ["방법", "고르기 대상", "고르기 14일 안", "고르기 가운데값", "확인 대상", "확인 14일 안", "확인 가운데값"],
              [[k, tune[k][0], round(tune[k][1], 3), tune[k][2], check[k][0], round(check[k][1], 3), check[k][2]]
               for k in CANDIDATES])
    for k in CANDIDATES:
        print(f"{k}: 고르기 {tune[k][1]:.0%} {tune[k][2]:.1f}일 (n={tune[k][0]}) | 확인 {check[k][1]:.0%} {check[k][2]:.1f}일 (n={check[k][0]})")
    print(f"고르기에서 뽑힌 방법: {best} → 확인 {check[best][1]:.0%}")


if __name__ == "__main__":
    assert window(1)([10, 20]) == 20 and window(3)([10]) == 10
    assert smooth(0.5)([10, 20]) == 15
    main()
