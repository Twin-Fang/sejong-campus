"""저장된 공지를 잘라 임베딩하고 Spring에 넘긴다. 한 번만 실행: python -m app.indexer"""

import asyncio
import logging
import os

import httpx

from app import ai

logger = logging.getLogger(__name__)

CHUNK_SIZE = 800
CHUNK_OVERLAP = 100
INDEX_INTERVAL_SECONDS = 60
TIMEOUT_SECONDS = 30


def split(title: str, content: str) -> list[str]:
    # 이미지로만 된 공지는 본문이 없어 제목으로라도 찾게 한다
    text = content.strip() or title
    step = CHUNK_SIZE - CHUNK_OVERLAP
    return [text[start : start + CHUNK_SIZE] for start in range(0, max(len(text) - CHUNK_OVERLAP, 1), step)]


async def index_notice(spring: httpx.AsyncClient, notice: dict) -> None:
    chunks = [chunk for chunk in split(notice["title"], notice["content"]) if chunk.strip()]
    embeddings = await asyncio.to_thread(ai.embed_document, notice["title"], chunks)
    body = [{"content": chunk, "embedding": embedding} for chunk, embedding in zip(chunks, embeddings, strict=True)]
    (await spring.put(f"/api/internal/notices/{notice['id']}/chunks", json=body)).raise_for_status()


async def index() -> None:
    async with httpx.AsyncClient(
        base_url=os.environ["SPRING_BASE_URL"],
        headers={"X-API-Key": os.environ["WORKER_API_KEY"]},
        timeout=TIMEOUT_SECONDS,
    ) as spring:
        while True:
            response = await spring.get("/api/internal/notices/unembedded")
            response.raise_for_status()
            indexed_count = 0
            for notice in response.json():
                try:
                    await index_notice(spring, notice)
                    indexed_count += 1
                except Exception:
                    logger.exception("공지 임베딩 실패: %s", notice["id"])
            # 남은 공지가 없거나 모두 실패했으면 다음 주기로 넘긴다
            if indexed_count == 0:
                return
            logger.info("공지 임베딩 %d건 저장", indexed_count)


async def index_periodically() -> None:
    while True:
        try:
            await index()
        except Exception:
            logger.exception("공지 임베딩 실패")
        await asyncio.sleep(INDEX_INTERVAL_SECONDS)


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    asyncio.run(index())
