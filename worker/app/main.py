import os
import secrets
from typing import Annotated

from fastapi import Depends, FastAPI, Header, HTTPException
from pydantic import BaseModel, Field

from app import ai
from app.crawler import lifespan

app = FastAPI(title="sejong-campus-worker", lifespan=lifespan)


# 공개 포트로 배포되므로 Spring만 호출하게 막는다 (Claude 비용 보호)
def require_api_key(x_api_key: Annotated[str, Header()]) -> None:
    if not secrets.compare_digest(x_api_key.encode(), os.environ["WORKER_API_KEY"].encode()):
        raise HTTPException(status_code=401, detail="인증이 필요합니다")


class EmbeddingRequest(BaseModel):
    texts: list[str] = Field(min_length=1)


class EmbeddingResponse(BaseModel):
    embeddings: list[list[float]]


class ChatRequest(BaseModel):
    question: str = Field(min_length=1)
    documents: list[str] = []


class ChatResponse(BaseModel):
    answer: str


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.post("/embeddings", dependencies=[Depends(require_api_key)])
def create_embeddings(request: EmbeddingRequest) -> EmbeddingResponse:
    return EmbeddingResponse(embeddings=ai.embed(request.texts))


@app.post("/chat", dependencies=[Depends(require_api_key)])
def create_chat(request: ChatRequest) -> ChatResponse:
    return ChatResponse(answer=ai.chat(request.question, request.documents))
