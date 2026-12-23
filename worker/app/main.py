import asyncio
import logging
import os
import secrets
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from typing import Annotated

from fastapi import Depends, FastAPI, Header, HTTPException, Request, Response
from fastapi.concurrency import run_in_threadpool
from pydantic import BaseModel, Field

from app import ai, dlp, images, jobs


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    logging.basicConfig(level=logging.INFO)
    supervisor = asyncio.create_task(jobs.supervise())
    yield
    supervisor.cancel()
    await asyncio.wait([supervisor])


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
    systemPrompt: str | None = None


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


@app.post("/images/profile", dependencies=[Depends(require_api_key)])
async def convert_profile_photo(request: Request) -> Response:
    try:
        photo = await run_in_threadpool(images.to_profile_photo, await request.body())
    except images.InvalidImageError as error:
        raise HTTPException(status_code=422, detail="사진으로 열 수 없는 파일입니다") from error
    return Response(photo, media_type="image/webp")


@app.post("/chat", dependencies=[Depends(require_api_key)])
def create_chat(request: ChatRequest) -> ai.Answer:
    answer = ai.chat(request.question, request.documents, request.systemPrompt)
    *texts, next_action = dlp.mask_answer([sentence.text for sentence in answer.sentences] + [answer.nextAction])
    return ai.Answer(
        found=answer.found,
        sentences=[
            ai.Sentence(text=text, sources=sentence.sources)
            for text, sentence in zip(texts, answer.sentences, strict=True)
        ],
        nextAction=next_action,
    )
