"""공지 수집, 임베딩, 교수 정보와 학교 안내 갱신, 공지 분석, 개인정보를 가리는 모델 켜 두기. 질문이 밀리지 않게 질문을 받는 프로세스와 따로 돈다."""

import asyncio
import logging
import os
import sys

from app import daily_log, dlp
from app.analyzer import analyze_periodically
from app.crawler import crawl_periodically
from app.graduate import read_periodically
from app.indexer import index_periodically
from app.professors import refresh_periodically
from app.school_pages import refresh_pages_periodically

logger = logging.getLogger(__name__)
RESTART_SECONDS = 10


async def run() -> None:
    # 자동 수집은 설정이나 CRAWL_ENABLED로 켠다. 로컬은 python -m app.crawler로 필요한 만큼만 넣는다
    jobs = [crawl_periodically(), index_periodically(), refresh_periodically(), refresh_pages_periodically(), dlp.keep_warm()]
    # Claude 비용이 들어 따로 켠다
    if os.environ.get("ANALYSIS_ENABLED") == "true":
        jobs += [analyze_periodically(), read_periodically()]
    await asyncio.gather(*jobs)


async def supervise() -> None:
    """주기 작업을 별도 프로세스로 띄우고, 죽으면 다시 띄운다. 취소되면 함께 끝낸다."""
    while True:
        process = await asyncio.create_subprocess_exec(sys.executable, "-m", "app.jobs")
        try:
            code = await process.wait()
        except asyncio.CancelledError:
            process.terminate()
            await process.wait()
            raise
        logger.error("주기 작업이 끝나 다시 시작합니다: 종료 코드 %s", code)
        await asyncio.sleep(RESTART_SECONDS)


if __name__ == "__main__":
    daily_log.setup()
    os.nice(10)  # 질문 처리가 CPU를 먼저 쓴다
    asyncio.run(run())
