"""recurring-notice.md의 실험. 화면에는 개수와 숫자만 내고, 묶음 확인용 제목은 파일로만 남긴다.

실행: <scipy가 있는 python> recurring_notice.py
"""
import csv
import json
import re
import subprocess
from datetime import date
from itertools import combinations
from pathlib import Path
from statistics import median

WEB = Path(__file__).resolve().parents[2] / "web"
DATA = WEB / ".collect/scholarship-history.jsonl"
OUT = Path(__file__).resolve().parent
TARGET, ALPHA, WITHIN, MIN_N = 2026, 0.5, 14, 20
NOISE = r"학년도|년도|학기|상반기|하반기|추가|재공고|연장|안내|공고|모집|신청|선발|마감|변경"


def key(title):
    t = re.sub(r"\[[^\]]*\]|\([^)]*\)|【[^】]*】|\d+", "", title)
    return re.sub(r"[^가-힣A-Za-z]", "", re.sub(NOISE, "", t))


def series_of(rows):
    """{묶음: {해: 그해 첫 게시일}}. 한 해에 두 번 이상 올라오는 묶음은 상·하반기로 나눈다."""
    groups = {}
    for row in sorted(rows, key=lambda r: r["posted"]):
        k = key(row["title"])
        if len(k) >= 4:
            groups.setdefault(k, []).append(date.fromisoformat(row["posted"]))
    out = {}
    for k, days in groups.items():
        twice = len({d.year for d in days}) < len(days)
        for d in days:
            name = f"{k}|{'H1' if d.month <= 6 else 'H2'}" if twice else k
            out.setdefault(name, {}).setdefault(d.year, d)
    return out


def predict(history):
    """history: {해: 날짜}, 모두 TARGET보다 앞. 값은 1월 1일부터 센 날 수."""
    doy = {y: d.timetuple().tm_yday for y, d in history.items()}
    window = lambda n: median(v for y, v in doy.items() if y >= TARGET - n)
    smooth = None
    for y in sorted(doy):
        smooth = doy[y] if smooth is None else ALPHA * doy[y] + (1 - ALPHA) * smooth
    return {"최근 1년": window(1), "최근 3년": window(3), "최근 5년": window(5),
            "전체": median(doy.values()), "지수평활": smooth}


def error(guess, actual):
    gap = abs(guess - actual.timetuple().tm_yday)
    return min(gap, 365 - gap)


def holm(ps):
    order, worst, out = sorted(range(len(ps)), key=ps.__getitem__), 0.0, [0.0] * len(ps)
    for rank, i in enumerate(order):
        worst = max(worst, min(1.0, (len(ps) - rank) * ps[i]))
        out[i] = worst
    return out


def self_check():
    assert key("2026학년도 1학기 [학생처] 가나다 장학생 선발 안내") == "가나다장학생"
    s = series_of([{"title": "가나다장학", "posted": p} for p in ("2025-03-02", "2025-09-01", "2026-03-04")])
    assert sorted(s) == ["가나다장학|H1", "가나다장학|H2"]
    assert error(predict({2025: date(2025, 3, 2)})["최근 1년"], date(2026, 3, 9)) == 7
    assert error(1, date(2026, 12, 31)) == 1
    assert holm([0.01, 0.04, 0.03]) == [0.03, 0.06, 0.06]


def write_csv(name, header, rows):
    with (OUT / name).open("w", encoding="utf-8-sig", newline="") as f:  # 엑셀에서 한글이 깨지지 않게
        csv.writer(f).writerows([header, *rows])


def calls_only(rows):
    js = (f"const {{isCall}} = await import({json.dumps(str(WEB / 'lib/collect/parse.mjs'))});"
          "const rows = JSON.parse(require('fs').readFileSync(0, 'utf8'));"
          "process.stdout.write(JSON.stringify(rows.filter(r => isCall(r.title))));")
    out = subprocess.run(["node", "-e", f"(async () => {{ {js} }})()"], input=json.dumps(rows),
                         capture_output=True, text=True, check=True)
    return json.loads(out.stdout)


def main():
    from scipy.stats import friedmanchisquare, wilcoxon

    rows = [json.loads(line) for line in DATA.read_text(encoding="utf-8").splitlines() if line]
    calls = calls_only(rows)
    series = series_of(calls)
    DATA.with_name("series.jsonl").write_text("".join(
        json.dumps({"series": k, "posted": [d.isoformat() for d in v.values()]}, ensure_ascii=False) + "\n"
        for k, v in series.items()), encoding="utf-8")
    target = [v for v in series.values()
              if TARGET in v and TARGET - 1 in v and any(y < TARGET - 1 for y in v)]
    errors = {}
    for v in target:
        for name, guess in predict({y: d for y, d in v.items() if y < TARGET}).items():
            errors.setdefault(name, []).append(error(guess, v[TARGET]))

    print(f"글 {len(rows)} / 신청 글 {len(calls)} / 묶음 {len(series)} / 대상 {len(target)}")
    table = [[name, len(e), median(e), round(sum(x <= WITHIN for x in e) / len(e), 3)] for name, e in errors.items()]
    write_csv("recurring-results.csv", ["조건", "대상 수", "오차 가운데값(일)", f"{WITHIN}일 안에 맞힌 비율"], table)
    for name, _, mid, share in table:
        print(f"{name}: 오차 가운데값 {mid}일, {WITHIN}일 안 {share:.0%}")
    if len(target) < MIN_N:
        print(f"대상이 {MIN_N}개보다 적어 검정하지 않는다")
        return
    p = friedmanchisquare(*errors.values()).pvalue
    print(f"Friedman p={p:.4f}")
    if p >= 0.05:
        return
    pairs = list(combinations(errors, 2))
    raw = [1.0 if errors[a] == errors[b] else float(wilcoxon(errors[a], errors[b]).pvalue) for a, b in pairs]
    table = [[a, b, median(errors[a]) - median(errors[b]), round(adj, 4)] for (a, b), adj in zip(pairs, holm(raw))]
    write_csv("recurring-pairs.csv", ["조건 1", "조건 2", "가운데값 차(일)", "보정 p"], table)
    for a, b, diff, adj in table:
        print(f"{a} - {b}: 가운데값 차 {diff}일, 보정 p={adj:.4f}")


if __name__ == "__main__":
    self_check()
    main()
