"""recurring-notice.md 14절. 벡터 합치기 기준값을 바꿔 가며 '날짜 폭 14일' 추천의 성적을 잰다.

실행: <sentence-transformers가 있는 python> cluster_sweep.py <게시판> [게시판 ...]
화면에는 개수와 숫자만 낸다. 제목은 이 컴퓨터를 벗어나지 않는다.
"""
import json
import sys
from collections import Counter

import recurring_notice as rn
from cluster_titles import COLLECT, FLOORS, MODEL, clean
from recommend_filter import examples, measure

FROZEN_CONFIG = ("흔들림", 14)
RULE = rn.key


def merged_names(keys, vectors, t):
    """{규칙 묶음: 대표 규칙 묶음}. vectors[i]는 keys[i] 제목의 벡터."""
    import numpy as np
    from sklearn.cluster import AgglomerativeClustering

    names = sorted(set(keys))
    index = np.array([names.index(k) for k in keys])
    centers = np.stack([vectors[index == i].mean(axis=0) for i in range(len(names))])
    labels = AgglomerativeClustering(n_clusters=None, metric="cosine", linkage="average",
                                     distance_threshold=1 - t).fit_predict(centers)
    size, out = Counter(keys), {}
    for label in set(labels):
        group = [n for n, l in zip(names, labels) if l == label]
        head = max(group, key=lambda n: size[n])
        out.update({n: head for n in group})
    return out


def run(board, model):
    path = COLLECT / f"{board}-history.jsonl"
    rows = [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines() if line]
    titles = [r["title"] for r in rn.calls_only(rows) if len(RULE(r["title"])) >= 4]
    keys = [RULE(t) for t in titles]
    vectors = model.encode([clean(t) for t in titles], normalize_embeddings=True, batch_size=64)
    out = []
    for t in (None, *FLOORS):
        names = {k: k for k in keys} if t is None else merged_names(keys, vectors, t)
        rn.key = lambda title: names.get(RULE(title), "")
        try:
            data = examples(path)
        finally:
            rn.key = RULE
        s = measure(FROZEN_CONFIG, data, None)
        out.append([board, t or "합치지 않음", len(set(names.values())), len(data), s["건수"], s["비율"], s["공지 수"]])
        print(*out[-1], flush=True)
    return out


if __name__ == "__main__":
    import numpy as np
    from sentence_transformers import SentenceTransformer

    toy = merged_names(["a", "a", "b", "c"], np.array([[1, 0], [1, 0], [0.99, 0.14], [0, 1]]), 0.95)
    assert toy == {"a": "a", "b": "a", "c": "c"}
    model = SentenceTransformer(MODEL)
    print("게시판 t 묶음 대상 추천건수 14일안비율 추천공지수")
    rows = [row for board in sys.argv[1:] for row in run(board, model)]
    rn.write_csv(f"sweep-{'-'.join(sys.argv[1:])}.csv",
                 ["게시판", "t", "묶음 수", "대상 건수", "추천 건수", "14일 안 비율", "추천 공지 수"], rows)
