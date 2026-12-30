import { changeClubSave, getNotificationSettings, type ClubApplicationStatus, type ClubApplyType, type ClubDivision, type ClubEvent, type ClubEventInput, type ClubEventStatus, type ClubGrade, type ClubInvite, type ClubJoinRequests, type ClubKind, type ClubMemberAdded, type ClubPayment, type ClubPoll, type ClubPollInput, type ClubPost, type ClubPostInput, type ClubPostType, type ClubRecruit, type ClubRoster, type ClubRosterEntry, type ClubSummary, type ClubTask, type RecruitApplication, type RecruitApplications, type RecruitDecision, type RecruitPeriod, type RecruitProcess, type RecruitQuestion, type RecruitQuestionInput, type RecruitQuestionKind } from "./api";
import { dayText } from "./meet";
import { daysLeft, leftLabel, md } from "./notice";
import { clock, seoulDate, seoulTime } from "./when";

export const DIVISIONS: { value: ClubDivision; label: string }[] = [
  { value: "PERFORMANCE", label: "공연" }, { value: "CULTURE", label: "문화" }, { value: "VOLUNTEER", label: "봉사" },
  { value: "RELIGION", label: "종교" }, { value: "SPORTS", label: "체육" }, { value: "ACADEMIC", label: "학술" },
];
export const KINDS: { value: ClubKind; label: string }[] = [
  { value: "CENTRAL", label: "중앙동아리" }, { value: "CERTIFIED", label: "정인준" }, { value: "PROVISIONAL", label: "가인준" }, { value: "SMALL_GROUP", label: "소모임" },
];
export const divisionLabel = (division: ClubDivision) => DIVISIONS.find((it) => it.value === division)!.label;
export const kindLabel = (kind: ClubKind) => KINDS.find((it) => it.value === kind)!.label;
export const APPLICATION_LABELS: Record<ClubApplicationStatus, string> = { PENDING: "확인하고 있어요", APPROVED: "승인했어요", REJECTED: "돌려보냈어요" };

export const GRADES: ClubGrade[] = ["PRESIDENT", "VICE_PRESIDENT", "STAFF"];
export const GRADE_LABELS: Record<ClubGrade, string> = { PRESIDENT: "회장", VICE_PRESIDENT: "부회장", STAFF: "운영진" };
export const GRADE_ABOUT: Record<ClubGrade, string> = { PRESIDENT: "모든 일을 할 수 있어요", VICE_PRESIDENT: "운영진을 정하고 뺄 수 있어요", STAFF: "명부, 공지, 행사, 투표, 지원서를 관리해요" };
export const TRACKS = ["인문사회계열", "경상호텔관광계열", "자연생명계열", "IT계열", "공과계열", "예체능계열"];
export const EVENT_STATUS_LABELS: Record<ClubEventStatus, string> = { HOST: "여는 동아리예요", PENDING: "답을 기다리고 있어요", ACCEPTED: "함께해요", DECLINED: "함께하지 않아요" };
export const APPLY_TYPES: { value: ClubApplyType; label: string; about: string }[] = [
  { value: "IN_APP", label: "세종캠퍼스로 받기", about: "질문을 만들고 지원서와 결과를 여기에서 관리해요" }, { value: "LINK", label: "바깥 링크로 받기", about: "구글 폼 같은 주소로 보내요" }, { value: "TEXT", label: "글에 적은 방법으로 받기", about: "찾아올 곳이나 연락할 채널을 적어요" },
];
export const QUESTION_KINDS: { value: RecruitQuestionKind; label: string }[] = [
  { value: "SHORT_TEXT", label: "짧은 글" }, { value: "LONG_TEXT", label: "긴 글" }, { value: "SINGLE_CHOICE", label: "하나 고르기" }, { value: "MULTIPLE_CHOICE", label: "여러 개 고르기" },
];
/** 행사의 참석 신청서에서는 사진도 받는다 */
export const EVENT_QUESTION_KINDS = [...QUESTION_KINDS, { value: "PHOTO" as const, label: "사진 올리기" }];
export const isChoice = (kind: RecruitQuestionKind) => kind === "SINGLE_CHOICE" || kind === "MULTIPLE_CHOICE";
export const DECISION_LABELS: Record<RecruitDecision, string> = { ACCEPTED: "합격", REJECTED: "불합격" };
/** 지원한 학생에게 보이는 결과 */
export const resultLabel = (result: RecruitDecision | null) => (result ? { ACCEPTED: "합격했어요", REJECTED: "아쉽지만 함께하지 못해요" }[result] : "확인하고 있어요");

