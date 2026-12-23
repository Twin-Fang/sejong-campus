import asyncio
import logging
import os
import secrets
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from typing import Annotated

from fastapi import Depends, FastAPI, Header, HTTPException
from pydantic import BaseModel, Field

from app import ai, dlp
from app.analyzer import analyze_periodically
from app.crawler import crawl_periodically
from app.indexer import index_periodically
from app.professors import refresh_periodically


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    # 자동 수집은 설정이나 CRAWL_ENABLED로 켠다. 로컬은 python -m app.crawler로 필요한 만큼만 넣는다
    logging.basicConfig(level=logging.INFO)
    tasks = [
        asyncio.create_task(crawl_periodically()),
        asyncio.create_task(index_periodically()),
        asyncio.create_task(refresh_periodically()),
    ]
    # Claude 비용이 들어 따로 켠다
    if os.environ.get("ANALYSIS_ENABLED") == "true":
        tasks.append(asyncio.create_task(analyze_periodically()))
    yield
    for task in tasks:
        task.cancel()


app = FastAPI(title="sejong-campus-worker", lifespan=lifespan)


# 공개 포트로 배포되므로 Spring만 호출하게 막는다 (Claude 비용 보호)
def require_api_key(x_api_key: Annotated[str, Header()]) -> None:
    if not secrets.compare_digest(x_api_key.encode(), os.environ["WORKER_API_KEY"].encode()):
        raise HTTPException(status_code=401, detail="인증이 필요합니다")


class QuestionRequest(BaseModel):
    question: str = Field(min_length=1)


class QuestionEmbeddingResponse(BaseModel):
    embedding: list[float]


class MaskedQuestionResponse(BaseModel):
    question: str


class PickRequest(BaseModel):
    kind: str
    major: str
    careerGoal: str
    documents: list[str] = Field(min_length=1)


class PlanRequest(BaseModel):
    document: str = Field(min_length=1)


class ChatRequest(BaseModel):
    question: str = Field(min_length=1)
    documents: list[str] = []


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/models", dependencies=[Depends(require_api_key)])
def get_models() -> dict[str, list[str]]:
    return {"models": ai.list_models()}


@app.post("/questions/mask", dependencies=[Depends(require_api_key)])
def mask_question(request: QuestionRequest) -> MaskedQuestionResponse:
    return MaskedQuestionResponse(question=dlp.mask(request.question))


@app.post("/embeddings/question", dependencies=[Depends(require_api_key)])
def create_question_embedding(request: QuestionRequest) -> QuestionEmbeddingResponse:
    return QuestionEmbeddingResponse(embedding=ai.embed_question(request.question))


@app.post("/questions/condition", dependencies=[Depends(require_api_key)])
def read_question_condition(request: QuestionRequest) -> ai.NoticeCondition:
    return ai.read_condition(request.question)


@app.post("/recommendations", dependencies=[Depends(require_api_key)])
def pick_postings(request: PickRequest) -> ai.Picks:
    return ai.pick_postings(request.kind, request.major, dlp.mask(request.careerGoal), request.documents)


@app.post("/graduation-plans", dependencies=[Depends(require_api_key)])
def plan_graduation(request: PlanRequest) -> ai.GraduationPlan:
    return ai.plan_graduation(request.document)


@app.post("/chat", dependencies=[Depends(require_api_key)])
def create_chat(request: ChatRequest) -> ai.Answer:
    answer = ai.chat(request.question, request.documents)
    *texts, next_action = dlp.mask_answer([sentence.text for sentence in answer.sentences] + [answer.nextAction])
    return ai.Answer(
        found=answer.found,
        sentences=[
            ai.Sentence(text=text, sources=sentence.sources)
            for text, sentence in zip(texts, answer.sentences, strict=True)
        ],
        nextAction=next_action,
    )
