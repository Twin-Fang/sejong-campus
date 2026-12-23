"""AI DLP 벤치마크. worker 폴더에서 실행한다.

uv run --env-file .env python -m benchmark.dlp --set compare --model gemma4:e2b [--prompt v1] [--repeat 3] [--method ai]

개인정보는 모두 지어낸 값이다. 찾은 값을 글에서 가린 뒤 정답이 한 글자라도 남으면 놓친 것으로 센다.
"""

import argparse
import csv
import json
import time
from collections import defaultdict
from datetime import datetime
from pathlib import Path
from statistics import median

import httpx

from app import dlp
from app.ai import ai_server
from app.dlp import spans

FOLDER = Path(__file__).parent


def ask(client: httpx.Client, url: str, model: str, prompt: str, text: str) -> tuple[list[str], bool]:
    """찾은 값과, 정해진 형식으로 답했는지."""
    try:
        return [value for _, value in dlp.find_by_ai(client, url, model, prompt, text)], True
    except (ValueError, KeyError, TypeError):
        return [], False


def ask_again(*args) -> tuple[list[str], bool, int]:
    """서버가 답하지 않으면 한 번 더 묻는다. 그래도 없으면 답하지 못한 것으로 센다."""
    for timeouts in range(2):
        try:
            return *ask(*args), timeouts
        except httpx.ReadTimeout:
            continue
    return [], False, 2


def grade(case: dict, found: list[str]) -> dict:
    text = case["text"]
    hidden = {index for value in found for span in spans(text, value) for index in span}
    answers = [{i for span in spans(text, item["text"]) for i in span if text[i].isalnum()} for item in case["pii"]]
    everything = set().union(*answers)
    return {
        "pii": len(answers),
        "hit": sum(answer <= hidden for answer in answers),
        "found": len(found),
        "correct": sum(any(everything & set(span) for span in spans(text, value)) for value in found),
        "touched": bool(hidden),
    }


def ratio(part: int, whole: int) -> str:
    return f"{part}/{whole} ({part / whole:.1%})" if whole else "-"


def summarize(rows: list[dict]) -> dict:
    total = lambda key, items: sum(row[key] for row in items)
    clean = [row for row in rows if not row["pii"]]
    kinds, types, answers = defaultdict(list), defaultdict(list), defaultdict(set)
    for row in rows:
        kinds[row["kind"]].append(row)
        answers[row["id"]].add(row["answer"])
        if row["pii"] == 1:
            types[row["types"]].append(row)
    seconds = sorted(row["seconds"] for row in rows)
    return {
        "탐지율": ratio(total("hit", rows), total("pii", rows)),
        "정상 질문 통과율": ratio(sum(not row["touched"] for row in clean), len(clean)),
        "정밀도": ratio(total("correct", rows), total("found", rows)),
        "형식 오류": ratio(sum(not row["valid"] for row in rows), len(rows)),
        "응답 없음(120초)": total("timeouts", rows),
        "일관성": ratio(sum(len(values) == 1 for values in answers.values()), len(answers)),
        "시간 중앙값/95%(초)": f"{median(seconds):.2f}/{seconds[int(len(seconds) * 0.95)]:.2f}",
        "회차별 탐지율": [ratio(total("hit", r), total("pii", r)) for n in sorted({row["round"] for row in rows})
                     if (r := [row for row in rows if row["round"] == n])],
        "종류별": {kind: ratio(total("hit", items), total("pii", items)) for kind, items in kinds.items() if total("pii", items)},
        "항목별": {kind: ratio(total("hit", items), total("pii", items)) for kind, items in types.items()},
    }


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--set", required=True, choices=["compare", "dev", "test", "attack", "real"])
    parser.add_argument("--model", default="qwen3.5:9b-q4_K_M")
    parser.add_argument("--prompt", default="v1", help="dlp_prompts 폴더의 파일 이름")
    parser.add_argument("--repeat", type=int, default=1)
    parser.add_argument("--method", default="ai", choices=["ai", "rule", "both"])
    args = parser.parse_args()

    prompt = (FOLDER / "dlp_prompts" / f"{args.prompt}.txt").read_text(encoding="utf-8").strip()
    if args.set == "real":  # 답변 벤치마크의 실제 질문. 개인정보가 없다
        questions = json.loads((FOLDER / "cases.json").read_text(encoding="utf-8"))
        cases = [{"id": f"real-{c['no']}", "kind": "실제 질문", "text": c["question"], "pii": []} for c in questions]
    else:
        cases = [c for c in json.loads((FOLDER / "dlp_cases.json").read_text(encoding="utf-8")) if c["set"] == args.set]
    url, headers = ai_server({}, "/api/chat")
    name = f"{args.set}-{args.model.split('/')[-1].replace(':', '_')}-{args.prompt}-{args.method}"
    output = FOLDER / "results" / f"dlp-{datetime.now():%Y%m%d-%H%M%S}-{name}"
    output.parent.mkdir(exist_ok=True)
    rows = []
    # 도중에 멈춰도 잰 만큼 남도록 한 줄씩 바로 쓴다
    with httpx.Client(headers=headers, timeout=120) as client, Path(f"{output}.csv").open(
        "w", encoding="utf-8-sig", newline="", buffering=1
    ) as file:
        if args.method != "rule":
            ask_again(client, url, args.model, prompt, "안녕하세요")  # 모델을 올리는 시간은 재지 않는다
        for number in range(1, args.repeat + 1):
            for case in cases:
                started = time.perf_counter()
                found, valid, timeouts = [], True, 0
                if args.method != "rule":
                    found, valid, timeouts = ask_again(client, url, args.model, prompt, case["text"])
                if args.method != "ai":
                    found = found + [value for _, value in dlp.find_by_rule(case["text"])]
                rows.append({
                    "model": args.model, "prompt": args.prompt, "method": args.method, "round": number,
                    "id": case["id"], "kind": case["kind"], "types": "+".join(p["type"] for p in case["pii"]),
                    "text": case["text"], "answer": json.dumps(found, ensure_ascii=False), **grade(case, found),
                    "valid": valid, "timeouts": timeouts, "seconds": round(time.perf_counter() - started, 3),
                })
                if len(rows) == 1:
                    writer = csv.DictWriter(file, rows[0])
                    writer.writeheader()
                writer.writerow(rows[-1])

    summary = {"세트": args.set, "모델": args.model, "지침": args.prompt, "방식": args.method, **summarize(rows)}
    Path(f"{output}.json").write_text(json.dumps(summary, ensure_ascii=False, indent=1), encoding="utf-8")
    print(json.dumps(summary, ensure_ascii=False, indent=1), flush=True)


if __name__ == "__main__":
    main()