const dayClock = (iso: string) => `${dayText(seoulDate(iso))} ${clock(iso)}`;
/** "1월 4일 (월) 18:30 ~ 20:00" */
export const eventTime = ({ startsAt, endsAt }: Pick<ClubEvent, "startsAt" | "endsAt">) =>
  `${dayClock(startsAt)}${endsAt ? ` ~ ${seoulDate(endsAt) === seoulDate(startsAt) ? clock(endsAt) : dayClock(endsAt)}` : ""}`;
const applicationState = (payment: ClubPayment | null) => ({
  UNPAID: { label: "참가비를 보내 주세요", todo: true }, AGAIN: { label: "송금 캡처를 다시 올려 주세요", todo: true }, WAITING: { label: "신청했어요 · 참가비 확인 전" }, PAID: { label: "신청했어요 · 참가비를 냈어요" }, NONE: { label: "신청했어요" },
}[payment?.status ?? "NONE"]);
/** 목록에서 행사의 지금 상태. todo면 내가 답할 일이 남았다 */
export function eventState(event: ClubEvent): { label: string; todo?: boolean } {
  if (event.canceled) return { label: "취소한 행사예요" };
  if (event.status === "PENDING") return { label: "함께할지 알려 주세요", todo: true };
  if (event.form && event.myApplication?.submittedAt) return applicationState(event.myApplication.payment);
  if (event.answerOpen && event.myAttending === null) return { label: event.form ? "참석 신청서를 써 주세요" : "참석하는지 알려 주세요", todo: true };
  return { label: event.myAttending === null ? "" : event.myAttending ? "참석해요" : "참석하지 않아요" };
}
export const pollEnd = ({ closed, closesAt }: Pick<ClubPoll, "closed" | "closesAt">) => (closed ? "마감됐어요" : closesAt ? `${dayClock(closesAt)}까지` : "마감이 따로 없어요");
export const pollWaits = (poll: ClubPoll) => !poll.closed && !poll.options.some((it) => it.mine);
/** 할 일 한 줄의 글과 주소 */
export function taskRow(clubId: string, { type, id, title }: ClubTask): { title: string; about: string; href: string } {
  const base = `/clubs/${clubId}`;
  if (type === "ROSTER_CONFIRM") return { title: "내 명부 정보", about: "맞는지 확인해 주세요", href: `${base}/roster/me` };
  if (type === "GUIDE") return { title: title!, about: "세종캠퍼스에서 새 안내를 보냈어요", href: `${base}/manage/guides/${id}` };
  if (type === "POLL_ANSWER") return { title: title!, about: "투표에 답해 주세요", href: `${base}/polls/${id}` };
  return { title: title!, about: type === "EVENT_INVITATION" ? "함께 여는 행사에 초대받았어요" : "참석하는지 알려 주세요", href: `${base}/events/${id}` };
}
/** 날짜와 시간 입력칸의 값을 서버에 보낼 시각으로 바꾼다. 고치지 않았으면 저장된 시각 그대로 보낸다 */
export const fromInput = (value: string, old?: string | null) => (!value ? null : old && value === seoulTime(old) ? old : new Date(`${value}:00+09:00`).toISOString());
const inputOf = (iso?: string | null) => (iso ? seoulTime(iso) : "");

/** 참석을 받는 방법. 묻기만 하거나, 신청서로 받거나, 묻지 않는다 */
export type EventMode = "ASK" | "FORM" | "NONE";
export const EVENT_MODES: { value: EventMode; label: string; about: string }[] = [
  { value: "ASK", label: "참석하는지만 묻기", about: "참석할게요, 참석하지 않아요로 답해요" }, { value: "FORM", label: "신청서로 받기", about: "질문을 만들고 참가비도 받을 수 있어요" }, { value: "NONE", label: "묻지 않기", about: "행사만 알려요" },
];
/** 질문의 보기는 고르는 질문이 아니어도 남겨 두었다가 보낼 때 뺀다 */
export const toQuestionInputs = (questions: RecruitQuestion[]) => questions.map(({ content, kind, options, required }): RecruitQuestionInput => ({ content, kind, options: options.length ? options : ["", ""], required }));
const cleanQuestions = (questions: RecruitQuestionInput[]) => questions.map((it) => ({ ...it, content: it.content.trim(), options: isChoice(it.kind) ? it.options.map((option) => option.trim()) : [] }));

