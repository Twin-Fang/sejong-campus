"""제목 묶기: 규칙(recurring_notice.key)과 BGE-M3 벡터를 사람이 표시한 제목 쌍으로 견준다.

pairs : 쌍 40개를 뽑아 web/.collect/pairs.csv에 쓴다. 사람이 '같음' 칸에 O 또는 X를 적는다.
score : 표시한 것을 읽어 유사도 구간마다 O의 비율을 내고, 미리 정한 규칙으로 기준값을 고른다.
화면에는 개수만 낸다. 제목은 이 컴퓨터를 벗어나지 않는다.

실행: <sentence-transformers가 있는 python> cluster_titles.py pairs|score
"""
import csv
import json
import random
import re
import sys

from recurring_notice import OUT, WEB, calls_only, key

COLLECT = WEB / ".collect"
BOARDS = ("scholarship", "exchange")
MODEL = "BAAI/bge-m3"
FLOORS = (0.95, 0.90, 0.85, 0.80)  # 규칙이 다르다고 한 쌍의 유사도 구간 아래 끝
PER_BAND, SPLIT, PASS = 4, 4, 7  # 게시판마다 구간당 4쌍과 규칙이 같다고 한 4쌍, 모두 40쌍 / 구간의 8개 중 7개가 O면 통과


def clean(title):
    """해와 학기만 지운다. 나머지 낱말은 벡터가 읽는다."""
    return " ".join(re.sub(r"\d+\s*(학년도|년도|학기|년)?|상반기|하반기", " ", title).split())


def band(sim):
    return next((f for f in FLOORS if sim >= f), None)


def choose(shares):
    """shares: {구간 아래 끝: O 개수}. 위에서부터 끊기지 않고 통과한 구간 가운데 가장 낮은 것."""
    floor = None
    for f in FLOORS:
        if shares.get(f, 0) < PASS:
            break
        floor = f
    return floor


def self_check():
    assert clean("2026학년도 1학기 가나다 장학") == clean("2025년 2학기 가나다 장학") == "가나다 장학"
    assert [band(s) for s in (0.97, 0.95, 0.91, 0.80, 0.79)] == [0.95, 0.95, 0.90, 0.80, None]
    assert choose({0.95: 8, 0.90: 7, 0.85: 6, 0.80: 8}) == 0.90
    assert choose({0.95: 6, 0.90: 8}) is None


def candidates(board, model):
    """한 게시판에서 (유사도, 구간 이름, 제목 A, 제목 B) 목록."""
    rows = [json.loads(line) for line in (COLLECT / f"{board}-history.jsonl").read_text(encoding="utf-8").splitlines() if line]
    titles = {}
    for row in calls_only(rows):
        if len(key(row["title"])) >= 4:
            titles.setdefault(clean(row["title"]), row["title"])
    texts, originals = list(titles), list(titles.values())
    keys = [key(t) for t in originals]
    vectors = model.encode(texts, normalize_embeddings=True, batch_size=64)
    sims = vectors @ vectors.T
    pools = {f: [] for f in (*FLOORS, "split")}
    for i in range(len(texts)):
        for j in range(i + 1, len(texts)):
            sim = float(sims[i, j])
            name = "split" if keys[i] == keys[j] else band(sim)
            if name is not None:
                pools[name].append((sim, originals[i], originals[j]))
    print(board, "다른 제목", len(texts), "/ 구간별 쌍", {str(k): len(v) for k, v in pools.items()})
    return pools


def sample(pool, n, used, rng):
    """한 제목은 한 번만 쓴다."""
    out = []
    for item in rng.sample(pool, len(pool)):
        if len(out) == n:
            break
        if not used & {item[1], item[2]}:
            used |= {item[1], item[2]}
            out.append(item)
    return out


def make_pairs():
    from sentence_transformers import SentenceTransformer

    path = COLLECT / "pairs.csv"
    if path.exists():
        sys.exit(f"{path}가 이미 있어요. 표시한 것이 지워지지 않게 멈춰요.")
    model, rng, picked, used = SentenceTransformer(MODEL), random.Random(1), [], set()
    for board in BOARDS:
        pools = candidates(board, model)
        for name in ("split", *FLOORS):
            picked += [(board, name, item, len(pools[name]))
                       for item in sample(pools[name], SPLIT if name == "split" else PER_BAND, used, rng)]
    rng.shuffle(picked)  # 표시하는 사람이 구간을 알 수 없게 섞는다
    with path.open("w", encoding="utf-8-sig", newline="") as f:
        csv.writer(f).writerows([["번호", "제목 A", "제목 B", "같음(O/X)"],
                                 *[[n, a, b, ""] for n, (_, _, (_, a, b), _) in enumerate(picked, 1)]])
    with (COLLECT / "pairs-key.csv").open("w", encoding="utf-8", newline="") as f:
        csv.writer(f).writerows([["번호", "게시판", "구간", "유사도", "구간 전체 쌍"],
                                 *[[n, b, name, round(item[0], 4), size]
                                   for n, (b, name, item, size) in enumerate(picked, 1)]])
    print("쌍", len(picked), "→", path)


def score():
    with (COLLECT / "pairs.csv").open(encoding="utf-8-sig", newline="") as f:
        marks = {row[0]: row[3].strip().upper() for row in list(csv.reader(f))[1:]}
    blank = sum(m not in ("O", "X") for m in marks.values())
    if blank:
        sys.exit(f"아직 O나 X가 아닌 칸이 {blank}개 있어요.")
    with (COLLECT / "pairs-key.csv").open(encoding="utf-8", newline="") as f:
        keys = list(csv.DictReader(f))
    counts = {}
    for row in keys:
        total, same = counts.get(row["구간"], (0, 0))
        counts[row["구간"]] = (total + 1, same + (marks[row["번호"]] == "O"))
    table = [[name, total, same, round(same / total, 3)] for name, (total, same) in counts.items()]
    with (OUT / "cluster-results.csv").open("w", encoding="utf-8-sig", newline="") as f:
        csv.writer(f).writerows([["구간", "쌍", "O", "O 비율"], *table])
    for row in table:
        print(*row)
    print("고른 기준값:", choose({float(k): s for k, (_, s) in counts.items() if k != "split"}))


if __name__ == "__main__":
    self_check()
    {"pairs": make_pairs, "score": score}[sys.argv[1]]()
