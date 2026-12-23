"""학생이 고를 수 있는 장학 종류마다 '작년 날짜'의 정답률이 다른지 본다(탐색용).

종류 규칙은 결과를 보기 전에 정했다. 실행: <python> by_type.py
"""
import json
import re
from statistics import median

from recurring_notice import DATA, WITHIN, calls_only, error, series_of, write_csv

YEARS = range(2016, 2026)
TYPES = [("근로", r"근로"), ("국가·학자금", r"국가|학자금|한국장학재단"), ("외부 재단", r"재단|장학회")]
REST = "교내·기타"


def type_of(name):
    return next((label for label, pattern in TYPES if re.search(pattern, name)), REST)


def main():
    rows = [json.loads(line) for line in DATA.read_text(encoding="utf-8").splitlines() if line]
    errors = {label: [] for label in [*(t for t, _ in TYPES), REST]}
    names = {label: set() for label in errors}
    for name, v in series_of(calls_only(rows)).items():
        for year in YEARS:
            if year in v and year - 1 in v and any(y < year - 1 for y in v):
                errors[type_of(name)].append(error(v[year - 1].timetuple().tm_yday, v[year]))
                names[type_of(name)].add(name)
    everything = [x for e in errors.values() for x in e]
    table = [[label, len(names.get(label, ())) or sum(map(len, names.values())), len(e),
              sum(x <= WITHIN for x in e), round(sum(x <= WITHIN for x in e) / len(e), 3), median(e)]
             for label, e in [*errors.items(), ("모두", everything)] if e]
    write_csv("by-type-results.csv", ["종류", "반복 공지 수", "추정 건수", "14일 안 건수", "14일 안 비율", "오차 가운데값(일)"], table)
    for label, series, n, hit, share, mid in table:
        print(f"{label}: 공지 {series}개, {n}건 중 {hit}건 ({share:.0%}), 가운데값 {mid}일")


if __name__ == "__main__":
    assert type_of("국가근로장학") == "근로" and type_of("가나재단장학") == "외부 재단" and type_of("성적장학") == REST
    main()
