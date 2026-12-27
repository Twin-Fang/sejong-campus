# /// script
# requires-python = ">=3.11"
# dependencies = ["mcp==2.3.0"]
# ///
"""번역 검수 MCP. 실제 일은 review.py가 하고 여기서는 Claude가 부를 수 있게 잇기만 한다.

저장소 폴더에서 한 번만 등록한다(uv 필요):
claude mcp add sejong-i18n -- uv run --script "$PWD/i18n/server.py"
"""

from collections.abc import Callable
from subprocess import TimeoutExpired
from typing import Literal

from mcp.server import MCPServer
from mcp.server.mcpserver.exceptions import ToolError

import review as reviewer

mcp = MCPServer("sejong-i18n")
Language = Literal["en", "ja", "zh"]


def run(work: Callable[..., str], *args) -> str:
    try:
        return work(*args)
    except (ValueError, RuntimeError, TimeoutExpired) as error:
        raise ToolError(str(error)) from error  # 까닭을 그대로 보여 줘야 다음에 할 일을 안다


@mcp.tool()
def check(name: str, language: Language | None = None) -> str:
    """번역의 빠진 변수, 남은 한글, 다른 숫자와 링크를 AI 없이 찾는다. name은 i18n/messages의 파일 이름(예: login)이다."""
    return run(reviewer.check_all, name, language)


@mcp.tool()
def review(name: str, language: Language | None = None) -> str:
    """번역을 한국어로 되돌려 원문과 뜻이 같은지, 자연스러운지 검수한다. 바뀐 문구만 다시 한다. 1분쯤 걸릴 수 있다."""
    return run(reviewer.review, name, language)


@mcp.tool()
def report(name: str, language: Language | None = None, show_all: bool = False) -> str:
    """검수 결과를 한국어로 보여 준다. 문제가 있는 것만 나오고, show_all이면 모두 나온다. 사용자에게 그대로 보여 준다."""
    return run(reviewer.report, name, language, show_all)


if __name__ == "__main__":
    mcp.run(transport="stdio")
