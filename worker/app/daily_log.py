"""로그를 연/월/일.log 파일로도 쌓는다. 질문을 받는 프로세스와 주기 작업 프로세스가 같은 파일에 이어 쓴다."""

import logging
import os
from datetime import datetime
from pathlib import Path


class DailyFileHandler(logging.Handler):
    def __init__(self, root: Path) -> None:
        super().__init__()
        self.root = root
        self.setFormatter(logging.Formatter("%(asctime)s %(levelname)s %(process)d %(name)s: %(message)s"))

    def emit(self, record: logging.LogRecord) -> None:
        try:
            path = self.root / f"{datetime.fromtimestamp(record.created):%Y/%m/%d}.log"
            path.parent.mkdir(parents=True, exist_ok=True)
            with path.open("a", encoding="utf-8") as file:
                file.write(self.format(record) + "\n")
        except Exception:
            self.handleError(record)


def setup() -> None:
    """LOG_DIR이 없으면 화면에만 남긴다."""
    logging.basicConfig(level=logging.INFO)
    if not (root := os.environ.get("LOG_DIR")):
        return
    handler = DailyFileHandler(Path(root))
    # uvicorn의 로그는 루트까지 올라오지 않는다
    for name in (None, "uvicorn", "uvicorn.access"):
        logging.getLogger(name).addHandler(handler)
