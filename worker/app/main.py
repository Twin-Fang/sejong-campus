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


class QuestionEmbeddingRequest(BaseModel):
    question: str = Field(min_length=1)


class QuestionEmbeddingResponse(BaseModel):
    embedding: list[float]


class ChatRequest(BaseModel):
    question: str = Field(min_length=1)
    documents: list[str] = []


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/models", dependencies=[Depends(require_api_key)])
def get_models() -> dict[str, list[str]]:
    return {"models": ai.list_models()}


@app.post("/embeddings/question", dependencies=[Depends(require_api_key)])
def create_question_embedding(request: QuestionEmbeddingRequest) -> QuestionEmbeddingResponse:
    return QuestionEmbeddingResponse(embedding=ai.embed_question(request.question))


@app.post("/chat", dependencies=[Depends(require_api_key)])
def create_chat(request: ChatRequest) -> ai.Answer:
    return ai.chat(request.question, request.documents)
