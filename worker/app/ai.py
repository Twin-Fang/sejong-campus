import os

import anthropic
import httpx

EMBEDDING_DIMENSIONS = 768
CHAT_SYSTEM_PROMPT = (
    "너는 세종대학교 학생을 돕는 세종캠퍼스 도우미다. 한국어로 짧고 정확하게 답한다. "
    "참고 자료가 있으면 그 내용만 근거로 답하고, 자료에 없는 내용은 모른다고 말한다."
)


def embed(texts: list[str]) -> list[list[float]]:
    response = httpx.post(
        f"{os.environ['SUH_AI_BASE_URL'].rstrip('/')}/api/embed",
        # 기본 User-Agent는 서버 앞단에서 403으로 막힌다
        headers={"X-API-Key": os.environ["SUH_AI_API_KEY"], "User-Agent": "sejong-campus-worker"},
        json={"model": os.environ.get("EMBEDDING_MODEL", "embeddinggemma:latest"), "input": texts},
        timeout=60,
    )
    response.raise_for_status()
    embeddings = response.json()["embeddings"]
    if len(embeddings) != len(texts) or any(len(item) != EMBEDDING_DIMENSIONS for item in embeddings):
        raise ValueError("임베딩 응답의 개수나 차원이 요청과 다릅니다")
    return embeddings


def chat(question: str, documents: list[str]) -> str:
    references = "\n\n".join(f"<document>\n{document}\n</document>" for document in documents)
    response = anthropic.Anthropic(timeout=120).beta.messages.create(
        model=os.environ.get("CHAT_MODEL", "claude-opus-5-5"),
        max_tokens=16000,
        output_config={"effort": "low"},
        betas=["server-side-fallback-2026-07-01"],
        fallbacks="default",
        system=CHAT_SYSTEM_PROMPT,
        messages=[{"role": "user", "content": f"{references}\n\n{question}".strip()}],
    )
    if response.stop_reason == "refusal":
        return "이 질문에는 답변할 수 없습니다."
    return "".join(block.text for block in response.content if block.type == "text")
