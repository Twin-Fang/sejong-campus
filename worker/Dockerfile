FROM python:3.13-slim

WORKDIR /app

RUN pip install --no-cache-dir uv

COPY pyproject.toml uv.lock ./
# 켤 때마다 컴파일하면 배포의 상태 확인 시간 안에 켜지지 않는다
RUN uv sync --frozen --no-dev --compile-bytecode

COPY . .

EXPOSE 8000

CMD ["/app/.venv/bin/uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000", "--env-file", ".env"]