export function eventFields(old?: ClubEvent) {
  const fee = old?.form?.fee;
  return {
    name: old?.name ?? "", place: old?.place ?? "", startsAt: inputOf(old?.startsAt), endsAt: inputOf(old?.endsAt), description: old?.description ?? "", answerUntil: inputOf(old?.answerUntil),
    mode: (!old ? "ASK" : old.form ? "FORM" : old.answerable ? "ASK" : "NONE") as EventMode, questions: toQuestionInputs(old?.form?.questions ?? []),
    paid: !!fee, amount: fee ? String(fee.amount) : "", bank: fee?.bank ?? "", accountNumber: fee?.accountNumber ?? "", accountHolder: fee?.accountHolder ?? "", feeUntil: inputOf(fee?.until), receipt: fee?.receipt ?? true,
  };
}
export type EventFields = ReturnType<typeof eventFields>;
const MAX_FEE = 1_000_000;
/** ready는 행사 칸, questionsReady는 질문, feeReady는 참가비를 모두 채웠는지다 */
export function checkEvent({ name, startsAt, endsAt, mode, answerUntil, questions, paid, amount, bank, accountNumber, accountHolder, feeUntil }: EventFields) {
  const badEnd = !!startsAt && !!endsAt && endsAt <= startsAt, badUntil = mode !== "NONE" && !!startsAt && !!answerUntil && answerUntil > startsAt;
  const badAccount = !/^[\d -]*$/.test(accountNumber), badAmount = Number(amount) > MAX_FEE;
  const feeReady = paid ? Number(amount) > 0 && !badAmount && !!bank.trim() && !!accountNumber.trim() && !badAccount && !!accountHolder.trim() && !!feeUntil : questions.length > 0;
  return { badEnd, badUntil, badAccount, badAmount, ready: !!name.trim() && !!startsAt && !badEnd && !badUntil, questionsReady: areQuestionsReady(questions), feeReady };
}
export const toEventInput = ({ name, place, startsAt, endsAt, description, mode, answerUntil, ...form }: EventFields, old?: ClubEvent): ClubEventInput => ({
  name: name.trim(), place: place.trim() || null, startsAt: fromInput(startsAt, old?.startsAt)!, endsAt: fromInput(endsAt, old?.endsAt), description: description.trim() || null,
  answerable: mode !== "NONE", answerUntil: mode === "NONE" ? null : fromInput(answerUntil, old?.answerUntil),
  form: mode !== "FORM" ? null : {
    questions: cleanQuestions(form.questions),
    fee: form.paid ? { amount: Number(form.amount), bank: form.bank.trim(), accountNumber: form.accountNumber.trim(), accountHolder: form.accountHolder.trim(), until: fromInput(form.feeUntil, old?.form?.fee?.until)!, receipt: form.receipt } : null,
  },
});

/** 보기를 모두 채웠고 서로 다른지 */
export const areOptionsReady = (options: string[]) => options.every((it) => it.trim()) && new Set(options.map((it) => it.trim())).size === options.length;
export const pollFields = (old?: ClubPoll) => ({ question: old?.question ?? "", options: old?.options.map((it) => it.content) ?? ["", ""], multiple: old?.multiple ?? false, anonymous: old?.anonymous ?? false, closesAt: inputOf(old?.closesAt) });
export const toPollInput = ({ question, options, closesAt, ...rest }: ReturnType<typeof pollFields>, old?: ClubPoll): ClubPollInput => ({ ...rest, question: question.trim(), options: options.map((it) => it.trim()), closesAt: fromInput(closesAt, old?.closesAt) });

