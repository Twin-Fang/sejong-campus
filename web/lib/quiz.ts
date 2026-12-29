import type { QuizDraft, QuizFinishReason, QuizKind, QuizQuestion, QuizReveal, QuizSummary } from "./api";
import { dayLabel } from "./when";

export const QUIZZES = "/quizzes", QUIZ_RESULTS = `${QUIZZES}/results`;
export const quizRoomPath = (id: string) => `${QUIZZES}/rooms/${id}`;
export const quizResultPath = (roomId: string, round: number) => `${QUIZ_RESULTS}/${roomId}/${round}`;

export const KINDS: { value: QuizKind; label: string }[] = [{ value: "OX", label: "O/X" }, { value: "CHOICE", label: "객관식" }, { value: "SHORT", label: "단답형" }];
export const kindName = (kind: QuizKind) => KINDS.find((it) => it.value === kind)!.label;
export const SECONDS = [10, 20, 30, 45, 60];
// 서버의 QuizRequest, QuizQuestion, QuizRoomSettings와 같다
export const TITLE_LENGTH = 40, TEXT_LENGTH = 200, CHOICE_LENGTH = 60, ANSWER_LENGTH = 30, EXPLANATION_LENGTH = 300, ROOM_NAME_LENGTH = 30, NICKNAME_LENGTH = 10;
export const MIN_CHOICES = 2, MAX_CHOICES = 4, MAX_ANSWERS = 10, MAX_QUESTIONS = 50;

export const blankQuestion = (kind: QuizKind = "CHOICE"): QuizQuestion => ({ kind, text: "", choices: ["", "", "", ""], answers: [], seconds: 20, imageId: null, explanation: "" });
/** 서버에 보낼 모양. 종류를 바꿔도 적던 보기가 남게 화면에서는 보기를 버리지 않는다 */
export const toBody = ({ title, questions }: QuizDraft): QuizDraft => ({ title, questions: questions.map((it) => (it.kind === "CHOICE" ? it : { ...it, choices: [] })) });

/** "어제 고쳤어요", "12월 29일에 방을 열었어요" */
export const didOn = (iso: string, did: string) => { const day = dayLabel(iso); return `${day}${day.endsWith("일") && /\d/.test(day) ? "에" : ""} ${did}`; };
export const aboutQuiz = ({ questionCount, lastOpenedAt, updatedAt }: QuizSummary) => `${questionCount}문제 · ${lastOpenedAt ? didOn(lastOpenedAt, "방을 열었어요") : didOn(updatedAt, "고쳤어요")}`;

/** 띄어쓰기와 대소문자를 빼고 견준다 */
export const plain = (text: string) => text.normalize("NFC").replace(/\s/g, "").toLowerCase();
/** 답을 글로. 객관식이면 "2번 이진 탐색" */
export const sayAnswer = ({ kind, choices }: Pick<QuizReveal, "kind" | "choices">, answer: string) => (kind === "CHOICE" ? `${answer}번 ${choices[Number(answer) - 1]}` : answer);
export const sayAnswers = (question: Pick<QuizReveal, "kind" | "choices" | "answers">) => question.answers.map((it) => sayAnswer(question, it)).join(", ");
export const secondsText = (millis: number) => `${(millis / 1000).toFixed(1)}초`;
/** 남은 시간: "2:41" */
export const waitText = (millis: number) => { const left = Math.max(0, Math.ceil(millis / 1000)); return `${Math.floor(left / 60)}:${String(left % 60).padStart(2, "0")}`; };
/** 중간에 마친 까닭. 끝까지 풀었으면 비어 있다 */
export const stoppedText = (reason: QuizFinishReason | null) => (reason === "HOST_LOST" ? "방장이 돌아오지 않아 퀴즈를 마쳤어요" : reason === "HOST_ENDED" ? "방장이 퀴즈를 마쳤어요" : "");
/** "3문제", 중간에 마쳤으면 "10문제 중 4문제까지" */
export const upTo = ({ completedCount, questionCount }: { completedCount: number; questionCount: number }) => (completedCount < questionCount ? `${questionCount}문제 중 ${completedCount}문제까지` : `${questionCount}문제`);
