"""학교 주변 가게를 공공데이터에서 골라 마이그레이션 파일로 만든다. 분기마다 새 자료로 한 번씩 돌린다.

자료: 소상공인시장진흥공단_상가(상권)정보 (이용허락범위 제한 없음)
https://www.data.go.kr/data/15083033/fileData.do 에서 로그인 없이 받은 zip을 그대로 쓴다.

python3 -I server/tool/make_shop_migration.py <받은 zip> server/src/main/resources/db/migration/V<새 번호>__load_shops_<연월>.sql
"""
import csv
import io
import math
import sys
import zipfile

SCHOOL = (37.5503, 127.0739)
# 건대입구역(약 1.2km)과 군자역(약 0.9km)까지 들어오는 반경
RADIUS = 1300
# 구역의 가운데. 여기에서 AREA_RADIUS보다 멀면 구역을 비워 둔다
AREAS = {"화양리": (37.5462, 127.0722), "건대": (37.5404, 127.0692), "군자": (37.5571, 127.0795)}
AREA_RADIUS = 700
# 학생이 찾아갈 가게가 아니거나 미성년 학생이 갈 수 없는 곳
SKIPPED = {"구내식당", "일반 유흥 주점", "무도 유흥 주점"}
CAFES = {"카페", "빵/도넛", "아이스크림/빙수", "떡/한과"}


def meters(a, b):
    return math.hypot((a[0] - b[0]) * 111_000, (a[1] - b[1]) * 88_200)


def read_seoul(path):
    with zipfile.ZipFile(path) as archive:
        for name in archive.namelist():
            if not name.endswith(".csv"):
                continue
            rows = csv.DictReader(io.TextIOWrapper(archive.open(name), "utf-8-sig", newline=""))
            first = next(rows)
            if first["시도명"] == "서울특별시":
                yield first
                yield from rows
                return
    raise SystemExit("서울 파일을 찾지 못했어요")


def kind_of(row):
    if row["상권업종중분류명"].strip() == "주점":
        return "BAR"
    return "CAFE" if row["상권업종소분류명"] in CAFES else "MEAL"


def to_shop(row):
    here = (float(row["위도"]), float(row["경도"]))
    if row["상권업종대분류명"] != "음식" or row["상권업종소분류명"] in SKIPPED or meters(here, SCHOOL) > RADIUS:
        return None
    name, branch = row["상호명"].strip(), row["지점명"].strip()
    if branch and not name.endswith(branch):
        name = f"{name} {branch}"
    address = (row["도로명주소"] or row["지번주소"]).removeprefix("서울특별시 ").strip()
    floor = row["층정보"].strip()
    if floor:
        address += ", 지하" if floor == "지" else f", {floor.replace('B', '지하 ')}층"
    area = min(AREAS, key=lambda it: meters(here, AREAS[it]))
    return (row["상가업소번호"], name[:60], kind_of(row), area if meters(here, AREAS[area]) <= AREA_RADIUS else None, address[:120],
            round(here[0], 6), round(here[1], 6))


def quote(value):
    if value is None:
        return "NULL"
    return str(value) if isinstance(value, float) else "'" + value.replace("'", "''") + "'"


def main(source, target):
    # 같은 가게가 두 번 적힌 줄은 하나만 쓴다
    shops = {(it[1], it[4]): it for it in map(to_shop, read_seoul(source)) if it}
    values = ",\n".join("(" + ", ".join(map(quote, it)) + ")" for it in sorted(shops.values()))
    with open(target, "w", encoding="utf-8") as file:
        file.write(f"""-- 소상공인시장진흥공단 상가(상권)정보에서 학교 가까이의 음식점, 카페, 술집만 골랐다. server/tool/make_shop_migration.py가 만든 파일이라 직접 고치지 않는다.
CREATE TEMP TABLE incoming_shop (source_id TEXT PRIMARY KEY, name TEXT, kind TEXT, area TEXT, address TEXT, latitude FLOAT8, longitude FLOAT8) ON COMMIT DROP;
INSERT INTO incoming_shop VALUES
{values};

-- 관리자나 단체가 고친 가게는 그대로 둔다
UPDATE shop s SET name = i.name, kind = i.kind, address = i.address, latitude = i.latitude, longitude = i.longitude, closed_at = NULL
FROM incoming_shop i WHERE i.source_id = s.source_id AND NOT s.edited;

INSERT INTO shop (source_id, name, kind, area_id, address, latitude, longitude)
SELECT i.source_id, i.name, i.kind, a.id, i.address, i.latitude, i.longitude FROM incoming_shop i LEFT JOIN shop_area a ON a.name = i.area
ON CONFLICT (source_id) DO NOTHING;

-- 새 자료에 없는 가게는 문을 닫은 것으로 본다. 학생이 쓴 글과 제휴가 있어 지우지 않는다
UPDATE shop SET closed_at = now() WHERE source_id IS NOT NULL AND NOT edited AND closed_at IS NULL
  AND source_id NOT IN (SELECT source_id FROM incoming_shop);
""")
    print(f"{len(shops)}곳")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