export const EMPTY_QUESTION: RecruitQuestionInput = { content: "", kind: "SHORT_TEXT", options: ["", ""], required: true };
const areQuestionsReady = (questions: RecruitQuestionInput[]) => questions.every((it) => it.content.trim() && (!isChoice(it.kind) || areOptionsReady(it.options)));
/** 모집 글과 소식의 입력칸. 질문의 보기는 고르는 질문이 아니어도 남겨 두었다가 보낼 때 뺀다 */
export function postFields(type: ClubPostType, old?: ClubPost) {
  const recruit = type === "RECRUIT";
  return {
    title: old?.title ?? "", content: old?.content ?? "", startsOn: old?.startsOn ?? (recruit ? seoulToday() : ""), startsTime: old?.startsTime ?? "00:00", endsOn: old?.endsOn ?? "", endsTime: old?.endsTime ?? "23:59", always: recruit && !!old && !old.endsOn, target: old?.target ?? "",
    applyType: old?.applyType ?? "IN_APP", applyMethod: old?.applyType === "IN_APP" ? "" : old?.applyMethod ?? "", linkUrl: old?.linkUrl ?? "", image: old?.image ?? null,
    questions: toQuestionInputs(old?.questions ?? []), recruitProcess: old?.recruitProcess ?? ("DOCUMENT" as RecruitProcess),
  };
}
type PostFields = ReturnType<typeof postFields>;
const linkOf = (type: ClubPostType, { applyType, linkUrl }: PostFields) => (type === "NEWS" || applyType === "LINK" ? linkUrl.trim() : "");
export function checkPost(type: ClubPostType, input: PostFields) {
  const { title, content, startsOn, startsTime, endsOn, endsTime, always, applyType, applyMethod, questions } = input, link = linkOf(type, input), last = always ? "" : endsOn;
  const badUrl = !!link && !link.startsWith("https://"), badDates = !!startsOn && !!last && (type === "RECRUIT" ? `${last}T${endsTime}` <= `${startsOn}T${startsTime}` : last < startsOn);
  const applicable = applyType === "IN_APP" ? areQuestionsReady(questions) : applyType === "LINK" ? !!link : !!applyMethod.trim();
  const filled = type === "RECRUIT" ? !!startsOn && !!startsTime && (always || (!!last && !!endsTime)) && applicable : !!content.trim();
  return { badUrl, badDates, ready: !!title.trim() && filled && !badUrl && !badDates };
}
export function toPostInput(type: ClubPostType, input: PostFields): ClubPostInput {
  const { title, content, startsOn, startsTime, endsOn, endsTime, always, target, applyType, applyMethod, image, questions } = input, recruit = type === "RECRUIT", inApp = recruit && applyType === "IN_APP";
  return {
    type, title: title.trim(), content: content.trim(), startsOn: startsOn || null, endsOn: (!always && endsOn) || null, startsTime: recruit ? startsTime : null, endsTime: recruit && !always ? endsTime : null, target: recruit ? target.trim() || null : null,
    applyType: recruit ? applyType : null, applyMethod: recruit && !inApp ? applyMethod.trim() || null : null, linkUrl: linkOf(type, input) || null, imageFileId: image?.id ?? null,
    questions: inApp ? cleanQuestions(questions) : [], recruitProcess: inApp ? input.recruitProcess : null,
  };
}
/** 목록에서 글 아래에 적는 모집 상태와 지원 방법, 소식이면 올린 날 */
export const postAbout = (it: ClubPost, today: string) => it.recruitStatus
  ? `${recruitLabel({ ...it, status: it.recruitStatus, startsOn: it.startsOn! }, today)} · ${APPLY_TYPES.find((type) => type.value === it.applyType)!.label}`
  : `${md(seoulDate(it.createdAt))}에 올렸어요`;

/** 초대 링크 화면의 글. 운영진과 관리자가 함께 쓴다 */
export const INVITE_ABOUT = "링크를 연 학생이 가입을 신청하면 회장과 부회장이 승인해요.";
const LINK_ENDS = "지금 링크로는 더 신청할 수 없어요. 이미 들어온 신청은 그대로 있어요.";
export const RENEW_ASK = { title: "링크를 새로 만들까요?", desc: LINK_ENDS, label: "새로 만들기" };
export const DROP_ASK = { title: "초대 링크를 지울까요?", desc: LINK_ENDS, label: "지우기" };
/** "1월 5일 00:00" */
export const turnTime = (iso: string) => `${md(seoulDate(iso))} ${clock(iso)}`;
/** 가입 신청 받기의 지금 상태. staff(운영진)는 켜거나 기한을 늘릴 수 없어 방법을 빼고 적는다 */
export function acceptingAbout({ closedBy, changesAt }: ClubInvite, staff = false): string {
  if (!closedBy) return changesAt ? "모집 기간에 맞춰 저절로 켜지고 꺼져요." : "직접 끌 때까지 신청을 받아요.";
  if (changesAt) return `${turnTime(changesAt)}에 저절로 켜져요.`;
  return closedBy === "RECRUIT_END" ? `지금 열린 모집이 없어서 꺼져 있어요.${staff ? "" : " 기한을 늘리거나 직접 켜면 다시 받아요."}` : "켜면 같은 링크로 다시 받을 수 있어요.";
}
export const acceptingDone = (accepting: boolean) => (accepting ? "가입 신청을 받고 있어요" : "가입 신청을 그만 받아요");
type JoinRequest = ClubJoinRequests["requests"][number];
/** "서누리 님", "3명" */
export const joinNames = (requests: JoinRequest[]) => (requests.length === 1 ? `${requests[0].name} 님` : `${requests.length}명`);
/** 그사이 취소한 학생이 있으면 처리한 수를 적는다 */
export const joinDone = (requests: JoinRequest[], handled: number, did: string) => `${handled === requests.length ? joinNames(requests) : `${handled}명`}을 ${did}했어요`;
export const REJECT_ABOUT = "‘이번에는 함께하지 못했어요’라는 결과와 이 글을 학생에게 보여 줘요. 학생은 다시 신청할 수 있어요.";
export const approveAllAsk = (count: number) => ({ title: `${count}명을 모두 승인할까요?`, desc: "승인하면 바로 부원이 돼서 공지, 행사, 채팅방을 볼 수 있어요.", label: "모두 승인하기" });

export const rosterCount = ({ listed, unconfirmed, corrections }: ClubRoster["summary"]) => [`${listed}명`, unconfirmed ? `확인 전 ${unconfirmed}명` : "모두 확인했어요", corrections ? `고칠 점 ${corrections}개` : ""].filter(Boolean).join(" · ");
export const confirmLabel = ({ confirmed, enrollmentStatus, correction }: ClubRosterEntry) => (confirmed ? `확인했어요${enrollmentStatus ? ` · ${enrollmentStatus}` : ""}` : correction ? "" : "확인 전이에요");
/** 명부에서 번호를 찾을 때 견줄 글. 붙임표를 빼고 적어도 찾는다 */
export const phoneWords = (phone: string | null) => (phone ? [phone, phone.replaceAll("-", "")] : []);
/** 확인을 부탁하면 알림을 받을 사람 수 */
export const rosterWaiting = ({ entries }: ClubRoster) => entries.filter((it) => !it.confirmed && !it.correction).length;

export const decidedCount = (accepted: number, rejected: number) => [accepted ? `합격 ${accepted}명` : "", rejected ? `불합격 ${rejected}명` : ""].filter(Boolean).join(", ");
export const decisionState = ({ decision, resultSentAt, withdrawn }: RecruitApplication) => (withdrawn ? "지원을 포기했어요" : decision ? `${DECISION_LABELS[decision]} · ${resultSentAt ? "결과를 보냈어요" : "보내기 전이에요"}` : "정하기 전이에요");
export const applicationCount = ({ total, undecided, readyAccepted, readyRejected, sent }: RecruitApplications["summary"]) =>
  [`지원서 ${total}개`, undecided && `정하기 전 ${undecided}개`, readyAccepted + readyRejected && `보내기 전 ${readyAccepted + readyRejected}개`, sent && `결과를 보낸 지원서 ${sent}개`].filter(Boolean).join(" · ");
const isReady = ({ decision, resultSentAt }: RecruitApplication) => decision === "ACCEPTED" && !resultSentAt;
/** 아직 보내지 않은 합격 가운데 서류 합격과 최종 합격이 있는지 */
const passes = (process: RecruitProcess, applications: RecruitApplication[]) => process === "DOCUMENT_INTERVIEW" && applications.some((it) => isReady(it) && !it.documentPassed);
const joins = (process: RecruitProcess, applications: RecruitApplication[]) => applications.some((it) => isReady(it) && (process !== "DOCUMENT_INTERVIEW" || it.documentPassed));
/** 결과를 보내기 전에 묻는 글 */
export const sendAsk = ({ summary: { undecided, readyAccepted, readyRejected }, process, applications }: RecruitApplications) => ({
  title: `${decidedCount(readyAccepted, readyRejected)}에게 결과를 보낼까요?`,
  desc: `보낸 뒤에는 바꿀 수 없어요.${passes(process, applications) ? " 서류에 합격한 학생은 면접 시간을 고르게 돼요." : ""}${joins(process, applications) ? " 최종 합격한 학생은 바로 부원이 돼요." : ""}${undecided ? ` 정하지 않은 ${undecided}명에게는 보내지 않아요.` : ""}`,
});

/** 붙여 넣은 글에서 학번을 나눈다. 줄, 쉼표, 띄어쓰기로 나눈 것을 모두 받는다 */
export const studentIdsOf = (text: string) => [...new Set(text.split(/[\s,;]+/).filter(Boolean))];
/** 부원을 넣은 결과. 줄마다 하나씩 보인다 */
export const addedLines = ({ added, already, unknown }: ClubMemberAdded) => [
  added.length ? `${added.length}명을 부원으로 넣었어요.` : "", already.length ? `이미 부원이에요: ${already.join(", ")}` : "",
  unknown.length ? `세종캠퍼스에 가입하면 넣을 수 있어요: ${unknown.join(", ")}` : "",
].filter(Boolean);

export const seoulToday = () => new Intl.DateTimeFormat("sv-SE", { timeZone: "Asia/Seoul" }).format(new Date());

/** "1월 3일", 0시가 아니면 "1월 3일 18:00" */
export const recruitStart = ({ startsOn, startsTime }: Pick<RecruitPeriod, "startsOn" | "startsTime">) => md(startsOn) + (startsTime && startsTime !== "00:00" ? ` ${startsTime}` : "");
/** "1월 3일 18:00까지", 시각이 없는 글은 "1월 3일까지". 마감이 없으면 비어 있다 */
export const recruitEnd = ({ endsOn, endsTime }: Pick<RecruitPeriod, "endsOn" | "endsTime">) => (endsOn ? `${md(endsOn)}${endsTime ? ` ${endsTime}` : ""}까지` : "");
export const recruitPeriod = (it: RecruitPeriod) => (it.endsOn ? `${recruitStart(it)} ~ ${recruitEnd(it).slice(0, -2)}` : "언제든 지원할 수 있어요");

export function recruitLabel(recruit: ClubRecruit, today: string): string {
  const { status, endsOn, endsTime } = recruit;
  if (status === "UPCOMING") return `${recruitStart(recruit)}부터 모집해요`;
  if (status === "CLOSED") return "마감됐어요";
  if (!endsOn) return "언제든 지원할 수 있어요";
  return endsOn === today && endsTime ? `오늘 ${endsTime}까지예요` : leftLabel(endsOn, today);
}
/** 마감이 사흘 안으로 남았는지 */
export const closesSoon = (recruit: ClubRecruit, today: string) => recruit.status === "OPEN" && !!recruit.endsOn && daysLeft(recruit.endsOn, today) <= 3;

const byDate = (pick: (club: ClubSummary) => string) => (a: ClubSummary, b: ClubSummary) => pick(a).localeCompare(pick(b));

/** 모집에 따라 나눈다: 마감이 있는 모집(가까운 순), 언제든 지원, 곧 시작(가까운 순), 나머지 */
export function byRecruit(clubs: ClubSummary[]) {
  const open = clubs.filter((it) => it.recruit?.status === "OPEN");
  return {
    dated: open.filter((it) => it.recruit!.endsOn).sort(byDate((it) => `${it.recruit!.endsOn!}T${it.recruit!.endsTime ?? "24:00"}`)),
    anytime: open.filter((it) => !it.recruit!.endsOn),
    upcoming: clubs.filter((it) => it.recruit?.status === "UPCOMING").sort(byDate((it) => `${it.recruit!.startsOn}T${it.recruit!.startsTime ?? "00:00"}`)),
    others: clubs.filter((it) => it.recruit?.status !== "OPEN" && it.recruit?.status !== "UPCOMING"),
  };
}

const RECRUIT_ALERTS = ["CLUB_RECRUIT_START", "CLUB_RECRUIT_3_DAYS", "CLUB_RECRUIT_TODAY"];
async function hasRecruitAlerts(): Promise<boolean> {
  const { enabled, domains } = await getNotificationSettings(), club = domains.find((it) => it.code === "CLUB");
  return enabled && !!club?.enabled && RECRUIT_ALERTS.every((code) => club.kinds.some((it) => it.code === code && it.enabled));
}
/** 동아리를 저장하거나 푼다. 저장했고 모집 알림이 켜져 있으면 알려 준다는 글을 돌려준다. 설정을 읽지 못하면 약속하지 않는다. */
export async function saveClub(id: string, saved: boolean): Promise<string | undefined> {
  const [alerts] = await Promise.all([saved && hasRecruitAlerts().catch(() => false), changeClubSave(id, saved)]);
  return alerts ? "저장했어요. 모집 시작과 마감을 알려 드려요" : undefined;
}
