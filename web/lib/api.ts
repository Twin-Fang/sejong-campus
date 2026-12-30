// 화면이 부르는 서버 API. 서버 응답을 화면 타입으로 바꾸는 일은 이 파일에서만 한다.
// NEXT_PUBLIC_MOCK=1이면 서버 대신 lib/mock.ts의 고정 응답을 쓴다(개발용).
import type { AdminPermission } from "./adminPermissions";
import { ROWS, shapeRow } from "./buildings";
import * as mock from "./mock";
import * as mockAlerts from "./mock-admin-alerts";
import * as mockCampus from "./mock-admin-campus";
import * as mockLogs from "./mock-admin-logs";
import * as mockMembers from "./mock-admin-members";
import * as mockCredits from "./mock-credits";
import * as mockWizard from "./mock-wizard";
import * as mockMissions from "./mock-missions";
import * as mockPopupNotices from "./mock-popup-notices";
import * as mockMessages from "./mock-admin-messages";
import * as mockReviews from "./mock-admin-reviews";
import * as mockClassrooms from "./mock-classrooms";
import * as mockSchoolRecords from "./mock-school-records";
import * as mockShowcases from "./mock-showcases";
import * as mockLabs from "./mock-labs";
import * as mockClassics from "./mock-classics";
import * as mockReadingRooms from "./mock-reading-rooms";
import * as mockSpaces from "./mock-spaces";
import * as mockEvaluations from "./mock-evaluations";
import { forMajor } from "./open";
import { markPosted } from "./posted";
import { localDate } from "./saves";

export type Interest = { code: string; label: string };
/** 프로필 사진이 없을 때 보이는 캐릭터. GATE(정문)가 기본이고 그림은 public/avatars에 있다 */
export const AVATARS = ["GATE", "S", "E", "J", "O", "N", "G"] as const;
export type AvatarCode = (typeof AVATARS)[number];
export type Me = {
  id: string; name: string; major: string; grade: string; enrollmentStatus: string; role: "STUDENT" | "OPERATOR";
  interests: Interest[]; careerGoal: string; sessionExpiresAt: string;
  /** remainingToday는 무료 질문과 지금 크레딧으로 할 수 있는 질문 수, freeQuestions는 그 가운데 오늘 남은 무료 질문 수, dailyReward는 이번 접속으로 받은 일일 보상(이미 받았으면 0) */
  remainingToday: number; freeQuestions: number; credit: number; dailyReward: number;
  introduction: Introduction | null;
  /** 신고를 확인한 관리자가 프로필을 가렸다. 공개를 켜도 다른 학생에게 보이지 않는다 */
  profileHidden: boolean;
  /** 입학 연도 두 자리. 커뮤니티에서 20학번처럼 보인다 */
  admissionYear: string;
  communityConsented: boolean;
  avatar: AvatarCode; photoUrl: string | null;
  /** 다른 학생이 학번이나 이름으로 나를 찾을 수 있는지 */
  searchable: boolean;
  /** gpa가 학교에서 받은 성적으로 채운 값인지. 본인이 고쳤으면 거짓이다 */
  gpaFromSchool: boolean;
} & Profile;
/** 학생이 직접 꾸미는 프로필. 아직 꾸미지 않았으면 null이고, published가 참일 때만 다른 학생에게 보인다. */
export type Introduction = { headline: string; about: string; github: string | null; instagram: string | null; linkedin: string | null; website: string | null; published: boolean };
/** 다른 학생에게 보이는 프로필. admissionYear는 학번 앞 두 자리고, 학번이 아닌 아이디면 빈 글자다. */
export type PublicProfile = { name: string; admissionYear: string; major: string | null; interests: string[]; introduction: Introduction; avatar: AvatarCode; photoUrl: string | null };
/** 학생이 직접 적는 값. 지원 자격을 확인할 때만 쓴다. 안 적었으면 null이고 그 조건은 "확인이 필요해요"가 된다. */
export type Profile = { gpa: number | null; language: { test: string; score: number } | null; secondMajor: { kind: "DOUBLE" | "MINOR"; department: string } | null };
/** 우리 회원의 평균. values는 역량 이름마다의 평균이다. 비교할 회원이 모인 기준만 온다. */
export type CompetencyAverage = { base: "ALL" | "MAJOR" | "GRADE"; memberCount: number; values: Record<string, number> };
/** 동의했지만 아직 점수를 받지 못했으면 result가, 비교할 회원이 적으면 ranking이 null이다. gapToNext는 1등이면 null이다. */
export type Competency = {
  consented: boolean;
  result: { total: number; scores: { name: string; mine: number }[]; fetchedAt: string; ranking: { topPercent: number; memberCount: number; gapToNext: number | null } | null; averages: CompetencyAverage[] } | null;
};
export type Term = { year: number; code: string; name: string };
export type CompletedCourse = { courseNumber: string; name: string; category: string; area: string; credits: number; grade: string; gradePoint: number | null };
export type CurrentCourse = { courseNumber: string; section: string; name: string; category: string; credits: number; slots: { day: string; start: string; end: string; professor: string | null; room: string | null }[] };
/** 학교의 졸업요건자가진단 결과. 총학점, 전공필수, 전공선택에는 성적이 나온 과목만 들어 있다. 묶음마다 courses 가운데 requiredCount개를 들어야 한다. */
export type Graduation = {
  credits: { name: string; required: number; earned: number; lacking: number }[];
  certifications: { name: string; status: string }[];
  requiredGroups: { category: string; requiredCount: number; courses: { courseNumber: string; name: string; state: "DONE" | "TAKING" | "NOT_TAKEN" }[] }[];
};
/** 학사정보시스템에서 받은 본인의 성적과 시간표. 졸업 요건을 받지 못했으면 graduation이 null이다. 동의했지만 아직 받지 못했으면 result가 null이다. semesters는 최근 학기부터 온다. */
export type Academic = {
  consented: boolean;
  result: {
    summary: { averageGrade: number | null; majorAverageGrade: number | null; earnedCredits: number | null; majorCredits: number | null; generalCredits: number | null };
    semesters: { term: Term; averageGrade: number | null; credits: number; courses: CompletedCourse[] }[];
    currentTerm: Term; currentCourses: CurrentCourse[]; graduation: Graduation | null; fetchedAt: string;
  } | null;
};
/** 학교에서 바로 읽은 등록금과 장학금. semesters는 최근 학기부터 온다. 등록 내역이 없는 학기는 payment가 null이다. deducted는 등록금에서 미리 뺀 장학금이고, 나눠 냈으면 billed와 paid가 다르다. */
export type SchoolFinance = {
  scholarshipTotal: number;
  semesters: { term: Term; payment: { tuition: number; deducted: number; billed: number; paid: number } | null; scholarships: { name: string; source: string; method: string; amount: number; paidOn: string | null }[] }[];
};
/** 학교에서 바로 읽은 이번 학기 성적. 성적 조회 기간이 아니면 open이 거짓이고 courses가 비어 있다. POSTED가 아닌 과목은 grade와 score가 null이다. averageGrade와 earnedCredits는 공개된 과목 countedCourses개로 계산한 값이고, 평점이 있는 과목이 없으면 averageGrade가 null이다. 점수는 100점 만점이고 weight는 총점에 들어가는 비율(%)이다. */
export type CurrentGrades = {
  open: boolean; term: Term | null; from: string | null; to: string | null;
  averageGrade: number | null; earnedCredits: number; countedCourses: number;
  courses: { courseNumber: string; name: string; category: string; credits: number; state: "POSTED" | "NOT_POSTED" | "EVALUATION_REQUIRED"; grade: string | null; score: number | null; items: { name: string; weight: number; score: number | null }[] }[];
};
/** AI가 졸업까지 남은 요건을 보고 정리한 할 일. 할 일이 없으면 steps가 비어 있다. */
export type GraduationPlan = { headline: string; steps: { title: string; reason: string }[] };
/** 아직 듣지 않은 필수과목 가운데 다음 학기에 열리는 것. 학교가 다음 학기 강의를 아직 올리지 않았거나 받지 못했으면 term이 null이고, 정해지지 않은 시간과 교수는 null이다. */
export type NextCourses = { term: Term | null; courses: { courseNumber: string; sections: { section: string; department: string; schedule: string | null; instructor: string | null }[] }[] };
/** 개설 강의 하나. 학과가 다르면 학수번호와 분반이 같아도 다른 강의라 key로 구분한다. 정해지지 않은 교수와 강의실은 빈 글자다. */
export type Lecture = {
  key: string; courseNumber: string; section: string; name: string; category: string; credits: number;
  department: string; gradeLevel: string; instructor: string; room: string; slots: { day: string; start: string; end: string }[];
};
/** main은 그 학기의 대표 시간표인지다. missingCount는 저장한 뒤 개설 강의에서 사라진 강의의 수다. */
export type Timetable = { id: string; year: number; termCode: string; name: string; lectures: Lecture[]; missingCount: number; main: boolean };
/** 시간표 마법사의 조건. blocks의 day가 null이면 매일이다. avoidBackToBack만 되도록 지키고 나머지는 꼭 지킨다. */
export type WizardCondition = {
  freeDays: string[]; startAfter: string | null; endBefore: string | null; blocks: { day: string | null; start: string; end: string }[];
  minCredits: number; maxCredits: number; excludeOnline: boolean; avoidBackToBack: boolean; excludeInstructors: string[];
};
export type WizardCourse = { courseNumber: string; name: string; credits: number; category: string; reason: string };
/** known은 내 입학년도와 학과의 수강편람 자료가 있는지, verified는 성적으로 들은 과목을 뺐는지, scheduled는 시간이 정해진 강의가 절반을 넘는지다. price는 글로 한 번 적는 값이다. */
export type WizardStart = { grade: number; known: boolean; verified: boolean; scheduled: boolean; price: number; required: WizardCourse[]; suggested: WizardCourse[] };
/** plans가 비면 problems에 만들 수 없는 까닭이 있다. */
export type WizardPlan = { lectures: Lecture[]; credits: number; title: string; description: string; firstClass: string | null; rating: number | null };
export type WizardWish = { condition: WizardCondition; add: WizardCourse[]; remove: string[]; unsupported: string[]; credit: { balance: number } };
/** 관리자가 올린 수강편람 자료. uploadedBy가 null이면 처음 자료다. */
export type CurriculumStatus = { source: string; years: number[]; courseCount: number; checkCount: number; uploadedBy: string | null; uploadedAt: string | null; unmatched: string[] };
export type LoginResult = { status: "LOGGED_IN" } | { status: "CONSENT_REQUIRED"; ticket: string; items: string[] };
export type SaveCard = {
  id: string; title: string; url: string; category: string; organization: string;
  status: "CURRENT" | "EXPIRED" | "GONE" | "UNCONFIRMED"; postedAt: string; applyEnd: string | null; applyEndTime?: string | null; savedAt: string;
};

export type DocumentCard = Omit<SaveCard, "savedAt">;
export type BuildingRef = { id: string; name: string };
/** start·end는 시각이 있으면 2026-12-22T14:00, 없으면 2026-12-22꼴이다. */
export type CampusEvent = DocumentCard & { building: BuildingRef; alsoAt: BuildingRef[]; start: string | null; end: string | null; timeKnown: boolean; mine: boolean };
export type BuildingDetail = { id: string; name: string | null; floors: number | null; now: CampusEvent[]; upcoming: CampusEvent[]; notices: (DocumentCard & { saved: boolean })[] };
/** 건물을 이루는 덩어리(저층부, 고층부, 탑). 높이는 건물이 놓인 땅에서 잰 미터다. roof가 있으면 그 위에 roofHeight만큼 지붕이 솟는다. */
export type BuildingPart = { polygon: [number, number][]; from: number; to: number; roof?: "pyramid" | "gable" | "hip"; roofHeight?: number };
export type CampusBuilding = { id: string; name: string | null; floors: number | null; polygon: [number, number][]; now: number; upcoming: number; notices: number; mine: boolean; no: number | null;
  /** 건물이 놓인 땅의 높이(미터). 캠퍼스에서 가장 낮은 땅이 0이다. 모르면 0 */
  base: number;
  /** 건물을 이루는 덩어리. 있으면 이것들을 그리고, 비어 있으면 polygon을 floors만큼 세운다 */
  parts: BuildingPart[] };
export type CampusMapData = { boundary: [number, number][]; buildings: CampusBuilding[]; events: { now: CampusEvent[]; upcoming: CampusEvent[] } };
export type Verdict = "ELIGIBLE" | "CHECK" | "NOT_ELIGIBLE";
export type ConditionResult = "MATCH" | "MISMATCH" | "UNKNOWN";
/** 지원 조건 하나. text는 조건을 말하는 원문 구절, evidence는 근거 문장, basis는 무엇과 견줬는지("내가 적은 평점 3.8 기준"). 로그인 전에는 result가 null이다. */
export type NoticeCondition = { field: "GRADE" | "ENROLLMENT" | "DEPARTMENT" | "DEGREE" | "GPA" | "LANGUAGE" | "OTHER"; text: string; evidence: string; result: ConditionResult | null; basis: string | null };
export type NoticeDetail = DocumentCard & {
  /** false면 아직 원문에서 조건을 뽑지 않았다. 조건이 없다고 말하면 안 된다 */
  analyzed?: boolean;
  saved: boolean; verdict: Verdict | null; applyState: "OPEN" | "NOT_YET" | "CLOSED";
  applyStart: string | null;
  /** 마감 시각(18:00). 원문에 날짜만 있으면 null */
  applyEndTime: string | null;
  /** 행사. start·end는 CampusEvent와 같은 꼴이다 */
  event: { start: string; end: string | null; timeKnown: boolean } | null;
  place: { text: string; buildings: BuildingRef[] } | null;
  /** 프로그램마다 한 묶음. 공지에 바로 붙은 조건뿐이면 program이 null인 묶음 하나다 */
  eligibility: { program: string | null; verdict: Verdict | null; conditions: NoticeCondition[] }[];
  submissions: string[];
  /** 같은 공지가 지난번에 올라온 글. 최근 것부터 3건까지이고 학교 게시판 글만 온다 */
  pastPosts: PastPost[];
};
export type PastPost = { id: string; title: string; publishedAt: string };
/** 내 지식의 공지 하나. short는 그래프에 적는 짧은 이름, at은 저장하거나 열어 본 시각이다. */
export type KnowledgeNotice = { id: string; title: string; short: string; kind: "SAVED" | "VIEWED"; at: string; applyEnd: string | null; status: DocumentCard["status"] };
/** 내 지식의 분야 하나. chosen이 거짓이면 고르지 않았지만 자주 열어 본 분야다. */
export type KnowledgeGroup = { code: string; label: string; chosen: boolean; notices: KnowledgeNotice[] };
export type Recommended = DocumentCard & { saved: boolean; verdict: "ELIGIBLE" | "CHECK"; why: string; preview: Pick<NoticeCondition, "text" | "result">[] };
/** 지금 신청할 수 있는 글 하나. 여러 출처를 한 목록으로 모은다. source는 글이 올라온 곳, applyEnd는 원문에서 마감일을 읽지 못했으면 null, mileage는 두드림만 있다. */
export type OpenNotice = { id: string; title: string; category: string; source: string; mileage: number | null; applyStart: string | null; applyEnd: string | null; url: string };
/** total은 고른 분야의 전체 수, rows는 받은 만큼이다. */
export type OpenPage = { rows: OpenNotice[]; total: number };
/** 해마다 비슷한 때에 올라온 공지. id와 url은 가장 최근 글, postedDates는 지난 게시일(최신순 3개)이다. */
export type UpcomingNotice = { id: string; name: string; source: string; url: string; postedDates: string[] };
export type CategoryCount = { category: string; count: number };
/** 학교 밖 공모전 하나. source는 "링커리어"나 "데이콘", organization은 주최 기관이다. 지원 자격은 판정하지 않는다. */
export type ContestRecommendation = { notice: DocumentCard & { source: string }; saved: boolean; why: string };
export type HomeData = {
  /** 지금 신청할 수 있는 글의 첫 쪽과 분야별 수. 로그인하면 내 학과 게시판 글도 들어 있다 */
  open: OpenPage & { categories: CategoryCount[] };
  /** 곧 올라올 공지. 60일 안의 것만 온다 */
  upcoming: UpcomingNotice[];
  /** 로그인하면 앱의 홈처럼 저장했거나 지원할 수 있는 공지다. 저장한 공지나 추천을 못 받았으면 null이다 */
  closingToday: (DocumentCard & { saved: boolean; eligible: boolean })[] | null;
  /** 나에게 맞는 공지. 점수가 높은 순으로 5건까지. 로그인 전에는 비어 있다 */
  /** null이면 받지 못했다. 비어 있는 것과 다르다 */
  recommended: Recommended[] | null;
  /** 지원할 수 있는 공지 전체의 수. recommended는 5건까지라 거기서 세면 내 정보의 수와 다르다 */
  eligibleNow: number;
  knowledge: { groups: KnowledgeGroup[]; saved: number; closingThisWeek: number } | null;
  /** 그 값을 넣으면 판정이 더 나오는 공지의 수 */
  unlocks: { gpa: number; language: number; secondMajor: number };
};
export type Activity = { eligibleNow: number; saved: number; closingThisWeek: number; unlocks: HomeData["unlocks"]; byCategory: (KnowledgeGroup & { saved: number; viewed: number })[] };

/** 교수면 documentId와 category가 null이고 description에 학과와 연구실 위치가 온다. 공지면 description이 null이다. 교내 식당과 기능 안내는 url이 /로 시작하는 우리 화면이다. */
export type SearchSource = { sid: string; title: string; url: string; status: SaveCard["status"] } & (
  | { documentId: string; category: string; description: null }
  | { documentId: null; category: null; description: string }
);
export type SearchResponse = {
  status: "ANSWERED" | "NOT_FOUND" | "LIST_ONLY"; listReason?: "DAILY_LIMIT" | "BUDGET";
  sentences: { text: string; sources: string[] }[]; nextAction: string; sources: SearchSource[];
  steps: { label: string; count: number }[]; searched: string[]; remainingToday: number; credit: number | null;
  /** 오늘 남은 무료 질문 수. 지난 질문에는 없다 */
  freeQuestions?: number;
  /** 방금 받은 답변을 신고할 때 쓴다. 지난 질문은 PastQuestion의 id를 쓴다 */
  historyId?: string | null;
  /** 비교할 새 지침으로 만든 두 번째 답변. 있으면 둘 중 하나를 고르게 한다(#513). 지난 질문에는 없다 */
  alternative?: SearchResponse | null;
};

/** 지난 질문 하나. response의 remainingToday와 credit은 그때의 값이다. */
export type PastQuestion = { id: string; question: string; response: SearchResponse; askedAt: string; reported: boolean; rating: AnswerRating | null; feedbackReason: AnswerFeedbackReason | null };
export type AnswerRating = "LIKE" | "DISLIKE";
export type AnswerFeedbackReason = "WRONG" | "INCOMPLETE" | "OUTDATED" | "OTHER";
/** CURRENT는 원래 답변, CANDIDATE는 alternative다 */
export type AnswerVersion = "CURRENT" | "CANDIDATE";
export type AnswerReportReason = "WRONG" | "OUTDATED" | "INAPPROPRIATE" | "PRIVACY" | "OTHER";

/** 관리자 설정 하나(#49와 약속한 모양). value는 항상 문자열이고 SECRET은 항상 null이다.
 * options는 SELECT의 선택지이고, TEXT면 누르면 채워지는 추천 값이다. */
export type Setting = {
  key: string; group: string; label: string; description: string;
  type: "TEXT" | "LONG_TEXT" | "NUMBER" | "BOOLEAN" | "SELECT" | "SECRET";
  value: string | null; configured: boolean; options: string[]; min: number | null; max: number | null;
  warning: string | null; updatedAt: string | null; updatedBy: string | null;
};

/** 설정 변경 이력 하나. SECRET의 value와 처음 기본값의 changedAt, changedBy는 null이다. */
export type SettingHistory = { id: string; value: string | null; changedAt: string | null; changedBy: string | null };

/** 서버가 준 오류. message는 화면에 그대로 보이는 해요체 문구다. */
/** 교내 식당. building은 지도의 건물 이름이다. date와 meal은 날마다 바뀌는 식단에만 있다. */
export type Cafeteria = { name: string; building: string; floor: string; semesterHours: string; vacationHours: string; menus: { date: string | null; meal: string | null; name: string; price: string }[] };
/** 캠퍼스 편의시설. building은 지도의 건물 이름이고 category는 학교가 나눈 분류다. */
export type Facility = { name: string; category: string; building: string; floor: string; phone: string | null; latitude: number; longitude: number };

/** 대학원의 모집 하나. state는 서버가 서울 시각으로 정한다. UNKNOWN은 접수 기간을 원문에서 읽지 못한 모집이고, 읽지 못한 날짜는 null이다. */
export type Recruitment = { name: string; state: "OPEN" | "NOT_YET" | "CLOSED" | "UNKNOWN"; applyStart: string | null; applyEnd: string | null; applyEndTime: string | null; examDate: string | null; resultDate: string | null };
/** 대학원 하나. AI가 홈페이지 원문에서 뽑은 값이고 introduction은 원문 문장 그대로다. 아직 읽지 못한 대학원은 introduction, 주소, checkedAt이 null이다. */
export type GraduateSchool = { name: string; introduction: string | null; departments: string[]; introductionUrl: string | null; admissionUrl: string | null; recruitments: Recruitment[]; checkedAt: string | null };
/** 교수와 연구실. 학과 페이지에 없는 값은 빈 문자열이고 homepageUrl과 phdkimUrl만 null이다. id는 다시 수집해도 같다. */
export type Professor = { id: string; name: string; position: string; departments: string[]; major: string; researchField: string; office: string; homepageUrl: string | null; sourceUrl: string; phdkimUrl: string | null };

export class ApiError extends Error {
  /** retryAfter는 서버가 다시 보내도 된다고 알려 준 초다. 알려 주지 않았거나 읽지 못했으면 없다 */
  constructor(readonly status: number, readonly reason: string, message: string, readonly retryAfter?: number) { super(message); }
}

/** 로그인이 풀린 것을 서버의 401로 알았을 때 window에 나는 이벤트. MeGate가 로그인으로 보내고 useKept가 적던 것을 남긴다. */
export const SIGNED_OUT = "cg-signed-out";
// 로그인 요청과 포털 비밀번호를 다시 적는 요청의 401은 로그인이 풀린 것이 아니다. 관리자 화면은 스스로 관리자 로그인으로 보낸다
const isSignedOut = (path: string, { status, reason }: ApiError) => status === 401 && reason !== "WRONG_CREDENTIALS" && !/^\/api\/(auth|admin)\//.test(path);

const MOCK = process.env.NEXT_PUBLIC_MOCK === "1";
// 값이 없는 운영 빌드도 배포 서버를 부른다
const BASE_URL = process.env.NEXT_PUBLIC_API_BASE_URL || (process.env.NODE_ENV === "production" ? "https://api.sejong-campus.chuseok22.com" : "http://localhost:8080");
const OFFLINE = "지금은 서버에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.";

// 크레딧(#331). 내역은 최근 것부터 20개씩 온다. handledBy는 관리자에게만 온다.
export type CreditHistory = { id: string; label: string; amount: number; balance: number; reason: string | null; handledBy: string | null; createdAt: string };
/** examDebt는 환불한 족보에서 회수하지 못해 다음 판매 크레딧에서 뺄 양이다. */
export type Credit = { balance: number; paid: number; earned: number; examDebt: number; histories: { content: CreditHistory[]; page: NoticeReviewPage["page"] } };
export type CreditHistoryType = "SIGNUP" | "DAILY" | "QUESTION" | "QUESTION_REFUND" | "REVIEW" | "REVIEW_DELETED" | "LIKE" | "EXAM_UPLOAD" | "EXAM_LIKE" | "EXAM_PURCHASE" | "EXAM_SALE" | "EXAM_REFUND" | "EXAM_TAKE_BACK" | "CHARGE" | "CHARGE_REFUND" | "MISSION" | "STREAK" | "EVENT" | "INVITE" | "INVITE_TAKE_BACK" | "ADMIN";
/** 오늘은 한국 시간 자정부터다. todayUsed에는 회수한 크레딧도 들어 있다. */
export type CreditSummary = { balance: number; todayGiven: number; todayUsed: number; todayAnswers: number; dailyAnswers: number; memberCount: number };
export type CreditMember = { id: string; studentId: string; name: string; major: string | null };
export type MemberCreditHistoryPage = { content: { member: CreditMember; history: CreditHistory }[]; page: NoticeReviewPage["page"] };
/** 관리자가 크레딧을 꺼 두었으면 null이다. */
export const getCredit = (page = 0) =>
  MOCK ? mockCredits.getCredit() : request<Credit>("GET", `/api/me/credit?page=${page}`);
/** 크레딧을 받는 방법마다의 금액. 0이면 지금은 주지 않는다. */
export type CreditRewards = { daily: number; examLike: number; examSale: number };
export const getCreditRewards = () => (MOCK ? mockCredits.getCreditRewards() : request<CreditRewards>("GET", "/api/me/credit/rewards"));
// 미션(#585). 상태는 서버가 정한다. method, url, endsAt은 이벤트에만 있다.
export type MissionState = "TODO" | "READY" | "CLAIMED" | "ENDED" | "SOLD_OUT";
export type Mission = { id: string; title: string; description: string; amount: number; state: MissionState; method: "LINK" | "CODE" | null; url: string | null; endsAt: string | null };
export type MissionBoard = {
  balance: number; claimable: number;
  /** cycleDay는 30일 주기 안의 날이다 */
  streak: { days: number; cycleDay: number; milestones: { id: string; day: number; amount: number; state: MissionState }[] };
  daily: Mission[]; once: Mission[]; events: Mission[];
};
export type MissionClaim = { amount: number; board: MissionBoard };
export const getMissions = () => (MOCK ? mockMissions.getMissions() : request<MissionBoard>("GET", "/api/me/missions"));
/** id가 null이면 받을 수 있는 것을 모두 받는다. */
export const claimMission = (id: string | null) =>
  MOCK ? mockMissions.claimMission(id) : request<MissionClaim>("POST", "/api/me/missions/claims", { id });
export const openMissionLink = (id: string) =>
  MOCK ? mockMissions.openMissionLink(id) : request("POST", `/api/me/missions/events/${id}/open`);
export const enterMissionCode = (id: string, code: string) =>
  MOCK ? mockMissions.enterMissionCode(id, code) : request("POST", `/api/me/missions/events/${id}/code`, { code });
export type MissionEventInput = { title: string; description: string; method: "LINK" | "CODE"; url: string | null; code: string | null; startsAt: string; endsAt: string; reward: number; claimLimit: number; enabled: boolean };
/** participants는 받은 학생 수, paid는 지급한 크레딧 */
export type AdminMissionEvent = { event: MissionEventInput & { id: string }; participants: number; paid: number };
export const getAdminMissionEvents = () => (MOCK ? mockMissions.getAdminMissionEvents() : request<AdminMissionEvent[]>("GET", "/api/admin/missions/events"));
export const saveAdminMissionEvent = (id: string | null, input: MissionEventInput) =>
  MOCK ? mockMissions.saveAdminMissionEvent(id, input)
    : request(id ? "PUT" : "POST", id ? `/api/admin/missions/events/${id}` : "/api/admin/missions/events", input);
export type PopupNoticeInput = { title: string; body: string; /** https://나 앱 화면의 주소(/로 시작) */ url: string | null; startsAt: string; endsAt: string; enabled: boolean };
export type AdminPopupNotice = PopupNoticeInput & { id: string };
export const getAdminPopupNotices = () => (MOCK ? mockPopupNotices.getAdminPopupNotices() : request<AdminPopupNotice[]>("GET", "/api/admin/popup-notices"));
export const saveAdminPopupNotice = (id: string | null, input: PopupNoticeInput) =>
  MOCK ? mockPopupNotices.saveAdminPopupNotice(id, input)
    : request(id ? "PUT" : "POST", id ? `/api/admin/popup-notices/${id}` : "/api/admin/popup-notices", { ...input, url: input.url ?? "" });
/** 내 초대 링크와 코드. friends와 received에는 회수한 초대가 들어가지 않는다 */
export type Invite = { code: string; path: string; friends: number; received: number; inviterAmount: number; inviteeAmount: number };
export const getInvite = () => request<Invite>("GET", "/api/me/invite");
/** 가입하기 전에 초대 코드가 맞는지 본다. amount는 처음 가입하면 받는 크레딧이다 */
export const checkInviteCode = (code: string) => request<{ valid: boolean; amount: number }>("POST", "/api/auth/invite-code", { code });
/** 탈퇴한 학생이면 그 학생의 값이 null이다 */
export type AdminInvite = {
  id: string; inviterId: string | null; inviterName: string | null; inviterStudentId: string | null; inviterAmount: number; inviterTaken: number;
  inviteeId: string | null; inviteeName: string | null; inviteeStudentId: string | null; inviteeAmount: number; inviteeTaken: number;
  takenAt: string | null; takenReason: string | null; createdAt: string;
};
export const getAdminInvites = (query: string, page: number) => request<Paged<AdminInvite>>("GET", `/api/admin/invites?query=${encodeURIComponent(query)}&page=${page}`);
export const takeBackInvite = (id: string, reason: string) => request<void>("POST", `/api/admin/invites/${id}/take-back`, { reason });
export const getCreditSummary = () => (MOCK ? mockCredits.getCreditSummary() : request<CreditSummary>("GET", "/api/admin/credits/summary"));
/** from과 to는 한국 날짜이고 둘 다 들어간다. used에는 회수한 크레딧도 들어 있다. */
export type CreditStats = { rows: { label: string; given: number; used: number }[]; freeQuestions: number };
export const getCreditStats = (from: string, to: string) => (MOCK ? mockCredits.getCreditStats() : request<CreditStats>("GET", `/api/admin/credits/stats?from=${from}&to=${to}`));
export const grantCreditToAll = (amount: number, reason: string) =>
  MOCK ? mockCredits.grantCreditToAll(amount, reason) : request<void>("POST", "/api/admin/credits/grants", { amount, reason });
export const searchCreditHistories = (query: string, type: CreditHistoryType | null, page: number) =>
  MOCK ? mockCredits.searchCreditHistories(query, type) : request<MemberCreditHistoryPage>("GET", `/api/admin/credits/histories?query=${encodeURIComponent(query)}${type ? `&type=${type}` : ""}&page=${page}`);
export const searchCreditMembers = (query: string) =>
  MOCK ? mockCredits.searchCreditMembers(query) : request<CreditMember[]>("GET", `/api/admin/credits/members?query=${encodeURIComponent(query)}`);
export const getMemberCredit = (memberId: string, page = 0) =>
  MOCK ? mockCredits.getMemberCredit() : request<Credit>("GET", `/api/admin/credits/members/${memberId}?page=${page}`);
export const adjustCredit = (memberId: string, amount: number, reason: string) =>
  MOCK ? mockCredits.adjustCredit(amount, reason) : request<Credit>("POST", `/api/admin/credits/members/${memberId}/adjustments`, { amount, reason });

// 강의평(#332). 쓴 사람은 오지 않고 mine으로 내 글인지만 안다.
export type ReviewedCourse = { courseNumber: string; courseName: string; instructor: string; averageRating: number; reviewCount: number };
export type Workload = "LOW" | "MEDIUM" | "HIGH";
export type ExamStyle = "NONE" | "ONCE" | "TWICE" | "MORE";
export type Teamwork = "NONE" | "MEDIUM" | "HIGH";
export type Grading = "GENEROUS" | "MEDIUM" | "STRICT";
export type Attendance = "NONE" | "ROLL_CALL" | "ASSIGNED_SEAT" | "ELECTRONIC" | "MIXED";
/** 고르지 않아도 되는 항목. 고르지 않았으면 null이다. */
export type ReviewDetails = { teamwork: Teamwork | null; grading: Grading | null; attendance: Attendance | null; term: Term | null };
export type CourseReviewInput = { courseNumber: string; instructor: string; rating: number; workload: Workload; exam: ExamStyle; content: string } & Omit<ReviewDetails, "term"> & { term: Pick<Term, "year" | "code"> | null };
export type CourseReview = Omit<CourseReviewInput, "term"> & ReviewDetails & { id: string; courseName: string; likeCount: number; liked: boolean; mine: boolean; hidden: boolean; createdAt: string };
/** 학교에서 수강 내역을 아직 받지 않았으면 received가 false다. */
export type WritableCourses = { received: boolean; /** 고를 수 있는 수강 학기. 최근부터다 */ terms: Term[]; courses: { courseNumber: string; name: string; termName: string; term: Term; reviewed: boolean }[] };
/** 항목마다 고른 사람 수. 고르지 않은 글은 세지 않는다 */
export type CourseReviewSummary = { averageRating: number | null; reviewCount: number; ratings: Record<1 | 2 | 3 | 4 | 5, number>; workload: Record<Workload, number>; exam: Record<ExamStyle, number>; teamwork: Record<Teamwork, number>; grading: Record<Grading, number>; attendance: Record<Attendance, number> };
/** 이유를 글로 적는 신고 하나 */
export type ReasonReport = { reason: string; createdAt: string; reporter: Reporter | null };
export type ReportedReview = ReviewDetails & { id: string; courseName: string; instructor: string; rating: number; content: string; memberId: string; studentId: string; name: string; reports: ReasonReport[]; createdAt: string; hiddenAt: string | null; hiddenBy: string | null; deletedAt: string | null };
export const searchReviewedCourses = (query: string, page = 0) => request<Paged<ReviewedCourse>>("GET", `/api/course-reviews/courses?query=${encodeURIComponent(query)}&page=${page}`);
export const getCourseReviews = (courseNumber: string, instructor: string, page = 0) =>
  request<Paged<CourseReview>>("GET", `/api/course-reviews?courseNumber=${encodeURIComponent(courseNumber)}&instructor=${encodeURIComponent(instructor)}&page=${page}`);
export const getCourseReviewSummary = (courseNumber: string, instructor: string) =>
  request<CourseReviewSummary>("GET", `/api/course-reviews/summary?courseNumber=${encodeURIComponent(courseNumber)}&instructor=${encodeURIComponent(instructor)}`);
/** 최근에 올린 강의평. 과목을 가리지 않는다 */
export const getRecentCourseReviews = (page: number) => request<Paged<CourseReview>>("GET", `/api/course-reviews/recent?page=${page}`);
/** 학교 교과과정에 적힌 과목 개요. 없거나 학교에서 받지 못하면 null이다. */
export const getCourseOverview = (courseNumber: string) => request<{ overview: string | null }>("GET", `/api/course-reviews/overview?courseNumber=${encodeURIComponent(courseNumber)}`);
export const getMyCourseReviews = () => request<CourseReview[]>("GET", "/api/course-reviews/mine");
export const getWritableCourses = () => request<WritableCourses>("GET", "/api/course-reviews/writable");
/** 그 학기에 그 과목을 연 교수. 학교에서 받지 못하면 비어 있고 직접 적는다. */
export const getInstructors = (courseNumber: string) => request<string[]>("GET", `/api/course-reviews/writable/${encodeURIComponent(courseNumber)}/instructors`);
export const createCourseReview = (body: CourseReviewInput) => request<{ id: string }>("POST", "/api/course-reviews", body);
export const updateCourseReview = (id: string, body: CourseReviewInput) => request("PUT", `/api/course-reviews/${id}`, body);
export const deleteCourseReview = (id: string) => request("DELETE", `/api/course-reviews/${id}`);
export const setCourseReviewLike = (id: string, liked: boolean) => request(liked ? "PUT" : "DELETE", `/api/course-reviews/${id}/like`);
export const reportCourseReview = (id: string, reason: string) => request("POST", `/api/course-reviews/${id}/reports`, { reason });
export const getReportedReviews = (hidden: boolean, page: number) => request<Paged<ReportedReview>>("GET", `/api/admin/course-reviews?hidden=${hidden}&page=${page}`);
export const moderateReview = (id: string, action: "HIDE" | "RESTORE" | "DISMISS") => request("PUT", `/api/admin/course-reviews/${id}/moderation`, { action });

// 족보(#333). 산 학생과 올린 학생에게만 files가 온다.
export type ExamKind = "ORIGINAL" | "RESTORED" | "SUMMARY";
export type ExamSummary = { id: string; kind: ExamKind; courseName: string; instructor: string; termName: string; likeCount: number; dislikeCount: number; salesCount: number; onSale: boolean; hidden: boolean; createdAt: string; refundStatus: ExamRefundStatus | null };
export type ExamDetail = { exam: ExamSummary; description: string; mine: boolean; owned: boolean; liked: boolean; disliked: boolean; hasPreview: boolean; price: number; fileCount: number; files: Attachment[]; refundRequestDays: number; /** 산 적이 있을 때만 온다. until은 지금 요청할 수 있을 때만 있다 */ refund: { until: string | null; status: ExamRefundStatus | null } | null };
export type ExamInput = { kind: ExamKind; courseNumber: string; instructor: string; description: string; fileIds: string[] };
export type ExamView = "ON_SALE" | "PURCHASED" | "MINE" | "REFUND";
export type ExamRefundStatus = "REQUESTED" | "APPROVED" | "REJECTED";
export type ExamRefundReason = "BROKEN_FILE" | "DIFFERENT" | "POOR" | "OTHER";
export type TakedownTarget = Pick<ExamSummary, "id" | "kind" | "courseName" | "instructor" | "termName">;
/** 판매자가 탈퇴했으면 sellerId와 seller가 null이다. */
export type AdminExam = { exam: ExamSummary; description: string; sellerId: string | null; seller: string | null; removedAt: string | null; handledBy: string | null; takedowns: { name: string; email: string; reason: string; createdAt: string }[]; reports: ReasonReport[]; files: Attachment[] };
export const getExams = (view: ExamView, query: string, kind: ExamKind | null, page: number) =>
  request<Paged<ExamSummary>>("GET", `/api/exams?view=${view}&query=${encodeURIComponent(query)}${kind ? `&kind=${kind}` : ""}&page=${page}`);
export const getExam = (id: string) => request<ExamDetail>("GET", `/api/exams/${encodeURIComponent(id)}`);
export const examPreviewUrl = (id: string) => `${BASE_URL}/api/exams/${id}/preview`;
export const examFileUrl = (id: string, fileId: string) => `${BASE_URL}/api/exams/${id}/files/${fileId}/content`;
export const createExam = (body: ExamInput) => request<{ id: string }>("POST", "/api/exams", body);
export const setExamOnSale = (id: string, onSale: boolean) => request("PUT", `/api/exams/${id}/sale`, { onSale });
/** price는 화면에서 안내한 가격이다. 그사이 바뀌었으면 사지 않고 오류가 난다. */
export const purchaseExam = (id: string, price: number) => request("POST", `/api/exams/${id}/purchase?price=${price}`);
export const setExamRating = (id: string, rating: "like" | "dislike", on: boolean) => request(on ? "PUT" : "DELETE", `/api/exams/${id}/${rating}`);
export const reportExam = (id: string, reason: string) => request("POST", `/api/exams/${id}/reports`, { reason });
export const requestExamRefund = (id: string, reason: ExamRefundReason, detail: string) => request("POST", `/api/exams/${id}/refund`, { reason, detail });
export const findTakedownTargets = (query: string) => request<TakedownTarget[]>("GET", `/api/exam-takedowns/materials?query=${encodeURIComponent(query)}`);
export const requestTakedown = (body: { materialId: string; name: string; email: string; reason: string }) => request("POST", "/api/exam-takedowns", body);
export const getAdminExams = (removed: boolean, page: number) => request<Paged<AdminExam>>("GET", `/api/admin/exams?removed=${removed}&page=${page}`);
export const adminExamFileUrl = (id: string, fileId: string) => `${BASE_URL}/api/admin/exams/${id}/files/${fileId}/content`;
/** 다시 올리려다 막힌 기록. buyer는 파일의 구매 코드로 찾은 산 학생이고, source는 같은 족보다. 파일을 지웠으면 fileId가, 구매 기록이 지워졌으면 buyer나 source가 null이다 */
export type ExamRefund = {
  request: { id: string; detail: string | null; createdAt: string; handledAt: string | null; handledBy: string | null; approved: boolean | null; purchasedAt: string; price: number; sellerAmount: number; buyer: Reporter };
  reason: string; material: AdminExam;
};
export const getExamRefunds = (handled: boolean, page: number) => request<Paged<ExamRefund>>("GET", `/api/admin/exams/refunds?handled=${handled}&page=${page}`);
export const decideExamRefund = (id: string, approved: boolean) => request("PUT", `/api/admin/exams/refunds/${id}`, { approved });
export type ExamBlock = {
  block: { id: string; courseName: string; member: Reporter; fileId: string | null; fileName: string | null; hasCode: boolean; buyer: Reporter | null; purchasedAt: string | null; createdAt: string; handledAt: string | null; handledBy: string | null; allowed: boolean };
  source: AdminExam | null;
};
/** 다른 학생이 먼저 올린 족보(source)와 내용이 비슷한 족보. page와 sourcePage는 처음 비슷한 쪽이고 0부터 센다 */
export type ExamSimilarity = { similarity: { id: string; similarPages: number; fileId: string; page: number; sourceFileId: string; sourcePage: number; createdAt: string }; material: AdminExam; source: AdminExam };
export const getExamBlocks = (handled: boolean, page: number) => request<Paged<ExamBlock>>("GET", `/api/admin/exams/blocks?handled=${handled}&page=${page}`);
export const handleExamBlock = (id: string, allowed: boolean) => request("PUT", `/api/admin/exams/blocks/${id}`, { allowed });
export const getExamSimilarities = (page: number) => request<Paged<ExamSimilarity>>("GET", `/api/admin/exams/similarities?page=${page}`);
export const dismissExamSimilarity = (id: string) => request("PUT", `/api/admin/exams/similarities/${id}/dismissal`);
export const adminExamPageUrl = (id: string, fileId: string, page: number) => `${BASE_URL}/api/admin/exams/${id}/files/${fileId}/pages/${page}`;
export const moderateExam = (id: string, action: "HIDE" | "RESTORE" | "REMOVE") => request("PUT", `/api/admin/exams/${id}/moderation`, { action });

// 학생이 만든 앱·사이트 모음(#182)
export type ShowcaseCategory = "COURSE" | "GRADUATION" | "FACILITY" | "LIFE" | "ETC";
export type ShowcaseStatus = "PENDING" | "APPROVED" | "REJECTED" | "HIDDEN";
export type Showcase = {
  id: string; name: string; summary: string; description: string; category: ShowcaseCategory; maker: string;
  webUrl: string | null; appUrl: string | null; color: string; image: UploadedImage | null;
};
/** ad는 지금 보여 줄 광고 하나다. 노출·클릭은 서비스 id가 아니라 ad.id로 센다 */
export type ShowcaseList = { ad: { id: string; showcase: Showcase } | null; showcases: Showcase[] };
export type ShowcaseInput = Omit<Showcase, "id" | "image"> & { imageFileId: string | null };
export type MyShowcase = { showcase: Showcase; status: ShowcaseStatus; rejectReason: string | null; createdAt: string };
export type ShowcaseAd = { id: string; startsOn: string; endsOn: string; impressionCount: number; clickCount: number; createdBy: string };
export type AdPeriod = Pick<ShowcaseAd, "startsOn" | "endsOn">;
export type AdminShowcase = MyShowcase & { version: number; handledAt: string | null; handledBy: string | null; deletedAt: string | null; ads: ShowcaseAd[] };
export const getShowcases = () => (MOCK ? mockShowcases.getShowcases() : request<ShowcaseList>("GET", "/api/showcases"));
export const getShowcase = (id: string) => (MOCK ? mockShowcases.getShowcase(id) : request<Showcase>("GET", `/api/showcases/${encodeURIComponent(id)}`));
export const addAdImpression = (adId: string) => (MOCK ? mockShowcases.addAdImpression(adId) : request("POST", `/api/showcases/ads/${adId}/impressions`));
export const addAdClick = (adId: string) => (MOCK ? mockShowcases.addAdClick(adId) : request("POST", `/api/showcases/ads/${adId}/clicks`));
export const getMyShowcases = () => (MOCK ? mockShowcases.getMyShowcases() : request<MyShowcase[]>("GET", "/api/me/showcases"));
export const createShowcase = (body: ShowcaseInput) => (MOCK ? mockShowcases.createShowcase(body) : request<MyShowcase>("POST", "/api/me/showcases", body));
export const putShowcase = (id: string, body: ShowcaseInput) => (MOCK ? mockShowcases.putShowcase(id, body) : request<MyShowcase>("PUT", `/api/me/showcases/${encodeURIComponent(id)}`, body));
export const deleteShowcase = (id: string) => (MOCK ? mockShowcases.deleteShowcase(id) : request("DELETE", `/api/me/showcases/${id}`));
export function uploadShowcaseImage(file: File): Promise<UploadedImage> {
  if (MOCK) return mockShowcases.uploadShowcaseImage(file);
  return uploadImage("SHOWCASE_IMAGE", file);
}
function uploadImage(purpose: string, file: File): Promise<UploadedImage> {
  const form = new FormData();
  form.append("purpose", purpose);
  form.append("file", file);
  return request<UploadedImage>("POST", "/api/files", form);
}
const ADMIN_SHOWCASES = "/api/admin/showcases";
/** DELETED는 상태와 상관없이 학생이 지운 것이다 */
export const getAdminShowcases = (status: ShowcaseStatus | "DELETED", page: number): Promise<Paged<AdminShowcase>> =>
  MOCK ? mockShowcases.getAdminShowcases(status, page) : request<Paged<AdminShowcase>>("GET", `${ADMIN_SHOWCASES}?${status === "DELETED" ? "deleted=true" : `status=${status}`}&page=${page}&size=20`);
/** version은 목록에서 받은 값이다. 그사이 신청 내용이 바뀌었으면 409다 */
export const putShowcaseStatus = (id: string, body: { status: ShowcaseStatus; rejectReason: string | null; version: number }) =>
  MOCK ? mockShowcases.putShowcaseStatus(id, body) : request<AdminShowcase>("PUT", `${ADMIN_SHOWCASES}/${id}/status`, body);
export const createShowcaseAd = (id: string, body: AdPeriod) => (MOCK ? mockShowcases.createShowcaseAd(id, body) : request<ShowcaseAd>("POST", `${ADMIN_SHOWCASES}/${id}/ads`, body));
export const putShowcaseAd = (adId: string, body: AdPeriod) => (MOCK ? mockShowcases.putShowcaseAd(adId, body) : request<ShowcaseAd>("PUT", `${ADMIN_SHOWCASES}/ads/${adId}`, body));
export const deleteShowcaseAd = (adId: string) => (MOCK ? mockShowcases.deleteShowcaseAd(adId) : request("DELETE", `${ADMIN_SHOWCASES}/ads/${adId}`));
// 동아리 소개와 모집(#587)
export type ClubDivision = "PERFORMANCE" | "CULTURE" | "VOLUNTEER" | "RELIGION" | "SPORTS" | "ACADEMIC";
export type ClubKind = "CENTRAL" | "CERTIFIED" | "PROVISIONAL" | "SMALL_GROUP";
export type RecruitStatus = "UPCOMING" | "OPEN" | "CLOSED";
export type ClubBasics = { name: string; division: ClubDivision; kind: ClubKind; activity: string; room: string | null };
/** endsOn이 null이면 언제든 지원할 수 있다. 시각("18:30")이 null이면 하루 전체다 */
export type RecruitPeriod = { startsOn: string; startsTime: string | null; endsOn: string | null; endsTime: string | null };
export type ClubRecruit = RecruitPeriod & { status: RecruitStatus };
export type ClubSummary = ClubBasics & { id: string; summary: string | null; logo: UploadedImage | null; recruit: ClubRecruit | null };
export type ClubPostType = "RECRUIT" | "NEWS";
/** 지원을 받는 방법. 세종캠퍼스 지원서, 바깥 링크, 글에 적은 방법 */
export type ClubApplyType = "IN_APP" | "LINK" | "TEXT";
/** PHOTO는 행사의 참석 신청서에만 쓰고 답은 파일의 id다 */
export type RecruitQuestionKind = "SHORT_TEXT" | "LONG_TEXT" | "SINGLE_CHOICE" | "MULTIPLE_CHOICE" | "PHOTO";
/** options는 고르는 질문에만 있고 나머지는 빈 목록이다 */
export type RecruitQuestionInput = { content: string; kind: RecruitQuestionKind; options: string[]; required: boolean };
export type RecruitQuestion = RecruitQuestionInput & { id: string };
type ClubPostFields = { type: ClubPostType; title: string; content: string; startsOn: string | null; endsOn: string | null; /** 시각은 모집 글에만 있다 */ startsTime: string | null; endsTime: string | null; target: string | null; applyMethod: string | null; linkUrl: string | null };
/** hidden은 관리자가 숨긴 글이고 운영진과 관리자에게만 온다. applyType은 모집 글에만, questions는 세종캠퍼스로 받는 글에만 있다 */
export type ClubPost = ClubPostFields & { applyType: ClubApplyType | null; questions: RecruitQuestion[] | null; /** 세종캠퍼스로 받는 모집 글에만 있다 */ recruitProcess: RecruitProcess | null; id: string; recruitStatus: RecruitStatus | null; image: UploadedImage | null; hidden: boolean; createdAt: string };
export type ClubPostInput = ClubPostFields & { imageFileId: string | null; applyType: ClubApplyType | null; questions: RecruitQuestionInput[]; recruitProcess: RecruitProcess | null };
type ClubIntroduction = { description: string | null; meeting: string | null; fee: string | null; channelUrl: string | null };
export type Club = Omit<ClubSummary, "recruit"> & ClubIntroduction & { sourceUrl: string | null; checkedOn: string | null; posts: ClubPost[] };
export type ClubIntroductionInput = ClubIntroduction & { summary: string; logoFileId: string | null };
/** 운영진의 권한: 운영진, 부회장, 회장 */
export type ClubGrade = "STAFF" | "VICE_PRESIDENT" | "PRESIDENT";
export type ClubApplicationStatus = "PENDING" | "APPROVED" | "REJECTED";
export type MyClubs = {
  saved: string[]; /** 내가 부원인 동아리 */ joined: { clubId: string; name: string }[]; /** 가입 승인을 기다리는 동아리 */ waiting: { clubId: string; name: string; requestedAt: string }[]; managed: { clubId: string; name: string; grade: ClubGrade }[];
  /** role은 신청한 권한의 이름이거나, 권한을 고르기 전에 직접 적은 글이다 */
  applications: { id: string; clubId: string; role: string; status: ClubApplicationStatus; rejectReason: string | null; createdAt: string }[];
  /** 다른 운영진이 나에게 동아리를 넘길 때 적는 코드 */
  transferCode: string;
};
const CLUBS = "/api/clubs", MY_CLUBS = "/api/me/clubs", ADMIN_CLUBS = "/api/admin/clubs";
export const getClubs = () => request<ClubSummary[]>("GET", CLUBS);
export const getClub = (id: string) => request<Club>("GET", `${CLUBS}/${encodeURIComponent(id)}`);
export const getMyClubs = () => request<MyClubs>("GET", MY_CLUBS);
export const changeClubSave = (id: string, saved: boolean) => request(saved ? "PUT" : "DELETE", `${MY_CLUBS}/saved/${id}`);
/** 동아리 모집 알림 설정을 읽는 데 쓰는 값만 적는다 */
export type NotificationSettings = { enabled: boolean; domains: { code: string; enabled: boolean; kinds: { code: string; label: string; enabled: boolean }[] }[] };
export const getNotificationSettings = () => request<NotificationSettings>("GET", "/api/me/notifications/settings");
/** 보낸 것만 바뀐다 */
export const changeNotificationSettings = (body: { enabled?: boolean; domains?: Record<string, boolean>; kinds?: Record<string, boolean> }) => request<NotificationSettings>("PATCH", "/api/me/notifications/settings", body);
export const applyClubManager = (body: { clubId: string; grade: ClubGrade; evidence: string }) => request("POST", `${MY_CLUBS}/applications`, body);
export const getManagedClub = (id: string) => request<Club>("GET", `${MY_CLUBS}/${encodeURIComponent(id)}`);
export const putClubIntroduction = (id: string, body: ClubIntroductionInput) => request<Club>("PUT", `${MY_CLUBS}/${id}`, body);
export const transferClub = (id: string, code: string) => request("POST", `${MY_CLUBS}/${id}/transfer`, { code });
/** 부원 명단의 한 줄. grade는 운영진에게만, studentId는 운영진이 볼 때만 있다 */
export type ClubPerson = { id: string; name: string; avatar: AvatarCode; photoUrl: string | null; grade: ClubGrade | null; studentId: string | null; mine: boolean; joinedAt: string };
export type ClubMembers = { managers: ClubPerson[]; members: ClubPerson[] };
/** 넣은 학번, 이미 부원인 학번, 가입하지 않은 학번 */
export type ClubMemberAdded = { added: string[]; already: string[]; unknown: string[] };
export const getClubMembers = (id: string) => request<ClubMembers>("GET", `${MY_CLUBS}/${encodeURIComponent(id)}/members`);
export const addClubMembers = (id: string, studentIds: string[]) => request<ClubMemberAdded>("POST", `${MY_CLUBS}/${id}/members`, { studentIds });
/** rowId가 "me"면 스스로 빠진다 */
export const removeClubMember = (id: string, rowId: string) => request("DELETE", `${MY_CLUBS}/${id}/members/${rowId}`);
/** 동아리의 채팅방. chatRoomId는 대화할 방이고 내가 들어가 있지 않으면 null이다 */
export type ClubChatRoom = { id: string; name: string; memberCount: number; chatRoomId: string | null };
export const getClubChatRooms = (id: string) => request<ClubChatRoom[]>("GET", `${MY_CLUBS}/${encodeURIComponent(id)}/chat-rooms`);
/** 만들고 들어가 대화할 방의 id를 준다 */
export const createClubChatRoom = (id: string, name: string) => request<{ id: string }>("POST", `${MY_CLUBS}/${id}/chat-rooms`, { name });
export const renameClubChatRoom = (id: string, roomId: string, name: string) => request("PUT", `${MY_CLUBS}/${id}/chat-rooms/${roomId}`, { name });
export const deleteClubChatRoom = (id: string, roomId: string) => request("DELETE", `${MY_CLUBS}/${id}/chat-rooms/${roomId}`);
/** 들어가서 대화할 방의 id를 준다 */
export const enterClubChatRoom = (id: string, roomId: string) => request<{ id: string }>("POST", `${MY_CLUBS}/${id}/chat-rooms/${roomId}/chat`);
export const uploadClubImage = (purpose: "CLUB_LOGO" | "CLUB_POST_IMAGE", file: File) => uploadImage(purpose, file);
/** 이름으로 보이는 한 사람. name은 "24학번 컴퓨터공학과 가나다" 꼴이다 */
export type ClubName = { name: string; avatar: AvatarCode; photoUrl: string | null };
/** 부원에게만 보이는 공지. content는 하나를 열 때만 있고, updatedAt은 고친 적이 없으면 null이다. readCount, total, remindedOn은 운영진에게만, unread는 운영진이 하나를 열 때만 온다 */
export type ClubNotice = { id: string; title: string; content: string | null; author: string | null; createdAt: string; updatedAt: string | null; read: boolean; readCount: number | null; total: number | null; remindedOn: string | null; unread: ClubName[] | null };
export type ClubNoticeInput = { title: string; content: string };
/** receipt면 송금 캡처를 받는다 */
export type ClubEventFee = { amount: number; bank: string; accountNumber: string; accountHolder: string; until: string; receipt: boolean };
/** 행사의 참석 신청서. fee가 null이면 참가비를 받지 않는다 */
export type ClubEventForm = { questions: RecruitQuestion[]; fee: ClubEventFee | null };
/** 내지 않음(확인할 캡처가 없음), 확인 전, 캡처를 다시 기다림, 냈음 */
export type ClubPaymentStatus = "UNPAID" | "WAITING" | "AGAIN" | "PAID";
/** reason은 캡처를 다시 올려야 하는 까닭이고, receiptId는 올린 캡처다 */
export type ClubPayment = { status: ClubPaymentStatus; amount: number; reason: string | null; confirmedAt: string | null; receiptId: string | null };
export type FormAnswer = { questionId: string; values: string[] };
/** submittedAt이 null이면 운영진이 취소해 참가비 기록만 남은 것이다 */
export type MyEventApplication = { submittedAt: string | null; answers: FormAnswer[]; payment: ClubPayment | null };
/** 신청했음, 동아리에서 나감, 신청을 취소해 참가비 기록만 있음, 탈퇴해 이름과 참가비 기록만 있음 */
export type ClubApplicantState = "ACTIVE" | "LEFT" | "CANCELED" | "WITHDRAWN";
export type ClubApplicant = { id: string; state: ClubApplicantState; name: string; studentId: string | null; major: string | null; grade: string | null; avatar: AvatarCode | null; photoUrl: string | null; clubName: string | null; submittedAt: string | null; answers: FormAnswer[]; payment: ClubPayment | null };
/** 여는 동아리의 운영진이 보는 신청. collected는 모인 금액, unanswered는 우리 동아리에서 답하지 않은 사람 수다 */
export type ClubEventApplications = { eventId: string; name: string; canceled: boolean; answerOpen: boolean; form: ClubEventForm; collected: number; unanswered: number; remindedOn: string | null; feeRemindedOn: string | null; applicants: ClubApplicant[] };
export type PastEventForm = { eventId: string; name: string; startsAt: string; questions: RecruitQuestion[] };
/** 보고 있는 동아리가 여는 곳인지(HOST), 초대받아 답하기 전인지(PENDING), 함께하는지, 거절했는지 */
export type ClubEventStatus = "HOST" | "PENDING" | "ACCEPTED" | "DECLINED";
export type ClubAttendee = { person: ClubName; clubName: string };
/** answerUntil이 null이면 시작할 때까지 답을 받는다. myAttending은 답하기 전이면 null, counts는 답을 받지 않으면 null이다. clubs는 여는 동아리가 맨 앞이다. people은 운영진이 하나를 열 때만 온다.
 * form이 있으면 신청서로 참석을 받는다. review는 여는 동아리의 운영진이 하나를 열 때만 오고, locked면 신청한 사람이 있어 질문과 금액을 바꿀 수 없다 */
export type ClubEvent = {
  id: string; name: string; place: string | null; startsAt: string; endsAt: string | null; description: string | null; canceled: boolean; answerable: boolean; answerUntil: string | null; answerOpen: boolean; myAttending: boolean | null;
  status: ClubEventStatus; clubs: { clubId: string; name: string; status: ClubEventStatus; attending: number | null }[]; counts: { total: number; attending: number; absent: number } | null; remindedOn: string | null;
  people: Record<"attending" | "absent" | "unanswered", ClubAttendee[]> | null;
  form: ClubEventForm | null; myApplication: MyEventApplication | null; review: { applied: number; waiting: number; locked: boolean } | null;
};
export type ClubEventInput = { name: string; place: string | null; startsAt: string; endsAt: string | null; description: string | null; answerable: boolean; answerUntil: string | null; form: { questions: RecruitQuestionInput[]; fee: ClubEventFee | null } | null };
/** 결과를 볼 수 없으면(resultVisible) count가 null이다. voters는 하나를 열 때만 있고 익명이면 없다. people도 익명이면 운영진에게도 없다 */
export type ClubPoll = {
  id: string; question: string; multiple: boolean; anonymous: boolean; closesAt: string | null; closed: boolean; createdAt: string; total: number; answered: number; resultVisible: boolean;
  options: { id: string; content: string; mine: boolean; count: number | null; voters: ClubName[] | null }[]; remindedOn: string | null; people: Record<"answered" | "unanswered", ClubName[]> | null;
};
export type ClubPollInput = { question: string; options: string[]; multiple: boolean; anonymous: boolean; closesAt: string | null };
/** 동아리에서 내가 할 일. 명부 확인이면 id와 title이 null이다 */
export type ClubTask = { type: /** 회장과 부회장에게만 온다 */ "GUIDE" | "ROSTER_CONFIRM" | "EVENT_INVITATION" | "EVENT_ANSWER" | "POLL_ANSWER"; id: string | null; title: string | null };
/** 부원이 보는 첫머리. grade는 부원이면 null이다. 공지는 최근 것, 행사는 다가오는 것, 투표는 진행 중인 것 몇 개만 온다 */
export type ClubHome = { clubId: string; name: string; grade: ClubGrade | null; memberCount: number; unreadNotices: number; tasks: ClubTask[]; notices: ClubNotice[]; events: ClubEvent[]; polls: ClubPoll[] };
/** 명부의 한 줄. track은 계열이다. enrollmentStatus는 본인이 확인하기 전에는 null, correction은 본인이 남긴 고칠 점, edited는 운영진이 계열과 학과를 고쳤는지, phone은 본인이 아직 적지 않았으면 null이다 */
export type ClubRosterEntry = { id: string; studentId: string; name: string; track: string | null; department: string | null; edited: boolean; grade: ClubGrade | null; confirmed: boolean; enrollmentStatus: string | null; correction: string | null; phone: string | null };
/** excluded는 확인한 뒤 휴학, 졸업, 수료로 빠진 사람이다 */
export type ClubRoster = { summary: { listed: number; unconfirmed: number; corrections: number; excluded: number }; entries: ClubRosterEntry[]; excluded: ClubRosterEntry[]; askedOn: string | null };
export type RecruitDecision = "ACCEPTED" | "REJECTED";
/** 부원을 뽑는 방식: 서류만, 서류에 합격한 학생만 면접, 지원한 학생 모두 면접 */
export type RecruitProcess = "DOCUMENT" | "DOCUMENT_INTERVIEW" | "INTERVIEW";
export type InterviewWindow = { day: string; startsTime: string; endsTime: string };
export type RecruitInterviewInput = { windows: InterviewWindow[]; minutes: number; capacity: number; place: string; answerUntil: string };
/** 운영진이 연 면접. slots는 하나하나의 시작 시간이다 */
export type RecruitInterview = RecruitInterviewInput & { answerOpen: boolean; slots: string[] };
/** 한 명의 면접. available은 답하기 전이면 null, 맞는 시간이 없으면 빈 목록이다. at은 지원자에게는 알린 뒤에만 온다 */
export type InterviewState = { available: string[] | null; note: string | null; at: string | null; sent: boolean; changeReason: string | null; changeKept: boolean };
/** 운영진이 보는 지원서. answers는 하나를 열 때만 있고 답하지 않은 질문은 values가 비어 있다 */
export type RecruitApplication = { id: string; studentId: string; name: string; major: string | null; grade: string | null; avatar: AvatarCode; photoUrl: string | null; submittedAt: string; decision: RecruitDecision | null; memo: string | null; resultSentAt: string | null; answers: { question: RecruitQuestion; values: string[] }[] | null; /** decision은 이것이 참이면 최종 결과다 */ documentPassed: boolean; withdrawn: boolean; interview: InterviewState };
/** readyAccepted와 readyRejected는 정했지만 결과를 보내지 않은 수다 */
export type RecruitApplications = { postId: string; title: string; startsOn: string; startsTime: string | null; endsOn: string | null; endsTime: string | null; summary: { total: number; undecided: number; readyAccepted: number; readyRejected: number; sent: number }; applications: RecruitApplication[]; process: RecruitProcess; /** 면접 시간을 열기 전이면 null */ interview: RecruitInterview | null };

/** 초대 링크가 없으면 path가 null이다. closedBy는 가입 신청 받기를 끈 까닭(사람이 껐거나 열린 모집이 없어서)이고, 받고 있으면 null이다. changesAt은 모집에 맞춰 저절로 켜지거나 꺼질 때다 */
export type ClubInvite = { path: string | null; closedBy: "MANUAL" | "RECRUIT_END" | null; changesAt: string | null };
/** 승인을 기다리는 신청. accepting은 링크가 있고 새 신청을 받는지, rejectReason은 거절할 때 미리 채울 글이다 */
export type ClubJoinRequests = { accepting: boolean; rejectReason: string; requests: { id: string; studentId: string; name: string; major: string | null; requestedAt: string }[] };
/** 운영진이 하는 일. 관리자의 주소는 앞부분만 다르다 */
const clubApiOf = (root: string) => {
  const at = (...parts: string[]) => [root, ...parts.map(encodeURIComponent)].join("/");
  return {
    getNotices: (club: string, page: number) => request<Paged<ClubNotice>>("GET", `${at(club, "notices")}?page=${page}`),
    getNotice: (club: string, id: string) => request<ClubNotice>("GET", at(club, "notices", id)),
    createNotice: (club: string, body: ClubNoticeInput) => request<{ id: string }>("POST", at(club, "notices"), body),
    updateNotice: (club: string, id: string, body: ClubNoticeInput) => request("PUT", at(club, "notices", id), body),
    deleteNotice: (club: string, id: string) => request("DELETE", at(club, "notices", id)),
    getEvents: (club: string, past: boolean, page: number) => request<Paged<ClubEvent>>("GET", `${at(club, "events")}?past=${past}&page=${page}`),
    getEvent: (club: string, id: string) => request<ClubEvent>("GET", at(club, "events", id)),
    createEvent: (club: string, body: ClubEventInput) => request<{ id: string }>("POST", at(club, "events"), body),
    updateEvent: (club: string, id: string, body: ClubEventInput) => request("PUT", at(club, "events", id), body),
    cancelEvent: (club: string, id: string) => request("POST", at(club, "events", id, "cancel")),
    deleteEvent: (club: string, id: string) => request("DELETE", at(club, "events", id)),
    inviteClubs: (club: string, id: string, clubIds: string[]) => request("POST", at(club, "events", id, "clubs"), { clubIds }),
    removeEventClub: (club: string, id: string, invited: string) => request("DELETE", at(club, "events", id, "clubs", invited)),
    /** accepted가 거짓이면 거절하거나, 함께하던 행사에서 빠진다 */
    answerInvitation: (club: string, id: string, accepted: boolean) => request("PUT", at(club, "events", id, "invitation"), { accepted }),
    /** 다시 쓸 수 있는 지난 신청서 */
    getPastForms: (club: string) => request<PastEventForm[]>("GET", at(club, "events", "forms")),
    getApplicants: (club: string, event: string) => request<ClubEventApplications>("GET", at(club, "events", event, "applications")),
    applicantsFileUrl: (club: string, event: string) => `${BASE_URL}${at(club, "events", event, "applications", "download")}`,
    /** 신청에 붙은 송금 캡처나 사진 */
    applicantFileUrl: (club: string, event: string, id: string, file: string) => `${BASE_URL}${at(club, "events", event, "applications", id, "files", file)}`,
    /** WAITING이면 냈다고 표시한 것을 되돌린다. reason은 AGAIN일 때 보낸다 */
    changePayment: (club: string, event: string, id: string, status: Exclude<ClubPaymentStatus, "UNPAID">, reason?: string) => request("PUT", at(club, "events", event, "applications", id, "payment"), { status, reason: reason ?? null }),
    cancelApplicant: (club: string, event: string, id: string) => request("DELETE", at(club, "events", event, "applications", id)),
    /** 참가비를 내지 않은 사람에게 하루 한 번 다시 알린다 */
    remindFee: (club: string, event: string) => request<{ reminded: number }>("POST", at(club, "events", event, "applications", "remind")),
    getPolls: (club: string, page: number) => request<Paged<ClubPoll>>("GET", `${at(club, "polls")}?page=${page}`),
    getPoll: (club: string, id: string) => request<ClubPoll>("GET", at(club, "polls", id)),
    createPoll: (club: string, body: ClubPollInput) => request<{ id: string }>("POST", at(club, "polls"), body),
    updatePoll: (club: string, id: string, body: ClubPollInput) => request("PUT", at(club, "polls", id), body),
    closePoll: (club: string, id: string) => request("POST", at(club, "polls", id, "close")),
    deletePoll: (club: string, id: string) => request("DELETE", at(club, "polls", id)),
    /** 아직 읽지 않았거나 답하지 않은 사람에게 하루 한 번 다시 알린다 */
    remind: (club: string, kind: "notices" | "events" | "polls", id: string) => request<{ reminded: number }>("POST", at(club, kind, id, "remind")),
    getRoster: (club: string) => request<ClubRoster>("GET", at(club, "roster")),
    rosterFileUrl: (club: string) => `${BASE_URL}${at(club, "roster", "download")}`,
    askRoster: (club: string) => request<{ asked: number }>("POST", at(club, "roster", "ask")),
    editRoster: (club: string, id: string, body: { track: string; department: string | null }) => request("PUT", at(club, "roster", id), body),
    resetRoster: (club: string, id: string) => request("DELETE", at(club, "roster", id, "edit")),
    resolveCorrection: (club: string, id: string) => request("DELETE", at(club, "roster", id, "correction")),
    /** 회장으로 정하면 회장을 넘기는 것이다 */
    changeManager: (club: string, id: string, grade: ClubGrade) => request("PUT", at(club, "managers", id), { grade }),
    getInvite: (club: string) => request<ClubInvite>("GET", at(club, "invite")),
    /** 가입 신청 받기를 켜고 끈다. 링크는 그대로다 */
    changeAccepting: (club: string, accepting: boolean) => request("PUT", at(club, "invite", "accepting"), { accepting }),
    getJoinRequests: (club: string) => request<ClubJoinRequests>("GET", at(club, "join-requests")),
    approveJoin: (club: string, ids: string[]) => request<{ handled: number }>("POST", at(club, "join-requests", "approve"), { ids }),
    /** reason을 비우면 기본 글을 보낸다 */
    rejectJoin: (club: string, ids: string[], reason: string) => request<{ handled: number }>("POST", at(club, "join-requests", "reject"), { ids, reason }),
    createInvite: (club: string) => request<ClubInvite>("POST", at(club, "invite")),
    deleteInvite: (club: string) => request("DELETE", at(club, "invite")),
    /** postId가 null이면 새 글이다 */
    savePost: (club: string, postId: string | null, body: ClubPostInput) => request(postId ? "PUT" : "POST", postId ? at(club, "posts", postId) : at(club, "posts"), body),
    deletePost: (club: string, postId: string) => request("DELETE", at(club, "posts", postId)),
    getApplications: (club: string, post: string) => request<RecruitApplications>("GET", at(club, "recruits", post, "applications")),
    getApplication: (club: string, post: string, id: string) => request<RecruitApplication>("GET", at(club, "recruits", post, "applications", id)),
    applicationsFileUrl: (club: string, post: string) => `${BASE_URL}${at(club, "recruits", post, "applications", "download")}`,
    /** null이면 정한 것을 되돌린다 */
    decide: (club: string, post: string, id: string, decision: RecruitDecision | null) => request("PUT", at(club, "recruits", post, "applications", id, "decision"), { decision }),
    changeMemo: (club: string, post: string, id: string, memo: string) => request("PUT", at(club, "recruits", post, "applications", id, "memo"), { memo }),
    /** message는 합격한 학생에게만 보인다 */
    sendResults: (club: string, post: string, message: string) => request<{ accepted: number; rejected: number }>("POST", at(club, "recruits", post, "applications", "send"), { message }),
    /** 면접 시간을 열거나 고친다 */
    saveInterview: (club: string, post: string, body: RecruitInterviewInput) => request("PUT", at(club, "recruits", post, "interview"), body),
    /** 아직 답하지 않은 학생에게 하루 한 번 다시 묻는다 */
    remindInterview: (club: string, post: string) => request("POST", at(club, "recruits", post, "interview", "remind")),
    planInterview: (club: string, post: string) => request("POST", at(club, "recruits", post, "interview", "plan")),
    confirmInterview: (club: string, post: string) => request("POST", at(club, "recruits", post, "interview", "confirm")),
    /** 이미 알린 학생이면 바로 다시 알린다 */
    moveInterview: (club: string, post: string, id: string, time: string) => request("PUT", at(club, "recruits", post, "applications", id, "interview"), { at: time }),
    keepInterview: (club: string, post: string, id: string) => request("POST", at(club, "recruits", post, "applications", id, "interview", "keep")),
  };
};
export const clubApi = clubApiOf(MY_CLUBS);
/** changeManager의 id는 명단의 줄이 아니라 회원이다 */
export const adminClubApi = {
  ...clubApiOf(ADMIN_CLUBS),
  /** 비우면 지운다. 본인이 확인했는지는 그대로다 */
  changeRosterPhone: (club: string, id: string, phone: string | null) => request("PUT", `${ADMIN_CLUBS}/${encodeURIComponent(club)}/roster/${id}/phone`, { phone }),
};
/** 세종캠퍼스가 회장단에게 보낸 안내. content는 하나를 열 때만 있다 */
export type ClubGuide = { id: string; title: string; content: string | null; createdAt: string; read: boolean };
export const getClubGuides = (club: string, page: number) => request<Paged<ClubGuide>>("GET", `${MY_CLUBS}/${encodeURIComponent(club)}/guides?page=${page}`);
/** 열면 읽은 것으로 남는다 */
export const getClubGuide = (club: string, id: string) => request<ClubGuide>("GET", `${MY_CLUBS}/${encodeURIComponent(club)}/guides/${encodeURIComponent(id)}`);

// 관리자가 동아리 회장단에게 하는 일(#1008)
/** clubIds가 null이면 모든 동아리다 */
export type ClubAudience = { presidentOnly: boolean; clubIds: string[] | null };
/** emptyClubCount는 받을 사람이 없는 동아리 수다 */
export type ClubAudienceCount = { clubCount: number; emptyClubCount: number; memberCount: number };
/** clubs가 null이면 모든 동아리다. total은 지금의 회장단이라 보낼 때와 다를 수 있다. unread는 하나를 열 때만 있다 */
export type AdminClubGuide = { id: string; title: string; content: string; presidentOnly: boolean; clubs: string[] | null; sentBy: string; createdAt: string; readCount: number; total: number; remindedOn: string | null; unread: { name: string; clubs: string }[] | null };
/** 대화는 chatRoomId로 관리자의 채팅 API에서 읽는다 */
export type ClubLeaderRoom = { id: string; chatRoomId: string; name: string; presidentOnly: boolean; clubs: string[] | null; memberCount: number; unreadCount: number; closed: boolean; lastMessageAt: string };
const CLUB_LEADERS = "/api/admin/club-leaders";
export const clubLeaderApi = {
  count: (audience: ClubAudience) => request<ClubAudienceCount>("POST", `${CLUB_LEADERS}/audience`, audience),
  getGuides: (page: number) => request<Paged<AdminClubGuide>>("GET", `${CLUB_LEADERS}/guides?page=${page}`),
  getGuide: (id: string) => request<AdminClubGuide>("GET", `${CLUB_LEADERS}/guides/${encodeURIComponent(id)}`),
  sendGuide: (body: { title: string; content: string; audience: ClubAudience }) => request<{ id: string }>("POST", `${CLUB_LEADERS}/guides`, body),
  remindGuide: (id: string) => request<{ reminded: number }>("POST", `${CLUB_LEADERS}/guides/${id}/remind`),
  deleteGuide: (id: string) => request("DELETE", `${CLUB_LEADERS}/guides/${id}`),
  getRooms: () => request<ClubLeaderRoom[]>("GET", `${CLUB_LEADERS}/rooms`),
  getRoom: (id: string) => request<ClubLeaderRoom>("GET", `${CLUB_LEADERS}/rooms/${encodeURIComponent(id)}`),
  createRoom: (body: { name: string; audience: ClubAudience }) => request<ClubLeaderRoom>("POST", `${CLUB_LEADERS}/rooms`, body),
  /** 다시 보낼 때 같은 clientMessageId를 쓰면 한 번만 저장한다 */
  send: (id: string, body: { clientMessageId: string; content: string }) => request("POST", `${CLUB_LEADERS}/rooms/${id}/messages`, body),
  read: (id: string, seq: number) => request("PUT", `${CLUB_LEADERS}/rooms/${id}/read`, { seq }),
  closeRoom: (id: string) => request("POST", `${CLUB_LEADERS}/rooms/${id}/close`),
};

export const answerClubEvent = (club: string, id: string, attending: boolean) => request("PUT", `${MY_CLUBS}/${club}/events/${id}/answer`, { attending });
/** 참석 신청서를 내거나(edit이면) 고친다. receiptId는 송금 캡처다 */
export const sendEventForm = (club: string, id: string, body: { answers: FormAnswer[]; receiptId: string | null }, edit: boolean) => request(edit ? "PUT" : "POST", `${MY_CLUBS}/${club}/events/${id}/application`, body);
export const cancelEventForm = (club: string, id: string) => request("DELETE", `${MY_CLUBS}/${club}/events/${id}/application`);
/** 송금 캡처만 올리거나 바꾼다. 답하는 기한이 지나도 된다 */
export const changeEventReceipt = (club: string, id: string, receiptId: string) => request("PUT", `${MY_CLUBS}/${club}/events/${id}/application/receipt`, { receiptId });
/** 고른 보기 전부를 보낸다. 비어 있으면 고른 것을 취소한다 */
export const answerClubPoll = (club: string, id: string, optionIds: string[]) => request(optionIds.length ? "PUT" : "DELETE", `${MY_CLUBS}/${club}/polls/${id}/answer`, optionIds.length ? { optionIds } : undefined);
export const getClubHome = (club: string) => request<ClubHome>("GET", `${MY_CLUBS}/${encodeURIComponent(club)}/home`);
export const getClubHomes = () => request<ClubHome[]>("GET", `${MY_CLUBS}/home`);
/** rowId가 "me"면 스스로 그만둔다 */
export const removeClubManager = (club: string, rowId: string) => request("DELETE", `${MY_CLUBS}/${club}/managers/${rowId}`);
/** suggestedPhone은 저장한 phone이 없을 때 미리 채울, 내가 다른 동아리 명부에 적은 번호다 */
export type MyClubRoster = { clubName: string; studentId: string; name: string; track: string | null; department: string | null; enrollmentStatus: string | null; confirmed: boolean; correction: string | null; phone: string | null; suggestedPhone: string | null };
export const getMyClubRoster = (club: string) => request<MyClubRoster>("GET", `${MY_CLUBS}/${encodeURIComponent(club)}/roster/me`);
/** 확인한 뒤에 전화번호만 고칠 때도 부른다 */
export const confirmClubRoster = (club: string, phone: string) => request("PUT", `${MY_CLUBS}/${club}/roster/me/confirmation`, { phone });
export const correctClubRoster = (club: string, message: string) => request("PUT", `${MY_CLUBS}/${club}/roster/me/correction`, { message });
/** 초대 링크를 연 학생이 보는 동아리. joined는 이미 부원이거나 운영진인지, accepting은 지금 가입 신청을 받는지, request는 기다리거나 거절된 내 신청이다 */
export type ClubInvitation = { clubId: string; name: string; logo: UploadedImage | null; joined: boolean; accepting: boolean; opensAt: string | null; request: { status: "PENDING" | "REJECTED"; rejectReason: string | null; requestedAt: string } | null };
export const getClubInvitation = (code: string) => request<ClubInvitation>("GET", `${MY_CLUBS}/invitation?code=${encodeURIComponent(code)}`);
export const requestJoin = (code: string) => request<ClubInvitation>("POST", `${MY_CLUBS}/invitation`, { code });
/** 링크 없이 보는 내 신청. 결과 알림에서 연다 */
export const getMyJoin = (club: string) => request<ClubInvitation>("GET", `${MY_CLUBS}/${encodeURIComponent(club)}/join-request`);
/** 거절된 뒤 링크 없이 다시 신청한다 */
export const requestJoinAgain = (club: string) => request<ClubInvitation>("POST", `${MY_CLUBS}/${encodeURIComponent(club)}/join-request`);
export const cancelJoin = (club: string) => request("DELETE", `${MY_CLUBS}/${club}/join-request`);
export type RecruitAnswer = { questionId: string; values: string[] };
/** 지원하는 학생이 보는 지원서. applicant는 운영진에게 함께 보이는 내 정보, application은 내기 전이면 null이다. result는 결과를 보내기 전에는 늘 null이다 */
export type RecruitForm = {
  clubId: string; clubName: string; postId: string; title: string; startsOn: string; startsTime: string | null; endsOn: string | null; endsTime: string | null; recruitStatus: RecruitStatus; questions: RecruitQuestion[];
  applicant: { studentId: string; name: string; major: string | null; grade: string | null }; joined: boolean; canApply: boolean;
  application: { id: string; answers: RecruitAnswer[]; submittedAt: string; result: RecruitDecision | null; resultSentAt: string | null; canEdit: boolean; canCancel: boolean;
    documentPassed: boolean; withdrawn: boolean; canWithdraw: boolean; /** 합격과 함께 받은 말 */ message: string | null; interview: InterviewState; /** 면접할 차례이고 시간이 열렸을 때만 있다 */ schedule: RecruitInterview | null } | null;
  process: RecruitProcess;
};
export type MyRecruit = { id: string; clubId: string; clubName: string; postId: string; title: string; endsOn: string | null; endsTime: string | null; recruitStatus: RecruitStatus; submittedAt: string; result: RecruitDecision | null; resultSentAt: string | null; documentPassed: boolean; withdrawn: boolean; /** 면접할 수 있는 시간을 골라야 한다 */ answerNeeded: boolean; interviewAt: string | null };
export const getMyRecruits = () => request<MyRecruit[]>("GET", `${MY_CLUBS}/recruits`);
export const getRecruitForm = (club: string, post: string) => request<RecruitForm>("GET", `${MY_CLUBS}/${encodeURIComponent(club)}/recruits/${encodeURIComponent(post)}`);
/** edit이면 낸 지원서를 고친다 */
export const sendRecruitForm = (club: string, post: string, answers: RecruitAnswer[], edit: boolean) => request(edit ? "PUT" : "POST", `${MY_CLUBS}/${club}/recruits/${post}/application`, { answers });
export const answerInterview = (club: string, post: string, slots: string[], note: string | null) => request("PUT", `${MY_CLUBS}/${club}/recruits/${post}/application/availability`, { slots, note });
export const askInterviewChange = (club: string, post: string, reason: string) => request("POST", `${MY_CLUBS}/${club}/recruits/${post}/application/interview-change`, { reason });
export const withdrawRecruit = (club: string, post: string) => request("POST", `${MY_CLUBS}/${club}/recruits/${post}/application/withdrawal`);
export const cancelRecruitForm = (club: string, post: string) => request("DELETE", `${MY_CLUBS}/${club}/recruits/${post}/application`);
export type AdminClub = { club: Club; managers: { id: string; memberId: string; studentId: string; name: string; grade: ClubGrade }[]; members: { id: string; memberId: string; studentId: string; name: string; major: string | null; joinedAt: string }[]; deletedPosts: { post: Club["posts"][number]; deletedAt: string }[] };
/** grade가 null이면 권한을 고르기 전에 낸 신청이고 role이 직접 적은 글이다. presidentName은 지금 회장이다 */
export type ClubApplicationRow = { id: string; clubId: string; clubName: string; studentId: string; memberName: string; major: string | null; role: string; grade: ClubGrade | null; presidentName: string | null; evidence: string; createdAt: string };
export const getAdminClub = (id: string) => request<AdminClub>("GET", `${ADMIN_CLUBS}/${id}`);
export const saveAdminClub = (id: string | null, body: ClubBasics) => request<AdminClub>(id ? "PUT" : "POST", id ? `${ADMIN_CLUBS}/${id}` : ADMIN_CLUBS, body);
export const getClubApplications = () => request<ClubApplicationRow[]>("GET", `${ADMIN_CLUBS}/applications`);
export const putClubApplicationStatus = (id: string, body: { status: ClubApplicationStatus; grade: ClubGrade | null; rejectReason: string | null }) => request("PUT", `${ADMIN_CLUBS}/applications/${id}/status`, body);
export const deleteClubManager = (id: string, memberId: string) => request("DELETE", `${ADMIN_CLUBS}/${id}/managers/${memberId}`);
export const addAdminClubMembers = (id: string, studentIds: string[]) => request<ClubMemberAdded>("POST", `${ADMIN_CLUBS}/${id}/members`, { studentIds });
export const removeAdminClubMember = (id: string, memberId: string) => request("DELETE", `${ADMIN_CLUBS}/${id}/members/${memberId}`);
export const getAdminMemberClubs = (memberId: string) => request<Pick<MyClubs, "joined" | "managed">>("GET", `${ADMIN_CLUBS}/members/${encodeURIComponent(memberId)}`);
export const putClubPostHidden = (postId: string, hidden: boolean) => request("PUT", `${ADMIN_CLUBS}/posts/${postId}/hidden`, { hidden });
// 크레딧 충전(#334). test면 시험용 키라 실제로 돈이 나가지 않는다.
export type CreditProduct = "SMALL" | "MEDIUM" | "LARGE";
export type PaymentStatus = "READY" | "PAID" | "REFUNDING" | "REFUNDED";
export type Charge = {
  enabled: boolean; test: boolean;
  products: { code: CreditProduct; label: string; price: number; credit: number; recommended: boolean }[];
  /** refundableAmount는 지금 환불하면 돌려받는 돈이고, 환불할 수 없으면 0이다. */
  payments: { id: string; label: string; amount: number; credit: number; status: PaymentStatus; paidAt: string; refundableAmount: number; refundAmount: number }[];
};
export type AdminPayment = { id: string; memberId: string | null; name: string | null; studentId: string | null; product: CreditProduct; amount: number; credit: number; status: PaymentStatus; paidAt: string; refundAmount: number; refundCredit: number; refundBy: string | null; refundedAt: string | null };
export type ProductSales = { product: CreditProduct; count: number; amount: number; refundAmount: number };
export const getCharge = () => request<Charge>("GET", "/api/payments");
export const createOrder = (product: CreditProduct) => request<{ orderId: string; amount: number; orderName: string; clientKey: string; customerKey: string }>("POST", "/api/payments/orders", { product });
export const confirmPayment = (body: { orderId: string; paymentKey: string; amount: number }) => request("POST", "/api/payments/confirm", body);
export const refundPayment = (id: string) => request("POST", `/api/payments/${id}/refund`);
export const getAdminPayments = (page: number) => request<Paged<AdminPayment>>("GET", `/api/admin/payments?page=${page}`);
export const getProductSales = () => request<ProductSales[]>("GET", "/api/admin/payments/sales");
export const refundPaymentByAdmin = (id: string) => request("POST", `/api/admin/payments/${id}/refund`);

async function send(method: string, path: string, body?: unknown): Promise<Response> {
  let response: Response;
  // 파일을 올릴 때의 Content-Type은 브라우저가 정한다
  const json = body !== undefined && !(body instanceof FormData);
  try {
    response = await fetch(`${BASE_URL}${path}`, {
      method, credentials: "include",
      headers: json ? { "Content-Type": "application/json" } : undefined,
      body: json ? JSON.stringify(body) : (body as FormData | undefined),
    });
  } catch {
    throw new ApiError(503, "NO_SERVER", OFFLINE);
  }
  if (!response.ok) {
    // 앞단(프록시)이 낸 오류는 JSON이 아닐 수 있다
    const error = await response.json().catch(() => null);
    const failure = new ApiError(response.status, error?.reason ?? "NO_SERVER", error?.message ?? OFFLINE, Number(response.headers.get("Retry-After")) || undefined);
    if (isSignedOut(path, failure)) dispatchEvent(new Event(SIGNED_OUT));
    throw failure;
  }
  return response;
}
async function request<T = void>(method: string, path: string, body?: unknown): Promise<T> {
  const text = await (await send(method, path, body)).text();
  return (text ? JSON.parse(text) : undefined) as T;
}

/** captchaToken은 고정 응답에서만 쓴다. 서버에는 사람 확인이 없다. */
export const login = (studentId: string, password: string, captchaToken?: string) =>
  MOCK ? mock.login(studentId, password, captchaToken) : request<LoginResult>("POST", "/api/auth/login", { studentId, password });
export const signup = (ticket: string, agreed: boolean, interests: string[], careerGoal: string, profile?: Partial<Profile>, inviteCode?: string) =>
  MOCK ? mock.signup(ticket, agreed, interests, careerGoal, profile) : request("POST", "/api/auth/signup", { ticket, agreed, interests, careerGoal, profile, inviteCode }).then(() => {});
export const logout = () => (MOCK ? mock.logout() : request("POST", "/api/auth/logout"));
export const withdraw = () => (MOCK ? mock.withdraw() : request("DELETE", "/api/me"));
/** 로그인하지 않았으면 null. */
export const getMe = (): Promise<Me | null> =>
  MOCK ? mock.getMe() : request<Me>("GET", "/api/me").catch((err) => {
    if (err instanceof ApiError && err.status === 401) return null;
    throw err;
  });
export const getSaves = (): Promise<SaveCard[]> =>
  MOCK ? mock.getSaves() : request<{ notice: DocumentCard; savedAt: string }[]>("GET", "/api/me/saves").then((rows) => rows.map(({ notice, savedAt }) => ({ ...notice, savedAt })));
/** 저장이 바뀐 뒤 window에 나는 이벤트. 홈의 내 지식이 다시 받는다. */
export const SAVES_CHANGED = "cg-saves-changed";
const announceSaves = () => { dispatchEvent(new Event(SAVES_CHANGED)); };
export const putSave = (documentId: string): Promise<void> => (MOCK ? mock.putSave(documentId) : request("PUT", `/api/me/saves/${documentId}`)).then(announceSaves);
export const deleteSave = (documentId: string): Promise<void> => (MOCK ? mock.deleteSave(documentId) : request("DELETE", `/api/me/saves/${documentId}`)).then(announceSaves);
// 서버는 행사와 건물별 공지만 준다. 건물 모양은 lib/buildings.ts의 고정 자료이고 건물 이름으로 잇는다(id도 이름이다)
type ServerEvent = { notice: DocumentCard; buildings: string[]; start: string; end: string | null; timeKnown: boolean };
const buildingRef = (name: string): BuildingRef => ({ id: name, name });
const buildingNotices = (name: string) => request<DocumentCard[]>("GET", `/api/campus/buildings/${encodeURIComponent(name)}/notices`);
// 진행 중과 다가오는 행사를 서울의 지금 시각으로 가른다. 날짜만 있는 시작일은 그날 0시부터 진행 중이다
async function campusEvents(): Promise<CampusMapData["events"]> {
  const [rows, me] = await Promise.all([request<ServerEvent[]>("GET", "/api/campus/events"), getMe()]);
  const known = new Set(ROWS.map((b) => b.name)), mine = new Set(me?.interests.map((i) => i.code));
  // 캠퍼스 건물을 찾지 못한 행사는 지도에 넣지 않는다
  const events = rows.flatMap(({ notice, buildings, ...when }) => {
    const [building, ...alsoAt] = buildings.filter((n) => known.has(n)).map(buildingRef);
    return building ? [{ ...notice, ...when, building, alsoAt, mine: mine.has(notice.category) }] : [];
  });
  const now = new Date().toLocaleString("sv-SE", { timeZone: "Asia/Seoul" }).replace(" ", "T").slice(0, 16);
  return { now: events.filter((e) => e.start <= now), upcoming: events.filter((e) => e.start > now) };
}
const isAt = (e: CampusEvent, name: string) => e.building.name === name || e.alsoAt.some((b) => b.name === name);
// 건물은 고정 자료라 서버가 실패해도 행사와 공지 수 없이 그린다
export function campusBuildings(events: CampusMapData["events"] = { now: [], upcoming: [] }, notices = new Map<string, number>()): CampusBuilding[] {
  const all = [...events.now, ...events.upcoming];
  return ROWS.map((row, i) => ({
    id: row.name || `building-${i}`, ...shapeRow(row),
    now: events.now.filter((e) => isAt(e, row.name)).length, upcoming: events.upcoming.filter((e) => isAt(e, row.name)).length,
    notices: notices.get(row.name) ?? 0, mine: all.some((e) => e.mine && isAt(e, row.name)),
  }));
}
async function loadCampusMap(): Promise<CampusMapData> {
  const [events, counts] = await Promise.all([campusEvents(), request<{ name: string; noticeCount: number }[]>("GET", "/api/campus/buildings")]);
  return { boundary: [], buildings: campusBuildings(events, new Map(counts.map((c) => [c.name, c.noticeCount]))), events };
}
/** 커뮤니티. 작성자는 서버가 이름을 가려서 보내고, 이름을 가린 글에는 누구인지 알 수 있는 값이 오지 않는다. */
export type AuthorDisplay = "ANONYMOUS" | "PARTIAL" | "FULL";
/** 커뮤니티의 공간. 게시판은 공간 하나에 들어간다 */
export type BoardSpace = "UNIVERSITY" | "GRADUATE" | "FRESHMAN";
export type Board = { id: string; name: string; description: string; /** 내가 글을 쓸 수 있다. 새내기 게시판은 그해에 입학한 학번만 쓴다 */ writable: boolean; /** 책 장터처럼 공간을 정하지 않은 게시판은 null이다 */ space: BoardSpace | null; /** 공간 안에서 보일 짧은 이름. name은 "대학원 자유"처럼 전체 이름이다 */ topic: string | null };
export type PostSummary = { id: string; boardId: string; boardName: string; title: string; preview: string; author: string; likeCount: number; commentCount: number; createdAt: string;
  fileCount: number; /** 붙인 파일 가운데 첫 사진 */ imageId: string | null;
};
/** 글에 붙인 파일 */
export type Attachment = { id: string; originalName: string; contentType: string; sizeBytes: number; url?: string | null };
/** authorProfileId는 이름을 공개하고 쓴 작성자가 프로필도 공개했을 때만 있다. */
export type Post = Omit<PostSummary, "preview" | "fileCount" | "imageId"> & { authorProfileId: string | null; files: Attachment[]; content: string; authorDisplay: AuthorDisplay; mine: boolean; liked: boolean; scrapped: boolean; scrapCount: number };
/** deleted면 답글만 남은 자리라 author와 content가 null이다. */
export type Comment = {
  id: string; author: string | null; authorProfileId: string | null; postAuthor: boolean; content: string | null; deleted: boolean; mine: boolean; liked: boolean; likeCount: number;
  createdAt: string; replies: Comment[];
};
export type MyComment = { id: string; postId: string; postTitle: string; content: string; createdAt: string };
export type CommunityNotification = { id: string; type: "COMMENT" | "REPLY"; postId: string; postTitle: string; author: string; content: string; read: boolean; createdAt: string };
export type Block = { id: string; author: string; createdAt: string };
export type ReportReason = "ABUSE" | "SEXUAL" | "SPAM" | "PRIVACY" | "PROHIBITED_TRADE" | "OTHER";
export type PageOf<T> = { content: T[]; page: { totalElements: number } };
/** 좋아요, 신고, 차단하는 대상 */
export type CommunityTarget = { kind: "posts" | "comments" | "feedPosts" | "feedComments" | "stories" | "members" | "accounts" | "shopReviews" | "storyAnswers"; id: string };
type PostBody = { boardId: string; title: string; content: string; fileIds: string[] };
const COMMUNITY = "/api/community", FEED = "/api/feed", STORIES = "/api/stories";
const OFFICIAL = "/api/official-accounts";
const SHOPS = "/api/shops", SHOP_REVIEWS = "/api/shop-reviews";
const TARGETS: Record<CommunityTarget["kind"], string> = { posts: `${COMMUNITY}/posts`, comments: `${COMMUNITY}/comments`, feedPosts: `${FEED}/posts`, feedComments: `${FEED}/comments`, stories: STORIES, members: `${FEED}/members`, accounts: OFFICIAL, shopReviews: SHOP_REVIEWS, storyAnswers: `${STORIES}/answers` };
const targetPath = ({ kind, id }: CommunityTarget) => `${TARGETS[kind]}/${encodeURIComponent(id)}`;
export const consentCommunity = () => (MOCK ? mock.consentCommunity() : request("PUT", `${COMMUNITY}/consent`));
export const getBoards = () => request<Board[]>("GET", `${COMMUNITY}/boards`);
/** 글 목록에서 볼 곳. 둘 다 없으면 전체다 */
export type PostScope = { space?: BoardSpace | null; board?: string | null };
export function getPosts({ space, board }: PostScope, query: string, page: number, size = 20) {
  const params = new URLSearchParams({ page: String(page), size: String(size) });
  if (space) params.set("space", space);
  if (board) params.set("boardId", board);
  if (query) params.set("query", query);
  return request<PageOf<PostSummary>>("GET", `${COMMUNITY}/posts?${params}`);
}
/** 글자로는 맞지 않지만 뜻이 비슷한 글. 가까운 순서로 10개까지이고, AI가 답하지 못하면 비어 있다. 장터와 연구실 모집도 같다 */
export const getSimilarPosts = ({ space, board }: PostScope, query: string) =>
  request<PostSummary[]>("GET", `${COMMUNITY}/posts/similar?${new URLSearchParams({ query, ...(space && { space }), ...(board && { boardId: board }) })}`);
/** 이번 주 인기 글. space를 주면 그 공간에서, excludeId를 주면 그 글을 빼고 찾는다 */
export function getPopularPosts({ space, excludeId }: { space?: BoardSpace; excludeId?: string } = {}) {
  const params = new URLSearchParams({ ...(space && { space }), ...(excludeId && { excludeId }) });
  return request<PostSummary[]>("GET", `${COMMUNITY}/posts/popular?${params}`);
}
export const getMyPosts = () => request<PageOf<PostSummary>>("GET", `${COMMUNITY}/posts/mine?size=100`);
/** 스크랩한 글. 최근에 스크랩한 순서다 */
export const getScraps = () => request<PageOf<PostSummary>>("GET", `${COMMUNITY}/posts/scraps?size=100`);
export const getMyComments = () => request<PageOf<MyComment>>("GET", `${COMMUNITY}/comments/mine?size=100`);
export const getPost = (id: string) => request<Post>("GET", `${COMMUNITY}/posts/${encodeURIComponent(id)}`);
export const createPost = (body: PostBody & { authorDisplay: AuthorDisplay }) => request<{ id: string }>("POST", `${COMMUNITY}/posts`, body).then(markPosted);
export const putPost = (id: string, body: PostBody) => request("PUT", `${COMMUNITY}/posts/${id}`, body);
export type FilePurpose = "COMMUNITY_ATTACHMENT" | "EXAM_MATERIAL" | "CHAT_IMAGE" | "CHAT_FILE" | "INQUIRY_IMAGE" | "FEED_IMAGE" | "STORY_IMAGE" | "CLUB_EVENT_RECEIPT" | "CLUB_EVENT_PHOTO" | "STUDENT_NEWS_POSTER" | "SHOP_DEAL_IMAGE" | "SHOP_REVIEW_IMAGE" | "QUIZ_IMAGE";
export function uploadAttachment(file: File, purpose: FilePurpose = "COMMUNITY_ATTACHMENT") {
  const body = new FormData();
  body.set("purpose", purpose);
  body.set("file", file);
  return request<Attachment>("POST", "/api/files", body);
}
export const attachmentUrl = (postId: string, fileId: string) => `${BASE_URL}${COMMUNITY}/posts/${postId}/files/${fileId}/content`;
/** 올렸지만 아직 글에 붙이기 전인 파일. 올린 학생만 볼 수 있다 */
export const uploadedUrl = (fileId: string) => `${BASE_URL}/api/files/${fileId}/content`;
export const getComments = (postId: string) => MOCK ? mockLabs.getComments(postId) : request<Comment[]>("GET", `${COMMUNITY}/posts/${encodeURIComponent(postId)}/comments`);
export const createComment = (postId: string, body: { parentId: string | null; content: string; authorDisplay: AuthorDisplay }) =>
  MOCK ? mockLabs.createComment(postId, body.content) : request<{ id: string }>("POST", `${COMMUNITY}/posts/${postId}/comments`, body);
export const putComment = (id: string, content: string) => request("PUT", `${COMMUNITY}/comments/${id}`, { content });
export const deleteContent = (target: CommunityTarget) => (MOCK ? mockLabs.deleteContent(target) : request("DELETE", targetPath(target)));
export const setLike = (target: CommunityTarget, liked: boolean) => (MOCK ? mockLabs.setLike(target, liked) : request(liked ? "PUT" : "DELETE", `${targetPath(target)}/like`));
export const setScrap = (postId: string, on: boolean) => request(on ? "PUT" : "DELETE", `${COMMUNITY}/posts/${encodeURIComponent(postId)}/scrap`);
/** 프로필(members)은 소개를 신고하는 것이라 주소가 다르다 */
export const reportContent = (target: CommunityTarget, reason: ReportReason) => (target.kind === "members" ? reportProfile(target.id, reason) : request("PUT", `${targetPath(target)}/report`, { reason }));
export const blockAuthor = (target: CommunityTarget) => request("PUT", `${targetPath(target)}/block`);

// 사진 피드와 24시간 스토리(#907). 이름으로만 올린다. photo.path는 볼 수 있는 학생만 받는 사진이라 로그인 쿠키로 받는다
export type FeedMember = {
  /** 단체면 단체의 id다 */ memberId: string; name: string; admissionYear: string; major: string | null; avatar: AvatarCode; photoUrl: string | null;
  /** 단체의 이름으로 올렸을 때만 있다 */ official?: { type: OfficialType; logoUrl: string | null } | null;
};
/** 단체의 이름으로 실제로 올린 학생. 같은 단체를 맡은 학생에게만 온다 */
export type Uploader = { name: string; me: boolean };
/** 차례로 4:5, 1:1, 5:4. 한 글의 사진에 똑같이 적용한다 */
export type FeedRatio = "PORTRAIT" | "SQUARE" | "LANDSCAPE";
export type FeedAudience = "ALL" | "FRIENDS";
export type FeedPhoto = { id: string; path: string };
export type FeedPost = { id: string; author: FeedMember; content: string; ratio: FeedRatio; audience: FeedAudience; photos: FeedPhoto[]; mine: boolean; liked: boolean; saved: boolean; likeCount: number; commentCount: number; createdAt: string; uploader: Uploader | null };
/** nextCursor를 그대로 보내면 다음 글이 온다. 더 없으면 null이다 */
export type FeedPageOf = { posts: FeedPost[]; nextCursor: string | null };
/** 지웠거나 볼 수 없는 댓글은 답글이 있을 때만 오고 author와 content가 null이다 */
export type FeedComment = { id: string; author: FeedMember | null; postAuthor: boolean; content: string | null; deleted: boolean; mine: boolean; liked: boolean; likeCount: number; createdAt: string; replies: FeedComment[]; uploader: Uploader | null };
/** REQUESTED는 내가 보낸 요청, RECEIVED는 내가 받은 요청이다 */
export type FriendRelation = "NONE" | "REQUESTED" | "RECEIVED" | "FRIEND";
/** introduction은 프로필을 공개한 학생과 나에게만 있다 */
export type FeedProfile = { member: FeedMember; mine: boolean; relation: FriendRelation; introduction: Introduction | null; interests: string[]; postCount: number; hasStory: boolean; storySeen: boolean };
/** 스토리에 얹은, 눌러서 답하는 스티커(#1138) */
export type StickerType = "MENTION" | "LINK" | "POLL" | "QUESTION" | "REACTION" | "SLIDER";
/** x와 y는 가운데이고 width, height와 함께 사진에 대한 비율이다. rotation은 시계 방향의 각도, style은 화면이 정하는 모양의 번호다 */
type StickerPlace = { type: StickerType; x: number; y: number; width: number; height: number; rotation: number; style: number };
export type StickerBody = StickerPlace & { memberId: string | null; text: string; url: string | null; emoji: string | null; options: string[] };
export type StorySticker = StickerPlace & {
  id: string; mention: { memberId: string; name: string; me: boolean } | null; text: string | null; url: string | null; emoji: string | null; options: string[]; answered: boolean; myValue: number | null;
  /** 공감은 늘, 설문과 이모지 막대는 답한 뒤나 내 스토리일 때, 질문은 내 스토리일 때만 있다 */ result: { count: number; optionCounts: number[]; average: number | null } | null;
};
/** value는 설문과 이모지 막대, content는 질문에만 있다 */
export type StickerAnswer = { id: string; member: FeedMember; value: number | null; content: string | null; createdAt: string };
export type Story = { id: string; photo: FeedPhoto; content: string; audience: FeedAudience; seen: boolean; liked: boolean; createdAt: string; expiresAt: string; uploader: Uploader | null; /** 아래에 놓인 것부터다 */ stickers: StorySticker[] };
/** stories는 오래된 것부터다. friend면 답장할 수 있다 */
export type StoryGroup = { author: FeedMember; mine: boolean; friend: boolean; seen: boolean; stories: Story[] };
export type StoryViewer = { member: FeedMember; viewedAt: string; liked: boolean };
export type ShareResult = { roomId: string | null; friendId: string | null; sent: boolean; message: string | null };
const feedPage = (path: string, size: number, cursor?: string | null) => request<FeedPageOf>("GET", `${FEED}${path}?${new URLSearchParams({ size: String(size), ...(cursor && { cursor }) })}`);
export const photoUrl = ({ path }: Pick<FeedPhoto, "path">) => `${BASE_URL}${path}`;
export const getFeedPosts = (cursor?: string | null, size = 10) => feedPage("/posts", size, cursor);
export const getSavedFeedPosts = (cursor?: string | null) => feedPage("/posts/saved", 30, cursor);
export const getMemberFeedPosts = (memberId: string, cursor?: string | null) => feedPage(`/members/${encodeURIComponent(memberId)}/posts`, 30, cursor);
export const getFeedPost = (id: string) => request<FeedPost>("GET", `${FEED}/posts/${encodeURIComponent(id)}`);
export const createFeedPost = (body: { photoIds: string[]; content: string; ratio: FeedRatio; audience: FeedAudience; accountId: string | null }) => request<{ id: string }>("POST", `${FEED}/posts`, body);
export const putFeedPost = (id: string, body: { content: string; audience: FeedAudience }) => request("PUT", `${FEED}/posts/${id}`, body);
export const setFeedSave = (id: string, saved: boolean) => request(saved ? "PUT" : "DELETE", `${FEED}/posts/${id}/save`);
export const getFeedComments = (postId: string) => request<FeedComment[]>("GET", `${FEED}/posts/${encodeURIComponent(postId)}/comments`);
export const createFeedComment = (postId: string, body: { parentId: string | null; content: string; accountId: string | null }) => request<{ id: string }>("POST", `${FEED}/posts/${postId}/comments`, body);
export const putFeedComment = (id: string, content: string) => request("PUT", `${FEED}/comments/${id}`, { content });
export const getFeedProfile = (memberId: string) => request<FeedProfile>("GET", `${FEED}/members/${encodeURIComponent(memberId)}`);
export const getStories = () => request<StoryGroup[]>("GET", STORIES);
export const createStory = (body: { photoId: string; content: string; audience: FeedAudience; accountId: string | null; stickers: StickerBody[] }) => request<{ id: string }>("POST", STORIES, body);
export const viewStory = (id: string) => request("PUT", `${STORIES}/${id}/view`);
export const getStoryViewers = (id: string) => request<StoryViewer[]>("GET", `${STORIES}/${id}/viewers`);
const stickerPath = (storyId: string, stickerId: string) => `${STORIES}/${storyId}/stickers/${stickerId}`;
/** 설문은 보기의 차례, 이모지 막대는 0~100을 준다. 공감은 값이 없다. 답한 뒤의 스티커가 온다 */
export const answerSticker = (storyId: string, stickerId: string, value: number | null) => request<StorySticker>("PUT", `${stickerPath(storyId, stickerId)}/answer`, value === null ? {} : { value });
export const cancelReaction = (storyId: string, stickerId: string) => request<StorySticker>("DELETE", `${stickerPath(storyId, stickerId)}/answer`);
export const answerQuestion = (storyId: string, stickerId: string, content: string) => request("POST", `${stickerPath(storyId, stickerId)}/answers`, { content });
export const getStickerAnswers = (storyId: string, stickerId: string) => request<StickerAnswer[]>("GET", `${stickerPath(storyId, stickerId)}/answers`);
export const removeMention = (storyId: string, stickerId: string) => request("DELETE", `${stickerPath(storyId, stickerId)}/mention`);
/** 채팅으로 보낸다. 다시 보낼 때 같은 clientMessageId를 쓰면 이미 받은 곳에는 또 가지 않는다. 일부만 보내도 성공이라 곳마다 sent를 봐야 한다 */
export const shareFeed = (target: CommunityTarget, body: { clientMessageId: string; roomIds: string[]; friendIds: string[]; content: string }) => request<{ results: ShareResult[] }>("POST", `${targetPath(target)}/share`, body);
export const replyStory = (id: string, body: { clientMessageId: string; content: string }) => request("POST", `${STORIES}/${id}/reply`, body);

/** 공식 계정. 동아리는 CLUB, 관리자가 만든 단체는 GROUP이다. 글과 스토리는 회원의 것과 같은 주소로 받는다 */
export type OfficialType = "CLUB" | "GROUP";
export type MyOfficial = { id: string; type: OfficialType; name: string; logoUrl: string | null; role: string; open: boolean; /** 멈춘 것이 아니라 지운 계정 */ deleted: boolean };
export type OfficialProfile = {
  id: string; type: OfficialType; kind: string; name: string; introduction: string; logoUrl: string | null; followerCount: number; postCount: number;
  following: boolean; notified: boolean; /** 내가 맡은 역할의 이름. 맡지 않았으면 null */ role: string | null; leader: boolean;
  /** false면 맡은 학생에게만 온다 */ open: boolean; /** 멈춘 것이 아니라 지운 계정 */ deleted: boolean; stopReason: string | null; hasStory: boolean; storySeen: boolean;
};
export type OfficialOperator = { memberId: string; name: string; avatar: AvatarCode; photoUrl: string | null; role: string; me: boolean };
const officialPath = (id: string, rest = "") => `${OFFICIAL}/${encodeURIComponent(id)}${rest}`;
export const getMyOfficials = () => request<MyOfficial[]>("GET", `${OFFICIAL}/mine`);
export const getOfficial = (id: string) => request<OfficialProfile>("GET", officialPath(id));
/** logoFileId가 null이면 로고를 그대로 둔다 */
export const putOfficial = (id: string, body: { introduction: string; logoFileId: string | null }) => request("PUT", officialPath(id), body);
export const getOfficialEvents = (id: string) => request<EventSummary[]>("GET", officialPath(id, "/events"));
export const setOfficialFollow = (id: string, on: boolean) => request(on ? "PUT" : "DELETE", officialPath(id, "/follow"));
export const setOfficialNotified = (id: string, notified: boolean) => request("PUT", officialPath(id, "/follow/notified"), { notified });
export const getOfficialOperators = (id: string) => request<OfficialOperator[]>("GET", officialPath(id, "/operators"));
export const findOfficialCandidate = (id: string, studentId: string) => request<{ name: string; major: string | null; avatar: AvatarCode; photoUrl: string | null }>("GET", officialPath(id, `/candidate?studentId=${encodeURIComponent(studentId)}`));
export const addOfficialOperator = (id: string, studentId: string) => request("POST", officialPath(id, "/operators"), { studentId });
export const removeOfficialOperator = (id: string, memberId: string) => request("DELETE", officialPath(id, `/operators/${memberId}`));
export const changeOfficialLeader = (id: string, memberId: string) => request("PUT", officialPath(id, `/leader/${memberId}`));
export type Friend = FeedMember & { relation: FriendRelation };
export const getFriends = () => request<Friend[]>("GET", "/api/friends");
export const requestFriend = (memberId: string) => request<Friend>("POST", "/api/friends/requests", { memberId });
export const acceptFriend = (memberId: string) => request<Friend>("PUT", `/api/friends/requests/${memberId}/accept`);
/** 장터. 장터 글은 커뮤니티 글이라 신고와 차단은 커뮤니티 것을 쓴다 */
export type MarketType = "USED_GOODS" | "GROUP_BUY" | "ERRAND";
export type ItemCategory = "BOOK" | "ELECTRONICS" | "LIVING" | "FASHION" | "HOBBY" | "OTHER";
export type BookCondition = "LIKE_NEW" | "GOOD" | "USED";
export type SaleStatus = "ON_SALE" | "RESERVED" | "SOLD";
/**
 * price는 가격, 1명이 낼 돈, 사례금이다. deadline은 공동구매의 마감, 심부름을 끝낼 시각이다.
 * participantCount는 인원(capacity)이 있는 종류면 글쓴이까지 센 수, 심부름이면 지원한 학생 수다.
 * closed는 거래를 마쳤거나 인원이 찼거나 시간이 지났거나 심부름을 맡겼다는 뜻이다. joined와 selected는 내가 참여했는지, 심부름을 맡았는지다.
 * liked는 내가 관심을 눌렀는지, chatCount는 학생이 한 번이라도 말한 채팅방의 수다. 관심은 커뮤니티 글의 좋아요(setLike)로 누른다.
 */
export type MarketItem = {
  id: string; type: MarketType; category: ItemCategory | null; title: string; course: string; price: number; condition: BookCondition; brandNew: boolean; place: string;
  linkUrl: string | null; capacity: number | null; participantCount: number; deadline: string | null; status: SaleStatus; closed: boolean; joined: boolean; selected: boolean;
  author: string; createdAt: string; imageUrl: string | null; likeCount: number; liked: boolean; chatCount: number;
};
/** 참여하거나 지원한 학생. 글쓴이에게만 온다 */
export type MarketParticipant = { id: string; name: string; selected: boolean; joinedAt: string; avatar: AvatarCode; photoUrl: string | null };
export type UploadedImage = { id: string; originalName: string; url: string };
export type MarketDetail = { item: MarketItem; content: string; mine: boolean; images: UploadedImage[]; participants: MarketParticipant[]; authorAvatar: AvatarCode; authorPhotoUrl: string | null };
export type MarketInput = Pick<MarketItem, "type" | "category" | "title" | "course" | "price" | "condition" | "brandNew" | "place" | "linkUrl" | "capacity" | "deadline"> & { content: string; imageIds: string[]; authorDisplay?: AuthorDisplay };
const MARKET = "/api/market/items";
export type MarketFilter = { types: readonly MarketType[]; category?: ItemCategory; query?: string; onSaleOnly?: boolean };
/** 종류를 보내지 않으면 서버가 먼저 설치한 앱으로 보고 책만 준다 */
export const getMarketItems = ({ types, category, query = "", onSaleOnly = true }: MarketFilter, page: number, size: number) =>
  request<PageOf<MarketItem>>("GET", `${MARKET}?${new URLSearchParams({ type: types.join(","), ...(category && { category }), query, onSaleOnly: String(onSaleOnly), page: String(page), size: String(size) })}`);
export const getSimilarMarketItems = ({ types, category, query = "", onSaleOnly = true }: MarketFilter) =>
  request<MarketItem[]>("GET", `${MARKET}/similar?${new URLSearchParams({ type: types.join(","), ...(category && { category }), query, onSaleOnly: String(onSaleOnly) })}`);
/** 내가 올린 글(mine), 참여한 글(joined), 관심을 누른 글(liked). 진행 중과 끝난 글로 나누고 수를 적어야 해서 모두 받는다 */
export async function getMyMarketItems(kind: "mine" | "joined" | "liked"): Promise<MarketItem[]> {
  const size = 100, read = (page: number) => request<PageOf<MarketItem>>("GET", `${MARKET}/${kind}?page=${page}&size=${size}`);
  const first = await read(0), rest = await Promise.all(Array.from({ length: Math.ceil(first.page.totalElements / size) - 1 }, (_, i) => read(i + 1)));
  return [first, ...rest].flatMap((it) => it.content);
}
/** 이 글과 비슷한 글. 최대 6개다 */
export const getItemsLike = (id: string) => request<MarketItem[]>("GET", `${MARKET}/${encodeURIComponent(id)}/similar`);
export const getMarketItem = (id: string) => request<MarketDetail>("GET", `${MARKET}/${encodeURIComponent(id)}`);
export const createMarketItem = (body: MarketInput) => request<{ id: string }>("POST", MARKET, body);
export const putMarketItem = (id: string, body: MarketInput) => request("PUT", `${MARKET}/${id}`, body);
export const putSaleStatus = (id: string, status: SaleStatus) => request("PUT", `${MARKET}/${id}/status`, { status });
/** 참여하거나 심부름에 지원하고, 취소한다 */
export const setParticipation = (id: string, joined: boolean) => request(joined ? "PUT" : "DELETE", `${MARKET}/${id}/participation`);
export const selectParticipant = (id: string, participantId: string) => request("PUT", `${MARKET}/${id}/participants/${participantId}/selection`);
/** 이 글로 대화할 방을 열거나 찾아 그 방의 id를 준다 */
export const openMarketChat = (id: string) => request<{ id: string }>("POST", `${MARKET}/${id}/chat`);
export const deleteMarketItem = (id: string) => request("DELETE", `${MARKET}/${id}`);
export const uploadMarketImage = (file: File) => {
  const form = new FormData();
  form.append("file", file);
  return request<UploadedImage>("POST", "/api/files?purpose=MARKET_IMAGE", form);
};
/** 같이 하기(#987). 글은 커뮤니티 글이라 신고와 차단은 커뮤니티 것을 쓴다 */
export type GatherType = "MEAL" | "TAXI" | "PROJECT" | "CONTEST" | "STUDY" | "COURSE" | "HOBBY" | "ETC";
/** count는 이 역할을 맡은 학생의 수다 */
export type GatherRole = { id: string; name: string; capacity: number; count: number };
/**
 * participantCount는 글쓴이까지 센다. deadline은 같이 먹기, 택시, 운동과 취미면 만나는 시각이고 나머지는 모집을 마치는 때다.
 * finished는 글쓴이나 관리자가 마쳤는지, closed는 인원이 찼거나 때가 지난 것까지다. joined는 내가 함께하는지, applied는 지원하고 기다리는지, removed는 글쓴이가 나를 내보내 다시 참여할 수 없는지다.
 * departure부터 fare까지는 택시에만, courseName과 section은 강의 팀플에만, roles는 프로젝트와 공모전에만 있다
 */
export type Gathering = {
  id: string; type: GatherType; title: string; author: string; createdAt: string; approval: boolean; capacity: number; participantCount: number; applicantCount: number; deadline: string; place: string;
  finished: boolean; closed: boolean; mine: boolean; joined: boolean; applied: boolean; removed: boolean; departure: string | null; destination: string | null; fare: number | null;
  courseName: string | null; section: string | null; sectionOnly: boolean; roles: GatherRole[];
};
/** id는 회원이 아니라 참여의 것이다 */
export type GatherMember = { id: string; name: string; avatar: AvatarCode; photoUrl: string | null; role: string | null; me: boolean };
/** profileId는 프로필을 공개한 학생만 있다 */
export type GatherApplicant = { id: string; name: string; avatar: AvatarCode; photoUrl: string | null; roleId: string | null; message: string; appliedAt: string; profileId: string | null };
/** 내보내서 다시 들어오지 못하는 학생. id는 회원이 아니라 내보낸 기록의 것이다 */
export type GatherRemoved = { id: number; name: string; avatar: AvatarCode; photoUrl: string | null; removedAt: string };
/** members는 글쓴이를 뺀 함께하는 학생이고, 지원받는 글이면 함께하는 학생에게만 온다. applicants와 removedMembers는 글쓴이에게만, application은 내가 지원하고 기다릴 때만 온다 */
export type GatherDetail = { item: Gathering; content: string; authorAvatar: AvatarCode; authorPhotoUrl: string | null; members: GatherMember[]; applicants: GatherApplicant[]; application: { roleId: string | null; message: string } | null; removedMembers: GatherRemoved[] };
/** 종류에 없는 값은 서버가 버린다 */
export type GatherInput = {
  type: GatherType; title: string; content: string; place: string; approval: boolean; capacity: number; deadline: string; roles: { name: string; capacity: number }[];
  departure: string; destination: string; fare: number | null; courseNumber: string | null; section: string | null; sectionOnly: boolean;
};
export type TaxiPlace = { name: string; /** 학교에서 떠날 때 고르는 곳 */ campus: boolean };
export type TaxiList = { same: Gathering[]; nearby: { item: Gathering; distanceMeters: number }[] };
const GATHER = "/api/gatherings", gatherPath = (id: string) => `${GATHER}/${encodeURIComponent(id)}`;
export const getGatherings = ({ types, query = "", soonFirst = false }: { types: readonly GatherType[]; query?: string; soonFirst?: boolean }, page: number, size: number) =>
  request<PageOf<Gathering>>("GET", `${GATHER}?${new URLSearchParams({ type: types.join(","), query, soonFirst: String(soonFirst), page: String(page), size: String(size) })}`);
/** 내가 올린 글(mine)과, 참여하거나 지원한 글(joined) */
export const getMyGatherings = (kind: "mine" | "joined") => request<PageOf<Gathering>>("GET", `${GATHER}/${kind}?size=100`);
export const getTaxiPlaces = () => request<TaxiPlace[]>("GET", `${GATHER}/taxi-places`);
/** 도착이 같은 택시와 가까운 택시 */
export const getTaxis = (destination: string) => request<TaxiList>("GET", `${GATHER}/taxis?${new URLSearchParams({ destination })}`);
/** 도착이 같고 앞뒤 30분 안에 떠나는 택시 */
export const getSimilarTaxis = (destination: string, departsAt: string) => request<Gathering[]>("GET", `${GATHER}/taxis/similar?${new URLSearchParams({ destination, departsAt })}`);
export const getGathering = (id: string) => request<GatherDetail>("GET", gatherPath(id));
export const createGathering = (body: GatherInput) => request<{ id: string }>("POST", GATHER, body);
export const putGathering = (id: string, body: GatherInput) => request("PUT", gatherPath(id), body);
export const closeGathering = (id: string) => request("PUT", `${gatherPath(id)}/closed`);
export const deleteGathering = (id: string) => request("DELETE", gatherPath(id));
/** 바로 참여하거나 지원한다. 역할이 있는 글은 roleId, 지원받는 글은 message가 있어야 한다 */
export const joinGathering = (id: string, body: { roleId?: string; message?: string } = {}) => request("PUT", `${gatherPath(id)}/participation`, body);
/** 글쓴이가 함께하는 학생을 내보낸다. memberId는 GatherMember의 id다 */
export const removeGatherMember = (id: string, memberId: string) => request("DELETE", `${gatherPath(id)}/members/${encodeURIComponent(memberId)}`);
/** 내보낸 학생이 이 글에 다시 참여할 수 있게 푼다. removalId는 GatherRemoved의 id다 */
export const restoreGatherMember = (id: string, removalId: number) => request("DELETE", `${gatherPath(id)}/removals/${removalId}`);
export const leaveGathering = (id: string) => request("DELETE", `${gatherPath(id)}/participation`);
export const selectApplicants = (id: string, applicantIds: string[]) => request("PUT", `${gatherPath(id)}/selection`, { applicantIds });
/** 함께하는 학생의 단체 채팅방을 열거나 찾아 그 방의 id를 준다 */
export const openGatherChat = (id: string) => request<{ id: string }>("POST", `${gatherPath(id)}/chat`);
/** 채팅. 여러 서비스가 함께 쓰고, 방이 어느 서비스의 것인지는 kind로 안다. targetId는 그 서비스의 글이다 */
export type ChatRoomKind = "MARKET_DIRECT" | "MARKET_GROUP" | "CLUB_GROUP" | /** 세종캠퍼스와 동아리 회장단 */ "CLUB_LEADER_GROUP" | "FRIEND_DIRECT" | "COURSE_GROUP" | "TEAM_GROUP" | /** 같이 하기의 글마다 하나 */ "GATHER_GROUP" | /** 세종캠퍼스와 학생 한 명 */ "SUPPORT_GROUP";
/** 채팅 목록을 나누는 서비스 */
export type ChatDomain = "MARKET" | "CLUB" | "FRIEND" | "COURSE" | "TEAM" | "GATHER" | "SUPPORT";
/** 메시지에 있는 이모티콘. 막은 묶음이면 id 말고는 모두 null이다 */
export type SentEmoticon = { id: string; packId: string; name: string; url: string } | { id: string; packId: null; name: null; url: null };
/** 답장한 메시지. content는 글이고, 글이 없으면 "사진"이나 "이모티콘", 파일 이름이다. 볼 수 없는 메시지면 모두 null이다 */
export type ChatReply = { id: string; seq: number; senderId: string | null; sender: string; content: string } | { id: null; seq: null; senderId: null; sender: null; content: null };
/** 답장한 스토리. 사라졌거나 지금 볼 수 없으면 모두 null이다 */
export type ChatStory = { id: string; memberId: string; photoPath: string } | { id: null; memberId: null; photoPath: null };
/** 보낸 피드의 글이나 스토리. memberId는 단체(official)면 단체의 id다. 지웠거나 지금 볼 수 없으면 type 말고는 비어 있다 */
export type ChatShared = { type: "FEED_POST" | "STORY" } & ({ id: string; memberId: string; name: string; avatar: AvatarCode | null; photoUrl: string | null; official: boolean; logoUrl: string | null; photoPath: string; content: string } | { id: null });
/** 메시지의 공감. 서버가 주는 순서와 같다 */
export const REACTIONS = [
  { type: "HEART", name: "하트", icon: "/reactions/heart.svg" }, { type: "THUMBS_UP", name: "엄지", icon: "/reactions/thumbs_up.svg" }, { type: "CHECK", name: "확인", icon: "/reactions/check.svg" },
  { type: "LAUGH", name: "웃음", icon: "/reactions/laugh.svg" }, { type: "SURPRISED", name: "놀람", icon: "/reactions/surprised.svg" }, { type: "SAD", name: "슬픔", icon: "/reactions/sad.svg" },
] as const;
export type ChatReactionType = (typeof REACTIONS)[number]["type"];
/** seq는 방 안에서 커지는 번호다. 차단한 사람의 것은 오지 않아 번호가 비어 있을 수 있다. JOINED, LEFT, NOTICE는 가운데에 보이는 안내다 */
export type ChatMessage = {
  roomId: string; id: string; seq: number; type: "MESSAGE" | "JOINED" | "LEFT" | "NOTICE" | /** 관리자가 숨겼다. content는 안내다 */ "HIDDEN"; /** 회원이 아니라 이 방의 참여자 id */ senderId: string | null; sender: string | null;
  avatar: AvatarCode | null; photoUrl: string | null; /** 보낸 글에 문서 이름을 덧붙인 것이라 목록에만 쓴다. 대화에는 text와 documents를 그린다 */ content: string; text: string;
  /** 사진 */ files: Attachment[]; documents: Attachment[]; clientMessageId: string | null; createdAt: string;
  /** 답장이 아니면 null */ reply: ChatReply | null; /** 스토리에 한 답장이 아니면 null */ story: ChatStory | null; /** 세종캠퍼스가 보낸 것. senderId와 avatar가 null이다 */ official: boolean;
  /** 이모티콘 메시지가 아니면 null. 이모티콘이면 content는 "이모티콘"이고 text는 비어 있다 */ emoticon: SentEmoticon | null;
  /** 미니게임의 방이나 결과를 보낸 메시지가 아니면 null. text에는 같은 내용이 글로 있다 */ game: ChatGame | null;
  /** 퀴즈 방이나 결과를 보낸 메시지가 아니면 null. text에는 같은 내용이 글로 있다 */ quiz: ChatQuiz | null;
  /** 피드의 글이나 스토리를 보낸 메시지가 아니면 null. content와 text는 카드를 모르는 앱에 보일 말이다 */ shared: ChatShared | null;
  /** 정해진 순서로 온다. 내가 차단한 사람의 것은 세지 않아 보는 사람마다 수가 다를 수 있다 */ reactions: { type: ChatReactionType; count: number }[]; myReaction: ChatReactionType | null;
};
/** 채팅방에 보낸 미니게임. number가 null이면 방을, 아니면 그 번째 결과를 보낸 것이다 */
export type ChatGame = { roomId: string; game: GameType; name: string; number: number | null; title: string | null; detail: string | null };
/** 채팅방에 보낸 퀴즈 방. round가 null이면 방을, 아니면 그 차례의 결과를 보낸 것이다. 결과면 title은 1위, detail은 2위와 3위다 */
export type ChatQuiz = { roomId: string; name: string; questionCount: number; nicknameAllowed: boolean; round: number | null; title: string | null; detail: string | null };
/** peer는 1:1 방의 상대이고 단체 방이면 null이다. avatars는 단체 방에 있는 다른 사람 두 명까지, label은 장터 글의 종류나 동아리 이름(글을 지웠으면 null)이다. unreadCount는 100까지만 센다 */
export type ChatRoom = {
  id: string; kind: ChatRoomKind; targetId: string; title: string; peer: string | null; peerAvatar: AvatarCode | null; peerPhotoUrl: string | null; /** 프로필을 열 회원 id. 상대가 이름을 모두 보일 때만 있다 */ peerMemberId: string | null; avatars: AvatarCode[]; /** avatars와 차례가 같다 */ photoUrls: (string | null)[]; label: string | null; memberCount: number;
  myParticipantId: string; muted: boolean; unreadCount: number; lastMessage: ChatMessage | null; /** 더 보낼 수 없고 지난 대화는 볼 수 있다 */ closed: boolean;
};
export type ChatParticipant = { id: string; name: string; avatar: AvatarCode | null; photoUrl: string | null; blocked: boolean; /** 단체 방의 글쓴이나 운영진 */ badge: string | null; /** 여기까지 읽었다. 들어오기 전의 메시지는 읽은 것으로 친다 */ lastReadSeq: number };
/** 실시간으로 온 읽음. 이 참여자가 seq까지 읽었다 */
export type ChatRead = { roomId: string; participantId: string; seq: number };
/** 실시간으로 온 공감. 바뀐 것만이 아니라 그 메시지의 공감 전부다 */
export type ChatReactionChange = Pick<ChatMessage, "roomId" | "reactions" | "myReaction"> & { messageId: string; version: number };
export type ChatReactor = { participantId: string; name: string; avatar: AvatarCode | null; photoUrl: string | null; type: ChatReactionType };
/** 고정한 공지. 바뀌면 NOTICE 메시지가 온다 */
export type ChatPin = { message: ChatMessage; pinnedBy: string; pinnedAt: string };
export type ChatRoomDetail = { room: ChatRoom; participants: ChatParticipant[]; pin: ChatPin | null };
/** 채팅 이모티콘. name은 화면 낭독기가 읽는 이름이다 */
export type Emoticon = { id: string; name: string; url: string };
export type EmoticonSort = "NEW" | "POPULAR";
export type EmoticonPackSummary = { id: string; name: string; maker: string; coverUrl: string; /** 받지 않아도 모두가 쓴다 */ defaultPack: boolean; received: boolean };
/** receivable이 false면 내려가서 새로 받을 수 없다 */
export type EmoticonPack = { id: string; name: string; summary: string; maker: string; defaultPack: boolean; received: boolean; receivable: boolean; emoticons: Emoticon[] };
/** PENDING 확인 전, REJECTED 돌려보냄, APPROVED 공개, CLOSED 내림, BLOCKED 받은 학생도 쓸 수 없게 막음 */
export type EmoticonStatus = "PENDING" | "REJECTED" | "APPROVED" | "CLOSED" | "BLOCKED";
export type MyEmoticonPack = Omit<EmoticonPack, "defaultPack" | "received" | "receivable"> & { status: EmoticonStatus; rejectReason: string | null; receivedCount: number; createdAt: string };
/** 이미 있는 그림이면 id를, 새로 올린 그림이면 fileId를 준다 */
export type EmoticonItem = { id: string | null; fileId: string | null; name: string };
export type EmoticonPackInput = { name: string; summary: string; maker: string; emoticons: EmoticonItem[]; original: boolean; keepable: boolean };
const PACKS = "/api/emoticon-packs", MY_PACKS = "/api/me/emoticon-packs", PACK_APPLICATIONS = "/api/me/emoticon-applications";
export const getEmoticonPacks = (sort: EmoticonSort, page: number) => request<PageOf<EmoticonPackSummary>>("GET", `${PACKS}?sort=${sort}&page=${page}`);
export const getEmoticonPack = (id: string) => request<EmoticonPack>("GET", `${PACKS}/${encodeURIComponent(id)}`);
/** 채팅에서 쓸 수 있는 묶음. 기본 묶음 다음에 내가 정한 순서대로 온다 */
export const getMyEmoticonPacks = () => request<EmoticonPack[]>("GET", MY_PACKS);
export const putEmoticonOrder = (packIds: string[]) => request("PUT", MY_PACKS, { packIds });
export const receiveEmoticonPack = (id: string) => request("PUT", `${MY_PACKS}/${id}`);
export const removeEmoticonPack = (id: string) => request("DELETE", `${MY_PACKS}/${id}`);
export const getEmoticonApplications = () => request<MyEmoticonPack[]>("GET", PACK_APPLICATIONS);
export const applyEmoticonPack = (body: EmoticonPackInput) => request<MyEmoticonPack>("POST", PACK_APPLICATIONS, body);
export const putEmoticonApplication = (id: string, body: EmoticonPackInput) => request<MyEmoticonPack>("PUT", `${PACK_APPLICATIONS}/${id}`, body);
/** 공개한 묶음이면 내리고, 공개하기 전이면 신청을 지운다 */
export const takeDownEmoticonPack = (id: string) => request("DELETE", `${PACK_APPLICATIONS}/${id}`);
export const uploadEmoticonImage = (file: File) => uploadImage("EMOTICON_IMAGE", file);

const CHAT = "/api/chat/rooms";
export const CHAT_SOCKET_URL = `${BASE_URL.replace(/^http/, "ws")}/api/chat/ws`;
/** domain이 없으면 모든 서비스의 방이 온다 */
export const getChatRooms = (domain?: ChatDomain) => request<PageOf<ChatRoom>>("GET", `${CHAT}?size=100${domain ? `&domain=${domain}` : ""}`);
/** 모든 방의 안 읽은 메시지. 알림을 끈 방은 뺀다 */
export const countUnreadChat = () => request<{ count: number }>("GET", `${CHAT}/unread-count`);
export const getChatRoom = (id: string) => request<ChatRoomDetail>("GET", `${CHAT}/${encodeURIComponent(id)}`);
/** 번호가 작은 것부터 온다. 범위를 주지 않으면 가장 최근 것이다 */
export const getChatMessages = (roomId: string, range: { beforeSeq?: number; afterSeq?: number; size?: number } = {}) =>
  request<{ messages: ChatMessage[]; hasMore: boolean }>("GET", `${CHAT}/${encodeURIComponent(roomId)}/messages?${new URLSearchParams(Object.entries(range).map(([name, seq]) => [name, String(seq)]))}`);
/** 다시 보낼 때 같은 clientMessageId를 쓰면 한 번만 저장한다 */
export const sendChatMessage = (roomId: string, body: { clientMessageId: string; content: string; fileIds: string[]; documentIds: string[]; replyToId?: string | null; emoticonId?: string | null }) => request<ChatMessage>("POST", `${CHAT}/${roomId}/messages`, body);
/** 사진과 문서를 받는 주소 */
export const chatFileUrl = ({ roomId, id }: ChatMessage, fileId: string) => `${BASE_URL}${CHAT}/${roomId}/messages/${id}/files/${fileId}/content`;
export const readChat = (roomId: string, seq: number) => request("PUT", `${CHAT}/${roomId}/read`, { seq });
export const setChatMuted = (roomId: string, muted: boolean) => request("PUT", `${CHAT}/${roomId}/muted`, { muted });
export const setChatViewing = (roomId: string, viewing: boolean) => request(viewing ? "PUT" : "DELETE", `${CHAT}/${roomId}/viewing`);
export const reportChatMessage = ({ roomId, id }: ChatMessage, reason: ReportReason) => request("PUT", `${CHAT}/${roomId}/messages/${id}/report`, { reason });
/** 다른 공감을 했으면 바꾸고, null이면 취소한다 */
export const putChatReaction = ({ roomId, id }: ChatMessage, type: ChatReactionType | null) => request(type ? "PUT" : "DELETE", `${CHAT}/${roomId}/messages/${id}/reaction`, type ? { type } : undefined);
/** 먼저 공감한 사람부터 온다 */
export const getChatReactors = (roomId: string, messageId: string) => request<ChatReactor[]>("GET", `${CHAT}/${roomId}/messages/${messageId}/reactions`);
export const blockChatParticipant = (roomId: string, participantId: string) => request("PUT", `${CHAT}/${roomId}/participants/${participantId}/block`);
export const leaveChat = (roomId: string) => request("DELETE", `${CHAT}/${roomId}/participants/me`);
/** 방에 하나뿐이라 다른 메시지를 고정하면 바뀐다 */
export const pinChatMessage = ({ roomId, id }: ChatMessage) => request("PUT", `${CHAT}/${roomId}/messages/${id}/pin`);
export const unpinChat = (roomId: string) => request("DELETE", `${CHAT}/${roomId}/pin`);

// 과목 채팅방과 팀 채팅방(#906). 돌려받는 id는 대화할 채팅방이다
/** 이번 학기에 듣는 과목의 채팅방. roomId는 내가 들어가 있을 때만 있다 */
export type CourseChat = { courseNumber: string; section: string; name: string; memberCount: number; roomId: string | null };
export const getCourseChats = () => request<CourseChat[]>("GET", "/api/course-chats");
export const enterCourseChat = ({ courseNumber, section }: CourseChat) => request<{ id: string }>("POST", "/api/course-chats", { courseNumber, section });
/** LEFT는 이 방에서 나갔던 학생이라 초대 링크로만 다시 들어온다 */
export type TeamCandidate = FeedMember & { state: "INVITABLE" | "JOINED" | "LEFT" };
export type TeamCandidates = { friends: TeamCandidate[]; courses: { name: string; section: string; members: TeamCandidate[] }[] };
export type TeamInviteLink = { code: string; path: string; /** 방장이라 링크를 바꿀 수 있다 */ renewable: boolean };
const TEAM_CHATS = "/api/team-chats";
export const createTeamChat = (name: string, memberIds: string[]) => request<{ id: string }>("POST", TEAM_CHATS, { name, memberIds });
/** 방을 만들기 전이면 roomId가 없다 */
export const getTeamCandidates = (roomId?: string) => request<TeamCandidates>("GET", `${TEAM_CHATS}/candidates${roomId ? `?roomId=${encodeURIComponent(roomId)}` : ""}`);
export const inviteToTeam = (roomId: string, memberIds: string[]) => request("POST", `${TEAM_CHATS}/${roomId}/members`, { memberIds });
export const getTeamInviteLink = (roomId: string) => request<TeamInviteLink>("GET", `${TEAM_CHATS}/${encodeURIComponent(roomId)}/invite-link`);
export const renewTeamInviteLink = (roomId: string) => request<TeamInviteLink>("POST", `${TEAM_CHATS}/${roomId}/invite-link`);
/** roomId는 이미 들어가 있을 때만 있다 */
export const getTeamInvitation = (code: string) => request<{ name: string; memberCount: number; roomId: string | null }>("GET", `${TEAM_CHATS}/invitations/${encodeURIComponent(code)}`);
export const joinTeam = (code: string) => request<{ id: string }>("POST", `${TEAM_CHATS}/invitations/${encodeURIComponent(code)}`);

// 약속 시간 정하기(#956). 칸은 30분이고 시작 시각("2027-01-04T14:00")으로 가리킨다. 날짜와 시각은 한국 시간이고 끝은 24:00일 수 있다
export type MeetTime = { date: string; startTime: string; endTime: string };
export type MeetInput = { name: string; dates: string[]; startTime: string; endTime: string };
/** responded는 내가 시간을 골랐는지, confirmed는 정한 시간이고 정하기 전이면 null이다 */
export type MeetSummary = { id: string; name: string; creatorName: string; dates: string[]; participantCount: number; respondedCount: number; responded: boolean; confirmed: MeetTime | null };
/** responded가 거짓이면 아직 고르지 않았고, 참인데 slots가 비어 있으면 되는 시간이 없다 */
export type MeetParticipant = { memberId: string; name: string; avatar: AvatarCode; photoUrl: string | null; me: boolean; responded: boolean; slots: string[] };
export type Meet = MeetInput & {
  id: string; /** 내가 만들었다 */ creator: boolean; invitePath: string; confirmed: MeetTime | null;
  participants: MeetParticipant[]; /** 내 수업과 겹치는 칸. 나에게만 온다 */ busySlots: string[]; recommendations: (MeetTime & { memberIds: string[] })[];
};
export type MeetCandidates = TeamCandidates & { teams: { name: string; members: TeamCandidate[] }[] };
const MEETS = "/api/meets", meetPath = (id: string) => `${MEETS}/${encodeURIComponent(id)}`;
export const getMeets = () => request<{ created: MeetSummary[]; joined: MeetSummary[] }>("GET", MEETS);
export const getMeet = async (id: string): Promise<Meet> => {
  const meet = await request<Meet>("GET", meetPath(id)), toMinute = (slots: string[]) => slots.map((it) => it.slice(0, 16));
  return { ...meet, busySlots: toMinute(meet.busySlots), participants: meet.participants.map((it) => ({ ...it, slots: toMinute(it.slots) })) };
};
export const createMeet = (body: MeetInput) => request<{ id: string }>("POST", MEETS, body);
export const putMeet = (id: string, body: MeetInput) => request("PUT", meetPath(id), body);
export const deleteMeet = (id: string) => request("DELETE", meetPath(id));
export const saveMeetSlots = (id: string, slots: string[]) => request("PUT", `${meetPath(id)}/slots`, { slots });
export const confirmMeet = (id: string, time: MeetTime) => request("PUT", `${meetPath(id)}/confirmation`, time);
/** 다시 정하기. 참여한 사람이 시간을 다시 고칠 수 있게 된다 */
export const reopenMeet = (id: string) => request("DELETE", `${meetPath(id)}/confirmation`);
export const getMeetCandidates = (id: string) => request<MeetCandidates>("GET", `${meetPath(id)}/candidates`);
export const inviteToMeet = (id: string, memberIds: string[]) => request("POST", `${meetPath(id)}/members`, { memberIds });
export const leaveMeet = (id: string) => request("DELETE", `${meetPath(id)}/members/me`);
/** meetId는 이미 들어가 있을 때만 있다 */
export const getMeetInvitation = (code: string) => request<{ name: string; creatorName: string; participantCount: number; meetId: string | null }>("GET", `${MEETS}/invitations/${encodeURIComponent(code)}`);
export const joinMeet = (code: string) => request<{ id: string }>("POST", `${MEETS}/invitations/${encodeURIComponent(code)}`);

// 행사 신청(#984). 시각은 모두 세계 표준시로 온다. serverTime으로 화면의 시계를 맞춘다
export type EventHost = { type: "CLUB" | "GROUP"; id: string; name: string };
/** immediate면 신청하는 순간 정하고, 아니면 마감한 뒤 정한다. 새 방식이 늘 수 있어 code를 나열하지 않는다 */
export type EventMethod = { code: string; label: string; immediate: boolean };
/** APPLIED는 아직 정하지 않은 것, MISSED는 늦어서 다음 순번에게 넘어간 것, EXCLUDED는 정지된 학생이라 뺀 것이다 */
export type EntryState = "APPLIED" | "WAITING" | "WON" | "RECEIVED" | "CANCELED" | "MISSED" | "EXCLUDED";
/** waitingOrder는 다음 순번에서 몇 번째인지, receiveBy는 이때까지 오지 않으면 다음 순번에게 넘어갈 수 있다는 뜻이다 */
export type MyEntry = { state: EntryState; number: number; waitingOrder: number | null; receiveBy: string | null; receivedAt: string | null };
type EventTimes = { opensAt: string; closesAt: string; receiveStartsAt: string; receiveEndsAt: string };
/** entry는 내가 신청했을 때만 있다 */
export type EventSummary = EventTimes & { id: string; hostType: EventHost["type"]; hostName: string; name: string; method: string; methodLabel: string; capacity: number; place: string; canceled: boolean; entry: MyEntry | null };
/** receiveBy는 지금 당첨되면 이때까지 와야 한다는 뜻이고 정하지 않았으면 null이다. resultAt은 신청하는 순간 정하는 방식이면 null이다. departments가 비어 있으면 모든 학과다 */
export type EntryEvent = EventSummary & {
  serverTime: string; hostId: string; description: string | null; lateMinutes: number | null; receiveBy: string | null; leaveAllowed: boolean; departments: string[];
  resultAt: string | null; decided: boolean; applicantCount: number | null; eligibility: "OK" | "ENROLLMENT" | "DEPARTMENT"; alarm: boolean;
};
/** 전에 신청한 사람이면 repeated이고 state가 비어 있다 */
export type EntryResult = { serverTime: string; number: number; state: EntryState | null; waitingOrder: number | null; repeated: boolean };
export type EventTicket = { serverTime: string; code: string; expiresAt: string; name: string; department: string };
export type EventInput = EventTimes & { hostType: EventHost["type"]; hostId: string; name: string; description: string | null; place: string; capacity: number; method: string; lateMinutes: number | null; leaveAllowed: boolean; departments: string[] };
/** late는 당첨됐지만 늦은 사람, openSeats는 취소해서 빈 자리, passable은 지금 넘기면 새로 당첨되는 사람 수다 */
export type EventStatus = { serverTime: string; event: EventSummary; applied: number; received: number; notArrived: number; waiting: number; late: number; openSeats: number; passable: number };
/** id는 회원이 아니라 신청이다 */
export type EventPerson = { id: string; name: string; department: string; admissionYear: string; avatar: AvatarCode; photoUrl: string | null; number: number; state: EntryState; receivedAt: string | null };
/** alreadyReceived면 전에 받은 사람이고 person.receivedAt이 그때다 */
export type EventCheckIn = { alreadyReceived: boolean; person: EventPerson; received: number; capacity: number };
const EVENTS = "/api/events", eventPath = (id: string) => `${EVENTS}/${encodeURIComponent(id)}`;
export const getEvents = () => request<{ serverTime: string; available: EventSummary[]; mine: EventSummary[] }>("GET", EVENTS);
export const getPastEvents = (page: number) => request<Paged<EventSummary>>("GET", `${EVENTS}/past?page=${page}`);
/** 신청하기 전 한 시간 안에 한 번은 불러야 한다. 이때 서버가 신청할 수 있는 학생인지 확인해 둔다 */
export const getEvent = (id: string) => request<EntryEvent>("GET", eventPath(id));
export const applyToEvent = (id: string) => request<EntryResult>("POST", `${eventPath(id)}/entries`);
export const cancelEntry = (id: string) => request("DELETE", `${eventPath(id)}/entries/me`);
export const getEventTicket = (id: string) => request<EventTicket>("GET", `${eventPath(id)}/ticket`);
export const setEventAlarm = (id: string, on: boolean) => request(on ? "PUT" : "DELETE", `${eventPath(id)}/alarm`);
/** hosts가 비어 있으면 행사를 올릴 수 없는 학생이다 */
export const getEventOptions = () => request<{ hosts: EventHost[]; methods: EventMethod[] }>("GET", `${EVENTS}/options`);
export const getHostedEvents = (page: number) => request<Paged<EventSummary>>("GET", `${EVENTS}/hosted?page=${page}`);
export const createEvent = (body: EventInput) => request<{ id: string }>("POST", EVENTS, body);
export const putEvent = (id: string, body: EventInput) => request("PUT", eventPath(id), body);
export const cancelEvent = (id: string) => request("POST", `${eventPath(id)}/cancel`);
export const getEventStatus = (id: string) => request<EventStatus>("GET", `${eventPath(id)}/status`);
export const getEventPeople = (id: string, q: string, page: number) => request<Paged<EventPerson>>("GET", `${eventPath(id)}/entries?${new URLSearchParams({ q, page: String(page) })}`);
export const eventPeopleFileUrl = (id: string) => `${BASE_URL}${eventPath(id)}/entries/download`;
export const passEventSeats = (id: string) => request<{ missed: number; promoted: number }>("POST", `${eventPath(id)}/pass`);
export const checkInEntry = (id: string, entryId: string) => request<EventCheckIn>("POST", `${eventPath(id)}/check-ins`, { entryId });
// 세종캠퍼스가 여는 이벤트(#1016). 행사 신청과 다르다. 크레딧 이벤트의 참여와 받기는 위의 미션 주소를 쓴다
export type PromotionKind = "RAFFLE" | "FIRST_COME" | "CREDIT";
export type PromotionStage = "NOW" | "SOON" | "ENDED";
export type PrizeDelivery = "GIFTICON" | "SHIPPING";
export type PromotionCondition = "NONE" | "SAVE_NOTICE" | "WRITE_POST" | "MAKE_MEET";
/** quantity는 실제로 줄 수 있는 수다 */
export type PromotionPrize = { name: string; quantity: number; delivery: PrizeDelivery };
/** number는 선착순에서 받은 순서다. claimedAt은 기프티콘을 받았거나 받을 곳을 알려 준 때다 */
export type MyPromotion = {
  state: "APPLIED" | "WON" | "LOST" | "CANCELED" | "CLAIM_ENDED"; appliedAt: string | null; number: number | null; wonAt: string | null; prizeName: string | null;
  delivery: PrizeDelivery | null; claimBy: string | null; claimedAt: string | null; sentAt: string | null;
};
export type CreditEvent = { amount: number; claimLimit: number; method: "LINK" | "CODE"; url: string | null; state: MissionState };
/** prizes는 경품 이벤트에, credit은 크레딧 이벤트에 있다. mine은 참여했을 때만 있다 */
export type PromotionSummary = {
  id: string; kind: PromotionKind; title: string; description: string; imageUrl: string | null; stage: PromotionStage; stopped: boolean; soldOut: boolean; startsAt: string; endsAt: string;
  announceAt: string | null; alarm: boolean; prizes: PromotionPrize[]; credit: CreditEvent | null; mine: MyPromotion | null;
};
/** 학생은 서버가 가운데를 가린 이름으로만 온다. decidedAt은 뽑은 때이거나 모두 나간 때다 */
export type PromotionResult = {
  decidedAt: string | null; applicantCount: number; prizes: { name: string; people: { label: string; me: boolean }[] }[];
  redraws: { prizeName: string; count: number; reason: string; drawnAt: string }[];
};
/** result는 추첨을 발표했거나 선착순이 끝난 뒤에 있다. conditionSince부터 한 것만 센다 */
export type Promotion = PromotionSummary & { serverTime: string; claimBy: string | null; condition: PromotionCondition; conditionSince: string; conditionMet: boolean; result: PromotionResult | null };
export type PressResult = { serverTime: string; state: "WON" | "SOLD_OUT"; number: number | null };
/** 받은 학생에게만 온다. code가 null이면 이미지다 */
export type Gifticon = { prizeName: string; code: string | null; image: boolean; usePlace: string | null; useUntil: string | null; used: boolean };
export type PrizeReceiver = { name: string; phone: string; address: string };
const PROMOTIONS = "/api/promotions", promotionPath = (id: string) => `${PROMOTIONS}/${encodeURIComponent(id)}`;
export const getPromotions = () => request<{ serverTime: string; promotions: PromotionSummary[] }>("GET", PROMOTIONS);
/** 선착순은 누르기 전 한 시간 안에 한 번은 불러야 한다. 이때 서버가 조건을 채웠는지 확인해 둔다 */
export const getPromotion = (id: string) => request<Promotion>("GET", promotionPath(id));
export const applyToPromotion = (id: string) => request("POST", `${promotionPath(id)}/entries`);
export const cancelPromotionEntry = (id: string) => request("DELETE", `${promotionPath(id)}/entries/me`);
export const pressPromotion = (id: string) => request<PressResult>("POST", `${promotionPath(id)}/press`);
export const setPromotionAlarm = (id: string, on: boolean) => request(on ? "PUT" : "DELETE", `${promotionPath(id)}/alarm`);
export const claimGifticon = (id: string) => request<Gifticon>("POST", `${promotionPath(id)}/gifticon`);
export const getGifticon = (id: string) => request<Gifticon>("GET", `${promotionPath(id)}/gifticon`);
export const gifticonImageUrl = (id: string) => `${BASE_URL}${promotionPath(id)}/gifticon/image`;
export const setGifticonUsed = (id: string, used: boolean) => request("PUT", `${promotionPath(id)}/gifticon/used`, { used });
export const savePrizeReceiver = (id: string, body: PrizeReceiver) => request("PUT", `${promotionPath(id)}/receiver`, body);

export type AdminPromotionSummary = {
  id: string; kind: PromotionKind; title: string; startsAt: string; endsAt: string; stage: PromotionStage; stopped: boolean; soldOut: boolean; drawn: boolean;
  participants: number; limit: number; alarms: number; /** 모자란 기프티콘 */ missing: number; /** 크레딧 이벤트에만 있다 */ credit: (MissionEventInput & { id: string }) | null;
};
/** uploaded는 올려 둔 기프티콘의 수다 */
export type AdminPrize = { id: string; name: string; quantity: number; price: number; delivery: PrizeDelivery; usePlace: string | null; useUntil: string | null; uploaded: number };
/** lastFour가 null이면 이미지다. 번호는 관리자에게도 끝 네 자리만 온다 */
export type AdminGifticon = { id: string; prizeId: string; lastFour: string | null; createdAt: string; given: boolean };
/** 탈퇴했거나 오래되면 studentId와 name이 비어 있다. receiver면 받을 곳을 볼 수 있다 */
export type AdminWinner = {
  id: string; number: number; prizeId: string; prizeName: string; delivery: PrizeDelivery; studentId: string | null; name: string | null; claimBy: string; wonAt: string;
  claimedAt: string | null; usedAt: string | null; sentAt: string | null; canceledAt: string | null; image: boolean | null; lastFour: string | null; receiver: boolean;
};
export type AdminPromotion = {
  promotion: { id: string; kind: PromotionKind; title: string; description: string; condition: PromotionCondition; startsAt: string; endsAt: string; announceAt: string | null; claimBy: string; stoppedAt: string | null; drawnAt: string | null; soldOutAt: string | null; createdAt: string; stock: number };
  stage: PromotionStage; imageUrl: string | null; participants: number; alarms: number; prizes: AdminPrize[]; gifticons: AdminGifticon[]; winners: AdminWinner[];
  draws: { prizeName: string | null; winnerCount: number; candidateCount: number; reason: string | null; adminName: string | null; drawnAt: string }[];
};
export type PrizeInput = Omit<AdminPrize, "id" | "uploaded"> & { id: string | null };
export type PromotionInput = { kind: PromotionKind; title: string; description: string; condition: PromotionCondition; startsAt: string; endsAt: string; announceAt: string | null; claimBy: string; prizes: PrizeInput[] };
const ADMIN_PROMOTIONS = "/api/admin/promotions", adminPromotion = (id: string) => `${ADMIN_PROMOTIONS}/${encodeURIComponent(id)}`;
const fileForm = (file: File) => { const form = new FormData(); form.append("file", file); return form; };
export const getAdminPromotions = () => request<AdminPromotionSummary[]>("GET", ADMIN_PROMOTIONS);
export const getAdminPromotion = (id: string) => request<AdminPromotion>("GET", adminPromotion(id));
export const getPromotionApplicants = (id: string, page: number) => request<Paged<{ studentId: string; name: string; appliedAt: string }>>("GET", `${adminPromotion(id)}/applicants?page=${page}`);
export const createPromotion = (body: PromotionInput) => request<string>("POST", ADMIN_PROMOTIONS, body);
export const putPromotion = (id: string, body: PromotionInput) => request("PUT", adminPromotion(id), body);
export const stopPromotion = (id: string, stopped: boolean) => request("POST", `${adminPromotion(id)}/${stopped ? "stop" : "resume"}`);
export const putPromotionImage = (id: string, file: File) => request("POST", `${adminPromotion(id)}/image`, fileForm(file));
export const addGifticonCodes = (id: string, prizeId: string, codes: string[]) => request("POST", `${adminPromotion(id)}/prizes/${prizeId}/codes`, { codes });
export const addGifticonImage = (id: string, prizeId: string, file: File) => request("POST", `${adminPromotion(id)}/prizes/${prizeId}/images`, fileForm(file));
export const removeGifticon = (id: string, gifticonId: string) => request("DELETE", `${adminPromotion(id)}/gifticons/${gifticonId}`);
export const redrawWinner = (id: string, winnerId: string, body: { reason: string; claimBy: string }) => request("POST", `${adminPromotion(id)}/winners/${winnerId}/redraw`, body);
export const getPrizeReceiver = (id: string, winnerId: string) => request<PrizeReceiver>("GET", `${adminPromotion(id)}/winners/${winnerId}/receiver`);
export const markPrizeSent = (id: string, winnerId: string) => request("POST", `${adminPromotion(id)}/winners/${winnerId}/sent`);

// 우리 배너(#1017). 누가 보고 눌렀는지는 보내지 않는다
export type BannerPlace = "HOME" | "PROMOTIONS";
export type BannerArt = "PINK" | "YELLOW" | "BLUE" | "PURPLE";
/** url은 https://나 우리 화면의 주소(/로 시작)다. imageUrl이 있으면 art 대신 보인다 */
export type BannerItem = { id: string; smallText: string; title: string; art: BannerArt; imageUrl: string | null; url: string };
export type AdminBanner = { banner: BannerItem; places: BannerPlace[]; startsOn: string; endsOn: string; takenDownAt: string | null; impressionCount: number; clickCount: number };
export type BannerInput = Omit<BannerItem, "id" | "imageUrl"> & { places: BannerPlace[]; startsOn: string; endsOn: string };
export const getBanners = (place: BannerPlace) => request<BannerItem[]>("GET", `/api/banners?place=${place}`);
export const addBannerImpression = (id: string) => request("POST", `/api/banners/${id}/impressions`);
export const addBannerClick = (id: string) => request("POST", `/api/banners/${id}/clicks`);
const ADMIN_BANNERS = "/api/admin/banners";
export const getAdminBanners = () => request<AdminBanner[]>("GET", ADMIN_BANNERS);
export function createBanner(banner: BannerInput, file: File | null) {
  const form = new FormData();
  form.append("banner", new Blob([JSON.stringify(banner)], { type: "application/json" }));
  if (file) form.append("file", file);
  return request("POST", ADMIN_BANNERS, form);
}
export const takeDownBanner = (id: string) => request("POST", `${ADMIN_BANNERS}/${id}/take-down`);

// 퀴즈(#1232)
export type QuizKind = "OX" | "CHOICE" | "SHORT";
/** answers는 OX면 O나 X 하나, CHOICE면 1부터 세는 보기의 번호 하나, SHORT면 인정할 답 모두다 */
export type QuizQuestion = { kind: QuizKind; text: string; choices: string[]; answers: string[]; seconds: number; imageId: string | null; explanation: string };
export type QuizDraft = { title: string; questions: QuizQuestion[] };
export type QuizSummary = { id: string; title: string; completed: boolean; questionCount: number; /** 관리자가 숨긴 까닭 */ hiddenReason: string | null; lastOpenedAt: string | null; updatedAt: string };
/** number가 null이면 퀴즈 전체에 관한 것이다 */
export type QuizMissing = { number: number | null; message: string };
export type Quiz = QuizDraft & Omit<QuizSummary, "questionCount"> & { missing: QuizMissing[] };
const QUIZZES = "/api/quizzes", quizPath = (id: string) => `${QUIZZES}/${encodeURIComponent(id)}`, quizRoom = (id: string) => `${QUIZZES}/rooms/${encodeURIComponent(id)}`;
export const getQuizzes = () => request<QuizSummary[]>("GET", QUIZZES);
export const getQuiz = (id: string) => request<Quiz>("GET", quizPath(id));
export const createQuiz = (body: QuizDraft) => request<Quiz>("POST", QUIZZES, body);
/** updatedAt은 마지막으로 받은 값. 그 뒤에 다른 곳에서 고쳤으면 저장하지 않고 QUIZ_CHANGED가 온다 */
export const putQuiz = (id: string, body: QuizDraft, updatedAt: string) => request<Quiz>("PUT", quizPath(id), { ...body, updatedAt });
export const completeQuiz = (id: string) => request<Quiz>("POST", `${quizPath(id)}/complete`);
export const deleteQuiz = (id: string) => request("DELETE", quizPath(id));
/** READY는 문제가 나오기 전의 3초다 */
export type QuizPhase = "LOBBY" | "READY" | "QUESTION" | "REVEAL" | "FINISHED" | "CLOSED";
/** HOST_LOST는 방장이 3분 동안 돌아오지 않은 것이다 */
export type QuizFinishReason = "COMPLETED" | "HOST_ENDED" | "HOST_LOST";
/** nickname은 이름을 고르는 방에서 방장도 풀 때만 적는다 */
export type QuizRoomSettings = { name: string; nicknameAllowed: boolean; hostPlays: boolean; nickname: string | null };
/** hostDeadline은 방장이 끊겼을 때만 있고, 이때까지 돌아오지 않으면 퀴즈를 마친다 */
export type QuizHosting = { id: string; name: string; quizTitle: string; phase: QuizPhase; hostConnected: boolean; hostDeadline: string; now: string };
/** nameDetail은 실명이 같은 사람이 있을 때 붙이는 학과와 학번이다 */
export type QuizPlayer = { id: string; name: string; nameDetail: string | null; host: boolean; mine: boolean };
/** READY에는 text가 null이다. myAnswer는 이미 낸 답이다 */
export type QuizRoomQuestion = { number: number; kind: QuizKind; seconds: number; startsAt: string; endsAt: string; text: string | null; choices: string[] | null; imageUrl: string | null; myAnswer: string | null };
/** players는 내지 않은 사람을 포함한 전체다. SHORT면 choices가 null이다 */
export type QuizCounts = { players: number; correct: number; wrong: number; unanswered: number; choices: Record<string, number> | null };
export type QuizReveal = { number: number; kind: QuizKind; text: string; choices: string[]; imageUrl: string | null; seconds: number; answers: string[]; explanation: string; counts: QuizCounts | null; myAnswer: string | null; myCorrect: boolean | null; myMillis: number | null };
/** rankChange는 오르면 양수다 */
export type QuizRank = { rank: number; rankChange: number; id: string; name: string; nameDetail: string | null; mine: boolean; correctCount: number; timeMillis: number };
/** 정답은 문제가 끝난 뒤의 reveal과 results에만 온다. CLOSED면 code, name, quizTitle이 null이다 */
export type QuizRoom = {
  id: string; code: string | null; name: string; quizTitle: string; questionCount: number; nicknameAllowed: boolean; hostPlays: boolean; version: number; phase: QuizPhase; /** 관리자가 닫은 까닭. 방장에게만 있다 */ closeReason: string | null;
  host: boolean; joined: boolean; round: number; playerCount: number; answeredCount: number; watcherCount: number; hostConnected: boolean; hostDeadline: string | null; /** 대기실에서만 있다 */ players: QuizPlayer[] | null;
  question: QuizRoomQuestion | null; reveal: QuizReveal | null; ranking: QuizRank[] | null; finishReason: QuizFinishReason | null; completedCount: number; results: QuizReveal[] | null; /** 서버의 시각 */ now: string;
};
export type QuizPulse = Pick<QuizRoom, "version" | "phase" | "playerCount" | "answeredCount" | "watcherCount" | "hostConnected" | "hostDeadline" | "now"> & { number: number };
export const createQuizRoom = (quizId: string, settings: QuizRoomSettings) => request<{ id: string }>("POST", `${QUIZZES}/rooms`, { quizId, settings });
/** 내가 방장이고 아직 끝나지 않은 방 */
export const getHostingQuizRooms = () => request<QuizHosting[]>("GET", `${QUIZZES}/rooms/hosting`);
export const findQuizRoom = (code: string) => request<{ id: string }>("GET", `${QUIZZES}/room-codes/${encodeURIComponent(code)}`);
/** 로그인하지 않았으면 구경하는 방을 받는다 */
export const getQuizRoom = (id: string, signedIn: boolean) => request<QuizRoom>("GET", `${quizRoom(id)}${signedIn ? "" : "/watch"}`);
/** 방이 바뀌었는지만 가볍게 묻는다. 구경하는 화면은 스스로 만든 watcherId를 보내 몇 명인지 세게 한다 */
export const getQuizPulse = (id: string, watcherId?: string) => request<QuizPulse>("GET", `${quizRoom(id)}/pulse${watcherId ? `?watcherId=${watcherId}` : ""}`);
/** 방장의 화면이 대신 부른다. 10초 동안 부르지 않으면 방장이 끊긴 것으로 본다 */
export const sendQuizHostPulse = (id: string) => request<QuizPulse>("POST", `${quizRoom(id)}/host-pulse`);
/** 나갔던 사람이 돌아올 때도 부른다. 그때는 쓰던 이름을 그대로 쓴다 */
export const joinQuizRoom = (id: string, nickname: string | null) => request<QuizRoom>("PUT", `${quizRoom(id)}/participation`, { nickname });
/** 방장이면 잠깐 나가기다 */
export const leaveQuizRoom = (id: string) => request("DELETE", `${quizRoom(id)}/participation`);
/** number는 화면에 보이던 문제의 번호이고 대기실이면 0이다. 그사이 넘어갔으면 아무 일도 하지 않고 지금 방을 준다 */
export const goNextQuiz = (id: string, number: number) => request<QuizRoom>("POST", `${quizRoom(id)}/next`, { number });
export const stopQuizQuestion = (id: string, number: number) => request<QuizRoom>("POST", `${quizRoom(id)}/stop`, { number });
export const endQuiz = (id: string) => request<QuizRoom>("POST", `${quizRoom(id)}/end`);
export const playQuizAgain = (id: string) => request<QuizRoom>("POST", `${quizRoom(id)}/again`);
export const answerQuiz = (id: string, number: number, answer: string) => request("POST", `${quizRoom(id)}/answers`, { number, answer });
/** result면 마지막 순위를, 아니면 방을 채팅방에 남긴다 */
export const shareQuizRoom = (id: string, body: { chatRoomId: string; clientMessageId: string; result: boolean }) => request("POST", `${quizRoom(id)}/shares`, body);
/** aboutQuiz면 문제를, 아니면 방과 이름을 신고한다 */
export const reportQuizRoom = (id: string, aboutQuiz: boolean, reason: ReportReason) => request("POST", `${quizRoom(id)}/reports`, { aboutQuiz, reason, detail: "" });
/** myRank는 풀지 않은 방장이면 null이다 */
export type QuizResultSummary = { roomId: string; round: number; roomName: string; quizTitle: string; host: boolean; finishedAt: string; finishReason: QuizFinishReason; completedCount: number; questionCount: number; playerCount: number; myRank: number | null; myCorrectCount: number | null };
export type QuizResult = Omit<QuizResultSummary, "myRank" | "myCorrectCount"> & { ranking: QuizRank[]; questions: QuizReveal[] };
export const getQuizResults = () => request<QuizResultSummary[]>("GET", `${QUIZZES}/results`);
export const getQuizResult = (roomId: string, round: string) => request<QuizResult>("GET", `${QUIZZES}/results/${encodeURIComponent(roomId)}/${encodeURIComponent(round)}`);
/** 문제 사진. 서버는 주소를 도메인 없이 준다 */
export const quizImageUrl = (path: string) => BASE_URL + path;
type AdminReport = { reason: ReportReason; detail: string; studentId: string; studentName: string; createdAt: string; handledAt: string | null; handledBy: string | null };
type Reported = { /** 처리한 신고까지 센다 */ reportCount: number; openReportCount: number };
export type AdminQuiz = Reported & { id: string; title: string; studentId: string | null; studentName: string | null; completed: boolean; questionCount: number; roomCount: number; hiddenReason: string | null; createdAt: string; updatedAt: string };
export type AdminQuizDetail = { quiz: AdminQuiz; questions: QuizQuestion[]; reports: AdminReport[] };
export type AdminQuizRoom = Reported & {
  id: string; code: string | null; name: string; quizId: string | null; quizTitle: string; /** 방장. 탈퇴했으면 null */ studentId: string | null; studentName: string | null; nicknameAllowed: boolean; hostPlays: boolean;
  phase: QuizPhase; round: number; number: number; questionCount: number; playerCount: number; watcherCount: number; closeReason: string | null; createdAt: string;
};
export type AdminQuizRoomDetail = { room: AdminQuizRoom; players: { round: number; name: string; studentId: string; studentName: string; correctCount: number; joinedAt: string; leftAt: string | null }[]; questions: QuizQuestion[]; reports: AdminReport[] };
const ADMIN_QUIZZES = "/api/admin/quizzes", adminQuiz = (id: string) => `${ADMIN_QUIZZES}/${encodeURIComponent(id)}`, adminQuizRoom = (id: string) => `${ADMIN_QUIZZES}/rooms/${encodeURIComponent(id)}`;
export const getAdminQuizzes = (filter: "all" | "reported" | "hidden", keyword: string) => request<AdminQuiz[]>("GET", `${ADMIN_QUIZZES}?reportedOnly=${filter === "reported"}&hiddenOnly=${filter === "hidden"}&keyword=${encodeURIComponent(keyword)}`);
export const getAdminQuiz = (id: string) => request<AdminQuizDetail>("GET", adminQuiz(id));
export const hideQuiz = (id: string, reason: string) => request("POST", `${adminQuiz(id)}/hide`, { reason });
export const restoreQuiz = (id: string) => request("POST", `${adminQuiz(id)}/restore`);
export const dismissQuizReports = (id: string) => request("PUT", `${adminQuiz(id)}/reports`);
export const getAdminQuizRooms = (reportedOnly: boolean) => request<AdminQuizRoom[]>("GET", `${ADMIN_QUIZZES}/rooms?reportedOnly=${reportedOnly}`);
export const getAdminQuizRoom = (id: string) => request<AdminQuizRoomDetail>("GET", adminQuizRoom(id));
export const closeQuizRoom = (id: string, reason: string) => request("POST", `${adminQuizRoom(id)}/close`, { reason });
export const dismissQuizRoomReports = (id: string) => request("PUT", `${adminQuizRoom(id)}/reports`);
/** 퀴즈와 방을 관리한 최근 기록 */
export const getQuizActions = () => request<AdminAction[]>("GET", `${ADMIN_QUIZZES}/actions`);
/** 퀴즈나 방에 있는 문제의 사진 */
export const adminQuizImageUrl = (place: "quiz" | "room", id: string, number: number) => `${BASE_URL}${place === "quiz" ? adminQuiz(id) : adminQuizRoom(id)}/questions/${number}/image`;

// 학생이 쓰는 AI 앱을 연결하기(#1233)
/** 학생이 AI 앱에 넣는 주소 */
export const AI_CONNECT_ADDRESS = `${BASE_URL}/mcp`;
/** 로그인한 뒤 허용을 이어 가는 서버의 주소. request는 물음표 뒤의 값이라 다른 사이트로 갈 수 없다 */
export const aiAuthorizeUrl = (request: string) => `${BASE_URL}/oauth2/authorize?${request}`;
/** clientName은 앱이 스스로 적은 이름이라 host와 함께 보인다. local이면 학생의 컴퓨터에서 도는 앱이다 */
export type AiConsent = { clientName: string; host: string; local: boolean; permissions: string[] };
export type AiConnection = { id: string; clientName: string; host: string; permissions: string[]; createdAt: string; lastUsedAt: string | null };
export type AdminAiConnection = { studentId: string; studentName: string; connection: AiConnection };
export const getAiConsent = (state: string) => request<AiConsent>("GET", `/api/mcp/consents?${new URLSearchParams({ state })}`);
/** 돌아갈 주소에는 한 번 쓰는 코드가 들어 있다. 화면, 로그, 저장소에 남기지 않는다 */
export const answerAiConsent = (state: string, allowed: boolean) => request<{ redirectUrl: string }>("POST", "/api/mcp/consents", { state, allowed });
export const getAiConnections = () => request<AiConnection[]>("GET", "/api/mcp/connections");
export const deleteAiConnection = (id: string) => request("DELETE", `/api/mcp/connections/${encodeURIComponent(id)}`);
export const getAdminAiConnections = (keyword: string) => request<AdminAiConnection[]>("GET", `/api/admin/mcp/connections?${new URLSearchParams({ keyword })}`);
export const deleteAdminAiConnection = (id: string) => request("DELETE", `/api/admin/mcp/connections/${encodeURIComponent(id)}`);
export const getAiConnectionActions = () => request<AdminAction[]>("GET", "/api/admin/mcp/actions");

// 미니게임(#1018). 혼자 하는 게임의 결과는 서버에 보내지 않는다
export type GameType = "LUNCH" | "LADDER" | "WHEEL";
export type GameStatus = { game: GameType; /** 거짓이면 잠시 쉬는 게임이다 */ enabled: boolean; /** 방에 들어올 수 있는 사람 수 */ capacity: number };
/** tone은 종류마다 다른 색의 번호다 */
export type FoodCategory = { id: string; name: string; tone: number };
export type GameFood = { id: string; categoryId: string; name: string; art: string | null; imageUrl: string | null };
export type GameFoods = { categories: FoodCategory[]; foods: GameFood[] };
/** imageUrl이 있으면 그 그림을, 없으면 art의 그림을, 둘 다 없으면 뚜껑 덮은 접시를 tone번째 색으로 보인다. detail은 종류나 식당이다 */
export type ReelFood = { name: string; detail: string; art: string | null; imageUrl: string | null; tone: number };
export type WheelItem = { name: string; /** 1~9. 클수록 자주 나온다 */ weight: number };
export type LunchSetup = { cafeteria: boolean; excludedCategoryIds: string[]; excludedNames: string[] };
export type GameSetup = { lunch: LunchSetup; /** 사람보다 적으면 나머지는 "통과"다 */ ladder: { outcomes: string[] }; /** people이면 방에 있는 사람으로 돌린다 */ wheel: { people: boolean; items: WheelItem[] } };
/** rungs는 [줄, 칸]이고 칸과 오른쪽 칸을 잇는다. ends는 names의 순서대로 도착한 자리다 */
export type LadderResult = { names: string[]; rungs: [number, number][]; outcomes: string[]; ends: number[] };
/** 그 게임의 것만 있고 나머지는 null이다. at은 멈춘 칸 안의 자리(0~1)다 */
export type GameResult = { title: string; detail: string; lunch: { reel: ReelFood[]; index: number } | null; ladder: LadderResult | null; wheel: { items: WheelItem[]; index: number; at: number } | null };
/** startsAt 전에는 result가 null이다 */
export type GameSpin = { number: number; game: GameType; startsAt: string; endsAt: string; result: GameResult | null };
export type GameHistory = { number: number; game: GameType; title: string; detail: string };
/** 방에서 쓰는 이름만 온다. code는 들어온 학생에게만, closeReason은 방장에게만 있다. closed면 이름과 setup이 비어 있다 */
export type GameRoom = {
  id: string; code: string | null; game: GameType; version: number; joined: boolean; host: boolean; watcherCount: number;
  participants: { id: string; name: string; host: boolean; mine: boolean }[]; spinCount: number; /** 지금 보일 결과. 고른 것을 바꾸면 null이 된다 */ spin: GameSpin | null; history: GameHistory[]; /** 서버의 시각 */ now: string;
} & ({ closed: false; closeReason: null; name: string; setup: GameSetup } | { closed: true; closeReason: string | null; name: null; setup: null });
const GAMES = "/api/games", gameRoom = (id: string) => `${GAMES}/rooms/${encodeURIComponent(id)}`;
export const getGames = () => request<GameStatus[]>("GET", GAMES);
export const getGameFoods = () => request<GameFoods>("GET", `${GAMES}/foods`);
/** 오늘의 교내 식당에서 고를 메뉴 */
export const getCafeteriaMenus = () => request<ReelFood[]>("GET", `${GAMES}/cafeteria-menus`);
export const createGameRoom = (body: { name: string; nickname: string; game: GameType; setup: GameSetup }) => request<{ id: string }>("POST", `${GAMES}/rooms`, body);
export const findGameRoom = (code: string) => request<{ id: string }>("GET", `${GAMES}/room-codes/${encodeURIComponent(code)}`);
/** 로그인하지 않았으면 구경하는 방을 받는다 */
export const getGameRoom = (id: string, signedIn: boolean) => request<GameRoom>("GET", `${gameRoom(id)}${signedIn ? "" : "/watch"}`);
/** 방이 바뀌었는지만 가볍게 묻는다. 구경하는 화면은 스스로 만든 watcherId를 보내 몇 명인지 세게 한다 */
export const getGamePulse = (id: string, watcherId?: string) => request<{ version: number; closed: boolean; watcherCount: number }>("GET", `${gameRoom(id)}/pulse${watcherId ? `?watcherId=${watcherId}` : ""}`);
export const joinGameRoom = (id: string, nickname: string) => request("PUT", `${gameRoom(id)}/participation`, { nickname });
export const leaveGameRoom = (id: string) => request("DELETE", `${gameRoom(id)}/participation`);
export const changeGameSetup = (id: string, game: GameType, setup: GameSetup) => request("PUT", `${gameRoom(id)}/setup`, { game, setup });
/** spinCount는 화면에 보이던 횟수다. 그사이 이미 돌렸으면 다시 돌리지 않고 지금 방을 준다 */
export const spinGame = (id: string, spinCount: number) => request<GameRoom>("POST", `${gameRoom(id)}/spins`, { spinCount });
/** number가 없으면 방을, 있으면 그 번째 결과를 채팅방에 남긴다 */
export const shareGame = (id: string, body: { chatRoomId: string; clientMessageId: string; number?: number }) => request("POST", `${gameRoom(id)}/shares`, body);
export const reportGameRoom = (id: string, reason: ReportReason) => request("POST", `${gameRoom(id)}/reports`, { reason, detail: "" });
export type AdminGame = { game: GameType; enabled: boolean; todayRoomCount: number; todayParticipantCount: number; openRoomCount: number };
export type AdminGameRoom = { id: string; code: string; name: string; game: GameType; /** 방을 연 학생. 탈퇴했으면 null */ studentId: string | null; studentName: string | null; participantCount: number; watcherCount: number; reportCount: number; /** 처리 전인 신고의 수 */ openReportCount: number; spinCount: number; closed: boolean; closeReason: string | null; createdAt: string };
export type AdminGameRoomDetail = {
  room: AdminGameRoom; setup: GameSetup; participants: { nickname: string; studentId: string; studentName: string; joinedAt: string; leftAt: string | null }[];
  spins: (GameHistory & { startsAt: string })[]; reports: { reason: ReportReason; detail: string; studentId: string; studentName: string; createdAt: string; handledAt: string | null; handledBy: string | null }[];
};
export type AdminFood = GameFood & { hidden: boolean; updatedAt: string };
const ADMIN_GAMES = "/api/admin/games";
export const getAdminGames = () => request<AdminGame[]>("GET", ADMIN_GAMES);
export const setGameEnabled = (game: GameType, enabled: boolean) => request("PUT", `${ADMIN_GAMES}/${game}/enabled`, { enabled });
export const getAdminGameRooms = (reportedOnly: boolean) => request<AdminGameRoom[]>("GET", `${ADMIN_GAMES}/rooms?reportedOnly=${reportedOnly}`);
export const getAdminGameRoom = (id: string) => request<AdminGameRoomDetail>("GET", `${ADMIN_GAMES}/rooms/${encodeURIComponent(id)}`);
/** 게임, 방, 음식을 관리한 최근 기록 */
export const getGameActions = () => request<AdminAction[]>("GET", `${ADMIN_GAMES}/actions`);
export const closeGameRoom = (id: string, reason: string) => request("POST", `${ADMIN_GAMES}/rooms/${id}/close`, { reason });
/** 신고를 문제없음으로 끝낸다 */
export const dismissGameReports = (id: string) => request("PUT", `${ADMIN_GAMES}/rooms/${id}/reports`);
/** 숨긴 음식과 음식이 없는 종류까지 모두 준다 */
export const getAdminFoods = () => request<{ categories: FoodCategory[]; foods: AdminFood[] }>("GET", `${ADMIN_GAMES}/foods`);
/** id가 없으면 새로 넣는다. removeImage는 올린 그림을 뺀다 */
export function saveFood(id: string | null, food: { name: string; categoryId: string; removeImage: boolean }, file: File | null) {
  const form = new FormData();
  form.append("food", new Blob([JSON.stringify(food)], { type: "application/json" }));
  if (file) form.append("file", file);
  return request(id ? "PUT" : "POST", `${ADMIN_GAMES}/foods${id ? `/${id}` : ""}`, form);
}
export const setFoodHidden = (id: string, hidden: boolean) => request("PUT", `${ADMIN_GAMES}/foods/${id}/hidden`, { hidden });
/** 넣은 음식의 수를 받는다 */
export const createFoods = (foods: { name: string; categoryId: string }[]) => request<number>("POST", `${ADMIN_GAMES}/foods/bulk`, { foods });
/** id가 없으면 새로 만든다 */
export const saveFoodCategory = (id: string | null, name: string) => request(id ? "PUT" : "POST", `${ADMIN_GAMES}/food-categories${id ? `/${id}` : ""}`, { name });

const ADMIN_EVENTS = "/api/admin/events";
export const getAdminEvents = (page: number) => request<Paged<EventSummary>>("GET", `${ADMIN_EVENTS}?page=${page}`);
export const getAdminEventStatus = (id: string) => request<EventStatus>("GET", `${ADMIN_EVENTS}/${id}/status`);
export const cancelEventByAdmin = (id: string) => request("POST", `${ADMIN_EVENTS}/${id}/cancel`);

// 친구(#905). 목록, 요청, 받기는 위의 피드가 함께 쓴다
const FRIENDS = "/api/friends";
export const getFriendRequests = () => request<{ received: Friend[]; sent: Friend[] }>("GET", `${FRIENDS}/requests`);
/** 학번 전체나 이름 전체가 같은 학생 */
export const searchFriends = (keyword: string) => request<Friend[]>("POST", `${FRIENDS}/search`, { keyword });
/** 거절, 요청 취소, 친구 끊기 */
export const removeFriend = (memberId: string) => request("DELETE", `${FRIENDS}/${memberId}`);
export const blockFriend = (memberId: string) => request("PUT", `${FRIENDS}/${memberId}/block`);
export const openFriendChat = (memberId: string) => request<{ id: string }>("POST", `${FRIENDS}/${memberId}/chat`);
export const createFriendCode = () => request<{ code: string; path: string; expiresAt: string }>("POST", `${FRIENDS}/codes`);
export const getFriendCodeOwner = (code: string) => request<Friend>("GET", `${FRIENDS}/codes/${encodeURIComponent(code)}`);
export const addFriendByCode = (code: string) => request<Friend>("POST", `${FRIENDS}/codes/${encodeURIComponent(code)}`);
export const setSearchable = (searchable: boolean) => request<Me>("PUT", "/api/me/searchable", { searchable });

// 집현캠퍼스의 내 과목(#902). url은 집현캠퍼스에서 여는 주소다
/** passwordRequired면 학교가 저장한 비밀번호를 거절했다. checkedAt은 마지막으로 다 모은 때이고 아직 모으지 못했으면 null이다 */
export type EcampusConnection = { connected: boolean; passwordRequired: boolean; collecting: boolean; connectedAt: string | null; checkedAt: string | null };
/** 과목 이름 아래에 보일지 고르는 정보 */
export type CourseInfo = "COURSE_NUMBER" | "SECTION" | "INSTRUCTOR";
/** courseNumber와 section이 모두 있어야 과목 채팅방과 이어진다. 시간표에서 찾지 못하면 slots가 비어 있다. mutedKinds는 이 과목에서 끈 알림이다 */
export type EcampusCourse = {
  id: number; name: string; courseNumber: string | null; section: string | null; extracurricular: boolean; slots: { day: string; start: string; end: string }[]; room: string | null; instructor: string | null;
  newNoticeCount: number; newMaterialCount: number; todoCount: number; mutedKinds: string[]; url: string;
};
export type EcampusPostKind = "NOTICE" | "MATERIAL";
/** readable이 아니면 url로 집현캠퍼스에서 연다 */
export type EcampusPost = { id: string; courseId: number; kind: EcampusPostKind; title: string; postedOn: string | null; unread: boolean; readable: boolean; url: string };
/** startsAt은 영상에만 있다. done은 냈거나 다 봤는지이고 집현캠퍼스가 알려 주지 않으면 null이다 */
export type EcampusTask = { id: string; courseId: number; courseName: string; kind: "ASSIGNMENT" | "VIDEO"; title: string; startsAt: string | null; endsAt: string | null; done: boolean | null; url: string };
/** todos는 끝내지 않은 것부터, notices와 materials는 새것부터 5개다 */
export type EcampusCourseDetail = { course: EcampusCourse; hiddenInfo: CourseInfo[]; todos: EcampusTask[]; notices: EcampusPost[]; noticeCount: number; materials: EcampusPost[]; materialCount: number };
export type EcampusCourses = { term: { year: number; code: string; name: string }; checkedAt: string | null; hiddenInfo: CourseInfo[]; courses: EcampusCourse[] };
/** content는 줄바꿈이 든 글자이고 attachments는 파일 이름이다 */
export type EcampusPostDetail = { post: EcampusPost; courseName: string; postedAt: string | null; content: string; attachments: string[]; hasImages: boolean };
const ECAMPUS = "/api/ecampus";
export const getEcampusConnection = () => request<EcampusConnection>("GET", `${ECAMPUS}/connection`);
export const connectEcampus = () => request<EcampusConnection>("POST", `${ECAMPUS}/connection`);
/** 모은 것을 바로 지운다 */
export const disconnectEcampus = () => request("DELETE", `${ECAMPUS}/connection`);
export const refreshEcampus = () => request<EcampusConnection>("POST", `${ECAMPUS}/refresh`);
export const getEcampusCourses = () => request<EcampusCourses>("GET", `${ECAMPUS}/courses`);
/** 보낸 것만 바뀐다. true면 보인다 */
export const changeCourseInfo = (info: Partial<Record<CourseInfo, boolean>>) => request<{ hiddenInfo: CourseInfo[] }>("PATCH", `${ECAMPUS}/course-info`, { info });
/** 보낸 것만 바뀐다. true면 받는다 */
export const changeCourseNotifications = (id: number, kinds: Record<string, boolean>) => request<{ mutedKinds: string[] }>("PATCH", `${ECAMPUS}/courses/${id}/notifications`, { kinds });
export const getEcampusDeadlines = () => request<EcampusTask[]>("GET", `${ECAMPUS}/deadlines`);
export const getEcampusCourse = (id: string) => request<EcampusCourseDetail>("GET", `${ECAMPUS}/courses/${encodeURIComponent(id)}`);
export const getEcampusPosts = (id: string, kind: EcampusPostKind, page: number) => request<PageOf<EcampusPost>>("GET", `${ECAMPUS}/courses/${encodeURIComponent(id)}/posts?kind=${kind}&page=${page}`);
export const readEcampusPosts = (id: string, kind: EcampusPostKind) => request("PUT", `${ECAMPUS}/courses/${encodeURIComponent(id)}/posts/read?kind=${kind}`);
export const getEcampusPost = (id: string) => request<EcampusPostDetail>("GET", `${ECAMPUS}/posts/${encodeURIComponent(id)}`);
export const readEcampusPost = (id: string) => request("PUT", `${ECAMPUS}/posts/${encodeURIComponent(id)}/read`);

// 할 일(#957). 날짜는 YYYY-MM-DD다. 반복하는 할 일은 id 하나가 여러 날에 있어 어느 날의 것인지 day로 보낸다
export type Weekday = "MONDAY" | "TUESDAY" | "WEDNESDAY" | "THURSDAY" | "FRIDAY" | "SATURDAY" | "SUNDAY";
export type TodoCategoryInput = { name: string; tone: number; /** 친구에게 보여 주는지 */ friendsVisible: boolean };
export type TodoCategory = TodoCategoryInput & { id: string };
/** repeatDays가 비어 있으면 한 번만, 7개면 매일 한다 */
export type Todo = { id: string; content: string; repeatDays: Weekday[]; done: boolean; cheerCount: number };
/** 반복하면 date부터 시작한다 */
export type TodoInput = { content: string; categoryId: string; date: string; repeatDays: Weekday[] };
/** 이 날로 정한 약속. endTime은 24:00일 수 있다 */
export type TodoMeet = { id: string; name: string; time: { date: string; startTime: string; endTime: string } };
export type TodoDay = { date: string; categories: (TodoCategory & { todos: Todo[] })[]; /** 집현캠퍼스 마감. shown은 보기로 했는지다 */ deadlines: { connected: boolean; shown: boolean; tasks: EcampusTask[] }; meets: TodoMeet[] };
/** 마감은 세고 약속은 세지 않는다 */
export type TodoCount = { date: string; total: number; done: number };
export type TodoSetting = { categories: TodoCategory[]; showDeadlines: boolean; connected: boolean };
/** doneCount는 친구에게 보여 주는 할 일 가운데 오늘 한 수다 */
export type TodoFriend = FeedMember & { doneCount: number };
export type FriendTodo = { id: string; content: string; done: boolean; /** 내가 응원했는지 */ cheered: boolean };
export type FriendTodoDay = { date: string; categories: { id: string; name: string; tone: number; todos: FriendTodo[] }[] };
const TODOS = "/api/todos";
export const getTodoDay = (day: string) => request<TodoDay>("GET", `${TODOS}/days/${day}`);
/** 한 번에 42일까지 */
export const getTodoCounts = (from: string, to: string) => request<TodoCount[]>("GET", `${TODOS}/days?from=${from}&to=${to}`);
export const createTodo = (body: TodoInput) => request<{ id: string }>("POST", TODOS, body);
/** 반복하던 것은 day부터 바뀌고 새 id가 생길 수 있다 */
export const putTodo = (id: string, day: string, body: TodoInput) => request<{ id: string }>("PUT", `${TODOS}/${id}/days/${day}`, body);
/** FOLLOWING이면 이 날부터 모두 지운다 */
export const deleteTodo = (id: string, day: string, scope: "DAY" | "FOLLOWING") => request("DELETE", `${TODOS}/${id}/days/${day}?scope=${scope}`);
export const setTodoDone = (id: string, day: string, done: boolean) => request(done ? "PUT" : "DELETE", `${TODOS}/${id}/days/${day}/done`);
export const getTodoSetting = () => request<TodoSetting>("GET", `${TODOS}/settings`);
export const putTodoDeadlines = (showDeadlines: boolean) => request("PUT", `${TODOS}/settings`, { showDeadlines });
export const createTodoCategory = (body: TodoCategoryInput) => request<{ id: string }>("POST", `${TODOS}/categories`, body);
export const putTodoCategory = (id: string, body: TodoCategoryInput) => request("PUT", `${TODOS}/categories/${id}`, body);
export const putTodoCategoryOrder = (categoryIds: string[]) => request("PUT", `${TODOS}/categories/order`, { categoryIds });
/** 그 분류의 할 일도 지운다 */
export const deleteTodoCategory = (id: string) => request("DELETE", `${TODOS}/categories/${id}`);
export const getTodoFriends = () => request<TodoFriend[]>("GET", `${TODOS}/friends`);
export const getFriendTodoDay = (memberId: string, day: string) => request<FriendTodoDay>("GET", `${TODOS}/friends/${encodeURIComponent(memberId)}/days/${day}`);
export const setTodoCheer = (id: string, day: string, cheered: boolean) => request(cheered ? "PUT" : "DELETE", `${TODOS}/${id}/days/${day}/cheer`);

/** 연구실 모집. 글은 커뮤니티 글이라 지우기, 댓글, 좋아요, 신고, 차단, 첨부 파일은 커뮤니티 것을 쓴다 */
export type LabPostType = "RECRUIT" | "PROMOTION";
export type LabTarget = "UNDERGRADUATE" | "MASTER" | "DOCTOR";
/** professorKey는 교수가 지금 목록에 없으면 null, state는 홍보 글이면 null이다. 날짜는 YYYY-MM-DD */
export type LabPost = {
  id: string; type: LabPostType; title: string; professorKey: string | null; professorName: string; departments: string[]; researchField: string;
  targets: LabTarget[]; startsOn: string | null; endsOn: string | null; state: "NOT_YET" | "OPEN" | "CLOSED" | null; author: string; commentCount: number; createdAt: string;
};
export type LabPostDetail = { post: LabPost; content: string; applyMethod: string; mine: boolean; liked: boolean; likeCount: number; files: Attachment[] };
/** 고칠 때 professorKey가 null이면 연구실을 그대로 둔다 */
export type LabPostInput = Pick<LabPost, "type" | "title" | "professorKey" | "researchField" | "targets" | "startsOn" | "endsOn"> & { content: string; applyMethod: string; fileIds: string[]; authorDisplay?: AuthorDisplay };
export type LabPostFilter = { query: string; department: string; target: LabTarget | ""; type: LabPostType | ""; professorKey: string; openOnly: boolean };
const LAB_POSTS = "/api/lab-posts";
export const getLabPosts = (filter: LabPostFilter, page: number) =>
  MOCK ? mockLabs.getLabPosts(filter, page) : request<PageOf<LabPost>>("GET", `${LAB_POSTS}?${new URLSearchParams({ ...filter, openOnly: String(filter.openOnly), page: String(page) })}`);
export const getSimilarLabPosts = (filter: LabPostFilter): Promise<LabPost[]> =>
  MOCK ? Promise.resolve([]) : request<LabPost[]>("GET", `${LAB_POSTS}/similar?${new URLSearchParams({ ...filter, openOnly: String(filter.openOnly) })}`);
export const getLabPost = (id: string) => (MOCK ? mockLabs.getLabPost(id) : request<LabPostDetail>("GET", `${LAB_POSTS}/${encodeURIComponent(id)}`));
export const createLabPost = (body: LabPostInput) => (MOCK ? mockLabs.createLabPost(body) : request<{ id: string }>("POST", LAB_POSTS, body)).then(markPosted);
export const putLabPost = (id: string, body: LabPostInput) => (MOCK ? mockLabs.putLabPost(id, body) : request("PUT", `${LAB_POSTS}/${id}`, body));
export const getBlocks = () => request<Block[]>("GET", `${COMMUNITY}/blocks`);
export const deleteBlock = (id: string) => request("DELETE", `${COMMUNITY}/blocks/${id}`);
export const getCommunityNotifications = (page: number) => request<PageOf<CommunityNotification>>("GET", `${COMMUNITY}/notifications?page=${page}`);
export const getUnreadCount = () => request<{ count: number }>("GET", `${COMMUNITY}/notifications/unread-count`);
export const readNotification = (id: string) => request("PUT", `${COMMUNITY}/notifications/${id}/read`);
export const readAllNotifications = () => request("PUT", `${COMMUNITY}/notifications/read`);

export const getCampusMap = (): Promise<CampusMapData> => (MOCK ? mock.getCampusMap() : loadCampusMap());
/** 학교에서 받은 학사일정. 고정 응답은 빈 목록이라 lib/schedule.ts가 저장소의 파일을 읽는다. */
export const getCampusSchedules = (): Promise<{ title: string; from: string; to: string }[]> => (MOCK ? Promise.resolve([]) : request("GET", "/api/campus/schedules"));
export const getCafeterias = (): Promise<Cafeteria[]> => (MOCK ? mock.getCafeterias() : request<Cafeteria[]>("GET", "/api/campus/cafeterias"));
export const getFacilities = (): Promise<Facility[]> => (MOCK ? mock.getFacilities() : request<Facility[]>("GET", "/api/campus/facilities"));
export const getProfessors = (): Promise<Professor[]> => (MOCK ? mock.getProfessors() : request<Professor[]>("GET", "/api/campus/professors"));
/** 연구분야의 뜻이 검색어와 가까운 교수의 id. 가까운 순서이고, AI가 답하지 못하면 비어 있다 */
export const getSimilarProfessorIds = (query: string): Promise<string[]> => (MOCK ? Promise.resolve([]) : request<string[]>("GET", `/api/campus/professors/similar?query=${encodeURIComponent(query)}`));
export const getProfessor = (id: string): Promise<Professor> => (MOCK ? mock.getProfessor(id) : request<Professor>("GET", `/api/campus/professors/${encodeURIComponent(id)}`));
export const getGraduateSchools = (): Promise<GraduateSchool[]> => (MOCK ? mock.getGraduateSchools() : request<GraduateSchool[]>("GET", "/api/campus/graduate-schools"));
/** 그 대학원 게시판의 최근 공지 10건 */
export const getGraduateNotices = (name: string): Promise<DocumentCard[]> =>
  MOCK ? mock.getGraduateNotices(name) : request<DocumentCard[]>("GET", `/api/campus/graduate-schools/notices?name=${encodeURIComponent(name)}`);
export const getHome = (): Promise<HomeData> => (MOCK ? mock.getHome() : readHome());
/** 학교 밖 공모전 추천(5건까지). 다른 구역이 기다리지 않게 홈 자료와 따로 부른다. */
export const getContests = () => (MOCK ? mock.getContests() : request<ContestRecommendation[]>("GET", "/api/me/recommendations/contests"));
/** 대외활동 추천. 모양은 공모전과 같다. */
export const getActivities = () => (MOCK ? mock.getActivities() : request<ContestRecommendation[]>("GET", "/api/me/recommendations/activities"));
/** 서버의 공지 요약과, 학과 게시판 글이면 그 학과들. */
type BoardNotice = { notice: DocumentCard & { source: string; applyStart: string | null; applyEndTime: string | null }; departments: string[] | null };
type ServerRecommendation = { notice: DocumentCard; saved: boolean; verdict: Recommended["verdict"]; why: string; conditions: ServerCondition[] };
type ServerActivity = Omit<Activity, "byCategory"> & {
  byCategory: (Omit<Activity["byCategory"][number], "notices"> & { notices: { notice: DocumentCard; kind: KnowledgeNotice["kind"]; at: string }[] })[];
};
// 그래프에 적는 짧은 이름: 앞의 [부서] 머리말을 빼고 줄인다
const SHORT_LENGTH = 12;
function shortTitle(title: string): string {
  const text = title.replace(/^(\s*\[[^\]]*\])+\s*/, "") || title;
  return text.length > SHORT_LENGTH ? `${text.slice(0, SHORT_LENGTH).trimEnd()}…` : text;
}
async function readActivity(): Promise<Activity> {
  const activity = await request<ServerActivity>("GET", "/api/me/activity");
  return {
    ...activity,
    byCategory: activity.byCategory.map((g) => ({
      ...g, notices: g.notices.map(({ notice: n, kind, at }) => ({ id: n.id, title: n.title, short: shortTitle(n.title), kind, at, applyEnd: n.applyEnd, status: n.status })),
    })),
  };
}
const readRecommended = () => request<ServerRecommendation[]>("GET", "/api/me/recommendations").then((rows): Recommended[] => rows.map(({ notice, saved, verdict, why, conditions }) => ({
  ...notice, saved, verdict, why, preview: conditions.slice(0, 3).map((c) => ({ text: c.text, result: c.result ?? null })),
})));
/** 홈에서 한 번에 받는 신청 가능 공지의 수 */
const OPEN_PAGE_SIZE = 6;
const readOpenPage = (page: number, category: string | null, major?: string): Promise<OpenPage> => {
  const query = new URLSearchParams({ page: String(page), size: String(OPEN_PAGE_SIZE), ...(category && { category }), ...(major && { department: major }) });
  return request<{ content: Omit<OpenNotice, "mileage">[]; page: { totalElements: number } }>("GET", `/api/notices/open?${query}`)
    .then(({ content, page: { totalElements } }) => ({ rows: content.map((n) => ({ ...n, mileage: null })), total: totalElements }));
};
/** 지금 신청할 수 있는 글 한 쪽. page는 0부터, category가 null이면 모든 분야다. */
export const getOpenPage = (page: number, category: string | null, major?: string): Promise<OpenPage> =>
  MOCK ? mock.getOpenPage(page, OPEN_PAGE_SIZE, category) : readOpenPage(page, category, major);
async function readOpen(major?: string): Promise<HomeData["open"]> {
  const [first, categories] = await Promise.all([
    readOpenPage(0, null, major),
    request<CategoryCount[]>("GET", `/api/notices/open/categories${major ? `?${new URLSearchParams({ department: major })}` : ""}`),
  ]);
  return { ...first, categories };
}
async function readHome(): Promise<HomeData> {
  // 로그인 정보를 못 읽어도 공개 공지는 보인다
  const meRequest = getMe().catch(() => undefined);
  const [open, closing, upcoming, me] = await Promise.all([
    meRequest.then((m) => readOpen(m?.major)),
    request<BoardNotice[]>("GET", "/api/notices/closing-today"),
    // 받지 못해도 지금 신청할 수 있는 공지는 보인다
    request<UpcomingNotice[]>("GET", "/api/notices/upcoming").catch(() => []),
    meRequest,
  ]);
  // 내 값 요청이 실패해도 공개 공지는 보인다
  const [saves, recommended, activity] = me
    ? await Promise.all([getSaves().catch(() => null), readRecommended().catch(() => null), readActivity().catch(() => null)])
    : [[], me === null ? [] : null, null];
  const saved = new Set(saves?.map((r) => r.id)), today = localDate();
  const isClosing = (n: DocumentCard) => n.status === "CURRENT" && n.applyEnd === today;
  const mine = saves && recommended && [
    ...saves.filter(isClosing).map((n) => ({ ...n, saved: true, eligible: false })),
    ...recommended.filter((n) => isClosing(n) && n.verdict === "ELIGIBLE" && !saved.has(n.id)).map((n) => ({ ...n, saved: false, eligible: true })),
  ];
  return {
    open,
    upcoming,
    closingToday: me ? mine : closing.filter((c) => forMajor(c.departments)).map(({ notice: n }) => ({ ...n, saved: false, eligible: false })),
    recommended,
    eligibleNow: activity?.eligibleNow ?? 0,
    knowledge: activity && { groups: activity.byCategory, saved: activity.saved, closingThisWeek: activity.closingThisWeek },
    unlocks: activity?.unlocks ?? { gpa: 0, language: 0, secondMajor: 0 },
  };
}
/** 모은 공지 한 쪽. 최근에 올라온 순서고, 마감된 공지도 있다. page는 0부터, category가 null이면 모든 분야다. */
export const getNotices = (category: string | null, page: number) =>
  request<Paged<DocumentCard>>("GET", `/api/notices?${new URLSearchParams({ page: String(page), ...(category && { category }) })}`);
/** 공지 상세. 로그인 없이 열리고, 로그인 전에는 판정과 저장 여부가 비어 있다. */
export const getNotice = (id: string): Promise<NoticeDetail> => (MOCK ? mock.getNotice(id) : fetchNotice(id));
/** 내용이 비슷하고 지금 신청할 수 있는 공지. 가까운 순서로 3개까지다. */
export const getSimilarNotices = (id: string) => request<DocumentCard[]>("GET", `/api/notices/${encodeURIComponent(id)}/similar`);

type ServerCondition = { type: NoticeCondition["field"]; text: string; evidence: string; result?: ConditionResult; basis?: string | null };
type ServerProgram = { program: string | null; verdict?: Verdict; conditions: ServerCondition[] };
type ServerNotice = Omit<NoticeDetail, "saved" | "verdict" | "place" | "eligibility"> & { place: { text: string; buildings: string[] } | null; eligibility: ServerProgram[] };

async function fetchNotice(id: string): Promise<NoticeDetail> {
  const path = encodeURIComponent(id);
  const [notice, mine] = await Promise.all([
    request<ServerNotice>("GET", `/api/notices/${path}`),
    // 로그인 전(401)이거나 판정만 실패해도 상세는 연다
    request<{ saved: boolean; verdict: Verdict | null; programs: ServerProgram[] }>("GET", `/api/me/notices/${path}/eligibility`).catch(() => null),
  ]);
  // 신청이 끝난 공지는 판정을 보이지 않는다
  const judged = mine && notice.applyState !== "CLOSED" ? mine : null;
  return {
    ...notice,
    saved: mine?.saved ?? false,
    verdict: judged?.verdict ?? null,
    place: notice.place && { text: notice.place.text, buildings: notice.place.buildings.map((name) => ({ id: name, name })) },
    eligibility: (judged?.programs ?? notice.eligibility).map((g) => ({
      program: g.program, verdict: g.verdict ?? null,
      conditions: g.conditions.map((c) => ({ field: c.type, text: c.text, evidence: c.evidence, result: c.result ?? null, basis: c.basis ?? null })),
    })),
  };
}
/** 평점, 어학 점수, 복수전공·부전공, 하고 싶은 일을 고친다. null은 지운다. 고친 뒤의 내 정보를 돌려준다. */
export const saveProfile = (patch: Partial<Profile & { careerGoal: string | null }>) => (MOCK ? mock.saveProfile(patch) : request<Me>("PATCH", "/api/me/profile", patch));
export const saveIntroduction = (introduction: Introduction) => (MOCK ? mock.saveIntroduction(introduction) : request<Me>("PUT", "/api/me/introduction", introduction));
/** 서버의 사진 주소(photoUrl)를 화면에서 여는 주소로 바꾼다 */
export const profilePhotoSrc = (path: string) => `${BASE_URL}${path}`;
export async function savePhoto(photo: Blob): Promise<Me> {
  const { id } = await uploadImage("PROFILE_PHOTO", new File([photo], "profile.jpg", { type: photo.type }));
  return request<Me>("PUT", "/api/me/photo", { photoId: id });
}
export const deletePhoto = () => request<Me>("DELETE", "/api/me/photo");
export const saveAvatar = (avatar: AvatarCode) => (MOCK ? mock.saveAvatar(avatar) : request<Me>("PUT", "/api/me/avatar", { avatar }));
/** 공개하지 않았거나 없는 회원이면 404다. */
export const getPublicProfile = (memberId: string) => (MOCK ? mock.getPublicProfile(memberId) : request<PublicProfile>("GET", `/api/members/${encodeURIComponent(memberId)}/profile`));
export const reportProfile = (memberId: string, reason: ReportReason) => request("PUT", `/api/members/${encodeURIComponent(memberId)}/report`, { reason });
/** 하나는 남아야 해서 마지막 분야는 서버가 막는다 */
export const removeInterest = (code: string) => (MOCK ? mock.removeInterest(code) : request<Me>("DELETE", `/api/me/interests/${encodeURIComponent(code)}`));
export const addInterest = (code: string) => (MOCK ? mock.addInterest(code) : request<Me>("POST", "/api/me/interests", { code }));
export const getCompetency = (): Promise<Competency> => (MOCK ? mock.getCompetency() : request<Competency>("GET", "/api/me/competency"));
export const consentCompetency = (): Promise<void> => (MOCK ? mock.consentCompetency() : request("PUT", "/api/me/competency/consent"));
export const getGraduationPlan = (): Promise<GraduationPlan> => (MOCK ? mock.getGraduationPlan() : request<GraduationPlan>("GET", "/api/me/academic/plan"));
export const getNextCourses = (): Promise<NextCourses> => (MOCK ? mock.getNextCourses() : request<NextCourses>("GET", "/api/me/academic/next-courses"));
export const getAcademic = (): Promise<Academic> => (MOCK ? mock.getAcademic() : request<Academic>("GET", "/api/me/academic"));
/** 학교 접속이 끊겼으면 SCHOOL_LOGIN_REQUIRED다. */
export const getSchoolFinance = (): Promise<SchoolFinance> => (MOCK ? mockSchoolRecords.getSchoolFinance() : request<SchoolFinance>("GET", "/api/me/academic/finance"));
export const getCurrentGrades = (): Promise<CurrentGrades> => (MOCK ? mockSchoolRecords.getCurrentGrades() : request<CurrentGrades>("GET", "/api/me/academic/current-grades"));
/** 이번 학기 과목에 남은 강의평가와 강의의견. 강의평가 대상이 아니면 surveys가 비어 있고, 학교에서 의견 상태를 읽지 못했으면 opinion이 UNKNOWN이다. */
export type EvaluationCourse = { courseNumber: string; section: string; name: string; surveys: { instructor: string; done: boolean }[]; opinion: "DONE" | "LEFT" | "UNKNOWN" };
export type EvaluationTerm = { open: boolean; term: Term | null; from: string | null; to: string | null; courses: EvaluationCourse[] };
/** 학교가 준 문항. 이미 끝낸 강의평가는 오지 않는다. reviewed면 내 강의평으로 초안을 만들 수 있다. */
export type SurveyForm = { instructor: string; questions: { number: number; text: string; options: { value: string; label: string }[] }[]; written: string[] };
export type EvaluationForm = { surveys: SurveyForm[]; reviewed: boolean };
/** 근거가 없는 문항은 answers에 없고 의견은 빈 글자다. */
export type EvaluationDraft = { surveys: { instructor: string; answers: { number: number; value: string }[] }[]; good: string; improve: string };
export type OpinionInput = { good: string; improve: string; extra: string; secret: boolean; anonymous: boolean };
const evaluationPath = (course: Pick<EvaluationCourse, "courseNumber" | "section">) => `/api/me/evaluations/${encodeURIComponent(course.courseNumber)}/${encodeURIComponent(course.section)}`;
export const getEvaluations = (): Promise<EvaluationTerm> => (MOCK ? mockEvaluations.getEvaluations() : request<EvaluationTerm>("GET", "/api/me/evaluations"));
export const getEvaluationForm = (course: EvaluationCourse): Promise<EvaluationForm> => (MOCK ? mockEvaluations.getEvaluationForm(course) : request<EvaluationForm>("GET", evaluationPath(course)));
export const draftEvaluation = (course: EvaluationCourse): Promise<EvaluationDraft> => (MOCK ? mockEvaluations.draftEvaluation(course) : request<EvaluationDraft>("POST", `${evaluationPath(course)}/draft`));
/** 학교에 실제로 등록한다. 등록한 강의평가는 고칠 수 없다. */
export const submitSurvey = (course: EvaluationCourse, body: { instructor: string; answers: { number: number; value: string }[]; written: string[] }): Promise<void> =>
  MOCK ? mockEvaluations.submitSurvey(course, body.instructor) : request("POST", `${evaluationPath(course)}/survey`, body);
export const submitOpinion = (course: EvaluationCourse, body: OpinionInput): Promise<void> => (MOCK ? mockEvaluations.submitOpinion(course) : request("POST", `${evaluationPath(course)}/opinion`, body));
/** 비밀번호를 확인하고 성적과 시간표를 지금 받는다. 처음이면 동의도 남긴다. */
export const receiveAcademic = (password: string): Promise<Academic> => (MOCK ? mock.receiveAcademic(password) : request<Academic>("POST", "/api/me/academic", { password }));
export const withdrawAcademicConsent = (): Promise<void> => (MOCK ? mock.withdrawAcademicConsent() : request("DELETE", "/api/me/academic/consent"));
/** 빌릴 수 있는 강의실 하나. autoConfirmed면 신청하자마자 확정된다. remark는 학교가 적어 둔 안내다. */
export type Classroom = { id: string; building: string; room: string; capacity: number; autoConfirmed: boolean; remark: string | null };
/** date는 2026-12-28, start·end는 18:00꼴이다. */
export type ClassroomSlot = { date: string; start: string; end: string; people: number };
export type ReservationForm = { purpose: string; organization: string; professor: string; phone: string };
/** 내 강의실 예약. 사용허가서에 옮겨 적을 값이 모두 들어 있다. confirmed가 거짓이면 학교가 확인하고 있다. */
export type Reservation = ClassroomSlot & ReservationForm & { number: string; confirmed: boolean; building: string; room: string; studentId: string; name: string; department: string };
/** 서버가 학교 접속을 잃었을 때의 까닭. 비밀번호를 받아 connectSchool로 잇는다. */
export const SCHOOL_LOGIN_REQUIRED = "SCHOOL_LOGIN_REQUIRED";
const shapeReservation = (r: Reservation): Reservation => ({ ...r, start: r.start.slice(0, 5), end: r.end.slice(0, 5) });
export const connectSchool = (password: string): Promise<void> => (MOCK ? mockClassrooms.connectSchool() : request("POST", "/api/me/classrooms/connection", { password }));
export const findClassrooms = ({ date, start, end, people }: ClassroomSlot): Promise<Classroom[]> =>
  MOCK ? mockClassrooms.findClassrooms(people) : request<Classroom[]>("GET", `/api/me/classrooms?${new URLSearchParams({ date, start, end, people: String(people) })}`);
export const getReservations = (): Promise<Reservation[]> =>
  MOCK ? mockClassrooms.getReservations() : request<Reservation[]>("GET", "/api/me/classrooms/reservations").then((rows) => rows.map(shapeReservation));
/** 예약으로 채운 사용허가서 PDF. 확정된 예약만 된다. 고정 응답이 없어 항상 서버에 묻는다. */
export const getPermit = (number: string): Promise<Blob> => send("GET", `/api/me/classrooms/reservations/${encodeURIComponent(number)}/permit`).then((it) => it.blob());
export const reserveClassroom = (classroomId: string, slot: ClassroomSlot, form: ReservationForm): Promise<Reservation> =>
  MOCK ? mockClassrooms.reserveClassroom(classroomId, slot, form) : request<Reservation>("POST", "/api/me/classrooms/reservations", { classroomId, ...slot, ...form, noticeRead: true }).then(shapeReservation);
// 학술정보원 스터디룸과 S-Lounge (#583). 빈 방은 로그인하지 않아도 본다.
export type SpaceKind = "STUDY" | "LOUNGE";
/** 오늘부터 일주일 뒤까지의 하루. FREE_USE는 예약 없이 쓰는 날(방학 중 S-Lounge)이다. start와 end는 여는 시간이고 OPEN일 때만 있다. */
export type SpaceDay = { date: string; state: "OPEN" | "CLOSED" | "FREE_USE"; vacation: boolean; start: string | null; end: string | null };
/** 예약하는 방 하나. free는 지금 신청할 수 있는 한 시간짜리 칸의 시작 시간(10:00)이다. 여는 시간 밖과 지난 시간은 들어 있지 않다. */
export type SpaceRoom = { id: string; name: string; minPeople: number; maxPeople: number; free: string[]; /** 학교가 이 방의 화면을 주지 않아 비었는지 모른다 */ unread: boolean };
export type Companion = { studentId: string; name: string };
/** 본인은 companions에 넣지 않는다. 서버가 로그인한 회원의 학번과 이름으로 채운다. */
export type SpaceRequest = { kind: SpaceKind; roomId: string; date: string; start: string; hours: 1 | 2; companions: Companion[] };
/** 학교 내역에는 함께 쓰는 사람이 없어서 여기에도 없다. */
/** id는 학교의 예약번호다. 취소할 수 있을 때만 온다 */
export type SpaceReservation = { id: string | null; kind: SpaceKind; room: string; date: string; start: string; end: string; status: "RESERVED" | "USED" | "CANCELED" | "NO_SHOW"; cancelable: boolean };
/** incomplete는 학교 화면에서 읽지 못한 예약이 있다는 뜻이다 */
export type MySpaces = { reservations: SpaceReservation[]; incomplete: boolean };
export const getSpaceDays = (kind: SpaceKind) => (MOCK ? mockSpaces.getSpaceDays(kind) : request<SpaceDay[]>("GET", `/api/spaces/days?kind=${kind}`));
export const getSpaceRooms = (kind: SpaceKind, date: string) => (MOCK ? mockSpaces.getSpaceRooms(kind, date) : request<SpaceRoom[]>("GET", `/api/spaces/rooms?kind=${kind}&date=${date}`));
export const getSpaceReservations = () => (MOCK ? mockSpaces.getSpaceReservations() : request<MySpaces>("GET", "/api/me/spaces/reservations"));
export const reserveSpace = (body: SpaceRequest) => (MOCK ? mockSpaces.reserveSpace(body) : request<SpaceReservation>("POST", "/api/me/spaces/reservations", body));
export const cancelSpace = (id: string) => (MOCK ? mockSpaces.cancelSpace(id) : request("DELETE", `/api/me/spaces/reservations/${encodeURIComponent(id)}`));

// 학술정보원 열람실 (#728). 빈자리는 로그인하지 않아도 본다. 서버가 1분에 한 번 학교에서 읽는다.
export type ReadingRoom = { id: number; name: string; total: number; free: number };
/** 좌석은 가로 35, 세로 36이고 x와 y는 왼쪽 위 모서리다. */
export type ReadingRoomMap = { id: number; name: string; width: number; height: number; seats: { number: number; x: number; y: number; free: boolean }[] };
/** 지금 쓰는 좌석이 없으면 seat가, 제재가 없으면 penalty가 null이다. time은 학교가 적은 사용시간(14:00~20:00)이다. */
export type MySeat = { seat: { room: string; number: number; time: string; extensions: number } | null; penalty: string | null };
export const getReadingRooms = () => (MOCK ? mockReadingRooms.getReadingRooms() : request<ReadingRoom[]>("GET", "/api/spaces/reading-rooms"));
export const getReadingRoomMap = (id: number) => (MOCK ? mockReadingRooms.getReadingRoomMap(id) : request<ReadingRoomMap>("GET", `/api/spaces/reading-rooms/${id}`));
export const getMySeat = () => (MOCK ? mockReadingRooms.getMySeat() : request<MySeat>("GET", "/api/me/spaces/seat"));

// 고전독서 인증 현황과 검증시험 예약 (#688). 학교 접속은 connectSchool로 함께 잇는다.
/** RETRY는 한 번 떨어져 마지막 기회가 남은 책, USED_UP은 두 번 모두 본 책이다. lastScore는 떨어진 시험의 점수다. */
export type ClassicBook = { code: string; title: string; author: string | null; area: string; state: "NEW" | "RETRY" | "RESERVED" | "CERTIFIED" | "USED_UP"; lastScore: number | null };
/** 시험 한 번. 학교가 신청을 막았으면 id가 없다. */
export type ClassicExam = { id: string | null; date: string; start: string; place: string; applied: number; capacity: number };
/** id는 학교의 예약번호다. 시험 당일에는 취소할 수 없다. */
export type ClassicReservation = { id: string | null; title: string; date: string; start: string; end: string; place: string; cancelable: boolean };
export type ClassicArea = { name: string; required: number; certified: number };
export type ClassicProgress = { areas: ClassicArea[]; reservations: ClassicReservation[] };
export const getClassicProgress = () => (MOCK ? mockClassics.getClassicProgress() : request<ClassicProgress>("GET", "/api/me/classics"));
export const getClassicBooks = () => (MOCK ? mockClassics.getClassicBooks() : request<ClassicBook[]>("GET", "/api/me/classics/books"));
export const getClassicExams = () => (MOCK ? mockClassics.getClassicExams() : request<ClassicExam[]>("GET", "/api/me/classics/exams"));
export const reserveClassicExam = (body: { bookCode: string; examId: string; date: string }) =>
  MOCK ? mockClassics.reserveClassicExam(body) : request<ClassicReservation>("POST", "/api/me/classics/reservations", body);
export const cancelClassicExam = (id: string) => (MOCK ? mockClassics.cancelClassicExam(id) : request("DELETE", `/api/me/classics/reservations/${encodeURIComponent(id)}`));

/** 나에게 맞는 공지. 점수가 높은 순으로 5건까지 온다. */
export const getRecommended = (): Promise<Recommended[]> => (MOCK ? mock.getRecommended() : readRecommended());
/** terms는 시간표를 짤 수 있는 학기이고 다음 학기부터 온다. */
export type Timetables = { terms: Term[]; timetables: Timetable[] };
export const getTimetables = (): Promise<Timetables> => (MOCK ? mock.getTimetables() : request("GET", "/api/me/timetables"));
/** 찾는 말이 없으면 내 학과의 강의다. lectures는 앞의 limit개까지만 온다(최대 300). */
export const searchLectures = (term: Term, query: string, limit = 50): Promise<{ total: number; lectures: Lecture[]; reviews: ReviewedCourse[] }> =>
  MOCK ? mock.searchLectures(query) : request("GET", `/api/me/timetables/lectures?${new URLSearchParams({ year: String(term.year), termCode: term.code, query, limit: String(limit) })}`);
type TimetableInput = { year: number; termCode: string; name: string; lectureKeys: string[] };
export const createTimetable = (input: TimetableInput): Promise<Timetable> => (MOCK ? mock.saveTimetable(null, input) : request("POST", "/api/me/timetables", input));
export const updateTimetable = (id: string, input: TimetableInput): Promise<Timetable> => (MOCK ? mock.saveTimetable(id, input) : request("PUT", `/api/me/timetables/${id}`, input));
/** 학교의 수강 내역에서 들은 정규 학기를 모두 가져온다. 이미 가져온 학기는 건너뛴다. 학교 접속이 끊겼으면 SCHOOL_LOGIN_REQUIRED다. */
export const importTimetables = (): Promise<Timetables> => (MOCK ? mock.importTimetables() : request("POST", "/api/me/timetables/import"));
export const setMainTimetable = (id: string): Promise<void> => (MOCK ? mock.setMainTimetable(id) : request("PUT", `/api/me/timetables/${id}/main`));
export const deleteTimetable = (id: string): Promise<void> => (MOCK ? mock.deleteTimetable(id) : request("DELETE", `/api/me/timetables/${id}`));
export const startWizard = (term: Term): Promise<WizardStart> =>
  MOCK ? mockWizard.start() : request("GET", `/api/me/timetables/wizard?${new URLSearchParams({ year: String(term.year), termCode: term.code })}`);
/** 글을 조건으로 바꾼다. 무료 질문이 남아 있어도 크레딧을 쓴다. price는 화면에서 안내한 가격이고, 그사이 바뀌었으면 CREDIT_PRICE_CHANGED다. */
export const readWizardWish = (term: Term, text: string, condition: WizardCondition, price: number): Promise<WizardWish> =>
  MOCK ? mockWizard.readWish(condition) : request("POST", "/api/me/timetables/wizard/condition", { year: term.year, termCode: term.code, text, condition, price });
export const planTimetables = (term: Term, required: string[], optional: string[], condition: WizardCondition): Promise<{ plans: WizardPlan[]; problems: string[] }> =>
  MOCK ? mockWizard.plan(condition) : request("POST", "/api/me/timetables/wizard", { year: term.year, termCode: term.code, required, optional, condition });
export const getCurriculum = (): Promise<CurriculumStatus> => (MOCK ? mockWizard.getCurriculum() : request("GET", "/api/admin/curriculum"));
export const getCurriculumFile = (): Promise<unknown> => (MOCK ? mockWizard.getCurriculumFile() : request("GET", "/api/admin/curriculum/file"));
export const uploadCurriculum = (content: string): Promise<{ saved: boolean; problems: string[] }> =>
  MOCK ? mockWizard.uploadCurriculum(content) : request("POST", "/api/admin/curriculum", { content });
export const getActivity = (): Promise<Activity> => (MOCK ? mock.getActivity() : readActivity());
/** 질문마다 따로 보낸다. 앞 질문과 답은 싣지 않는다. */
export const search = (question: string) => (MOCK ? mock.search(question) : request<SearchResponse>("POST", "/api/search", { question }));
/** 지난 질문과 답 30개까지. 오래된 것부터 온다. */
/** AI 답변 신고(#325). 여러 번 신고해도 한 건만 남는다. */
export const reportAnswer = (historyId: string, reason: AnswerReportReason) => request("POST", `/api/search/history/${encodeURIComponent(historyId)}/report`, { reason });
/** AI 답변 평가(#513). 다시 보내면 바뀐다. 이유는 싫어요일 때만 저장한다. */
export const rateAnswer = (historyId: string, rating: AnswerRating, reason: AnswerFeedbackReason | null = null) => request("PUT", `/api/search/history/${encodeURIComponent(historyId)}/feedback`, { rating, reason });
export const cancelAnswerRating = (historyId: string) => request("DELETE", `/api/search/history/${encodeURIComponent(historyId)}/feedback`);
export const chooseAnswer = (historyId: string, chosen: AnswerVersion) => request("PUT", `/api/search/history/${encodeURIComponent(historyId)}/choice`, { chosen });
export const getSearchHistory = () => (MOCK ? mock.getSearchHistory() : request<PastQuestion[]>("GET", "/api/search/history"));
/** 원문을 열었다는 기록. 실패해도 링크는 열리므로 기다리지 않고 오류도 삼킨다. */
export const recordView = (documentId: string) => {
  // 학사일정처럼 서버 공지가 아닌 링크는 id가 UUID가 아니다
  if (!MOCK && !/^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(documentId)) return;
  void (MOCK ? mock.postView(documentId) : request("PUT", `/api/me/views/${documentId}`)).catch(() => {});
};
async function loadBuilding(name: string): Promise<BuildingDetail> {
  const row = ROWS.find((b) => b.name === name);
  if (!row) throw new ApiError(404, "BUILDING_NOT_FOUND", "이 건물을 찾지 못했어요. 지도를 다시 불러와 주세요.");
  const [events, notices, saves] = await Promise.all([
    campusEvents(), buildingNotices(name),
    // 로그인 전에는 저장한 공지가 없다
    request<{ notice: DocumentCard }[]>("GET", "/api/me/saves").catch((err) => {
      if (err instanceof ApiError && err.status === 401) return [];
      throw err;
    }),
  ]);
  const saved = new Set(saves.map((s) => s.notice.id));
  return {
    id: name, name, floors: shapeRow(row).floors,
    now: events.now.filter((e) => isAt(e, name)), upcoming: events.upcoming.filter((e) => isAt(e, name)),
    notices: notices.map((n) => ({ ...n, saved: saved.has(n.id) })),
  };
}
export const getBuilding = (id: string): Promise<BuildingDetail> => (MOCK ? mock.getBuilding(id) : loadBuilding(id));

// 관리자. 로그인 쿠키는 HttpOnly라 로그인 여부는 getAdminMe로 확인한다
const setting = (key: string) => `/api/admin/settings/${encodeURIComponent(key)}`;
/** 최고 관리자와 비상용 계정은 permissions에 모두 들어 있다. emergency는 최고 관리자를 정할 수 있는 비상용 계정이다 */
export type AdminMe = { username: string; owner: boolean; emergency: boolean; permissions: AdminPermission[] };
export const getAdminMe = () => (MOCK ? mock.getAdminMe() : request<AdminMe>("GET", "/api/admin/me"));
export const adminLogin = (username: string, password: string) => (MOCK ? mock.adminLogin(username, password) : request("POST", "/api/admin/auth/login", { username, password }));
export const adminLogout = () => (MOCK ? mock.adminLogout() : request("POST", "/api/admin/auth/logout"));
export const getSettings = () => (MOCK ? mock.getSettings() : request<Setting[]>("GET", "/api/admin/settings"));
export const putSetting = (key: string, value: string) => (MOCK ? mock.putSetting(key, value) : request<Setting>("PUT", setting(key), { value }));
export const HISTORY_READY = true;
export const getSettingHistory = (key: string) => (MOCK ? mock.getSettingHistory(key) : request<SettingHistory[]>("GET", `${setting(key)}/history`));
export const rollbackSetting = (key: string, historyId: string) => (MOCK ? mock.rollbackSetting(key, historyId) : request<Setting>("POST", `${setting(key)}/rollback`, { historyId }));

/** 대시보드(#191). daily는 오래된 날부터 14일이고, notices는 학교에 게시된 날짜로 센 수다. visitors는 그날 접속한 학생, questions는 AI가 답한 질문이다. */
export type AdminDashboard = {
  memberCount: number; todayMemberCount: number; noticeCount: number; todayNoticeCount: number; suspendedCount: number;
  lastCollectedAt: string | null; workerUp: boolean; daily: { date: string; members: number; notices: number; visitors: number; questions: number }[];
};
/** 처리할 일의 건수(#759). 각 화면의 처리 전 목록에 있는 수와 같다. */
export type AdminPending = Record<"inquiries" | "communityReports" | "chatReports" | "feedReports" | "answerReports" | "courseReviewReports" | "examReports" | "profileReports" | "noticeReviews" | "clubApplications" | "clubLeaderMessages" | "showcaseApplications" | "emoticonApplications" | "eventsWithoutBuilding" | "gatherReports" | "officialReports" | "studentNewsApplications" | "studentNewsReports" | "gameReports" | "quizReports" | "shopReports" | "supportReplies" | "examRefunds", number>;
export const getAdminPending = () => request<AdminPending>("GET", "/api/admin/dashboard/pending");
export const getAdminDashboard = () => (MOCK ? mock.getAdminDashboard() : request<AdminDashboard>("GET", "/api/admin/dashboard"));

// 서비스별 이용 현황(#760). 두 기간에 쓴 적이 없는 것은 counts에 없다. daily는 dates와 순서가 같고, previous는 바로 앞의 같은 길이 기간이다.
export type Usage = { total: number; previous: number; daily: number[] };
export type AdminUsage = { dates: string[]; counts: Record<string, Usage | undefined>; finishedMarketPosts: { type: MarketType; finished: number; total: number }[] };
export const getAdminUsage = (days: number) => request<AdminUsage>("GET", `/api/admin/usage?days=${days}`);

// 의심 공지(#84). 서버가 근거와 함께 알려 주고, 판단과 수정은 관리자가 한다.
export type ReviewStatus = "OPEN" | "FIXED" | "DISMISSED";
export type ReviewNotice = { id: string; source: string; title: string; category: string; publishedAt: string; applyStart: string | null; applyEnd: string | null; url: string };
export type NoticeCorrection = Pick<ReviewNotice, "category" | "applyStart" | "applyEnd">;
export type NoticeReview = {
  id: string; type: "DATE" | "CATEGORY" | "SCHEDULE_CONFLICT"; status: ReviewStatus;
  /** DATE·CATEGORY는 1건, SCHEDULE_CONFLICT는 2건 이상 */
  notices: ReviewNotice[];
  /** SCHEDULE_CONFLICT는 null */
  suggestion: NoticeCorrection | null;
  evidence: string | null; createdAt: string; handledAt: string | null; handledBy: string | null;
};
export type NoticeReviewPage = { content: NoticeReview[]; page: { size: number; number: number; totalElements: number; totalPages: number } };

export const getNoticeReviews = (status: ReviewStatus, size: number) =>
  MOCK ? mockReviews.getNoticeReviews(status, size) : request<NoticeReviewPage>("GET", `/api/admin/notice-reviews?status=${status}&page=0&size=${size}`);
export const putNoticeCorrection = (noticeId: string, body: NoticeCorrection) =>
  MOCK ? mockReviews.putNoticeCorrection(noticeId, body) : request("PUT", `/api/admin/notices/${encodeURIComponent(noticeId)}/correction`, body);
export const putNoticeReviewStatus = (id: string, status: Exclude<ReviewStatus, "OPEN">) =>
  MOCK ? mockReviews.putNoticeReviewStatus(id, status) : request<NoticeReview>("PUT", `/api/admin/notice-reviews/${encodeURIComponent(id)}/status`, { status });

// 지도 행사(#142). 공지에서 읽은 행사를 관리자가 지도에서 빼거나 건물을 고친다.
export type AdminCampusEvent = ServerEvent & { hidden: boolean; updatedAt: string | null; updatedBy: string | null };
export type CampusEventUpdate = Pick<AdminCampusEvent, "hidden" | "buildings">;
export const getAdminCampusEvents = () => (MOCK ? mockCampus.getAdminCampusEvents() : request<AdminCampusEvent[]>("GET", "/api/admin/campus/events"));
export const putAdminCampusEvent = (noticeId: string, body: CampusEventUpdate) =>
  MOCK ? mockCampus.putAdminCampusEvent(noticeId, body) : request<AdminCampusEvent>("PUT", `/api/admin/campus/events/${encodeURIComponent(noticeId)}`, body);

// 서비스 공지(#324). recipients는 받을(받은) 학생 수, delivered는 푸시를 받은 기기 수다.
export type ServiceMessage = { id: string; title: string; body: string; sentBy: string; recipients: number; delivered: number; createdAt: string };
export type ServiceMessages = { recipients: number; messages: ServiceMessage[] };
// 관리자 알림을 받는 사람. devices는 그 학번으로 로그인한 앱 기기의 수이고, 가입하지 않은 학번이면 null이다
export type AlertContactInput = { name: string; email: string; studentId: string; mailEnabled: boolean; pushEnabled: boolean };
export type AlertContact = AlertContactInput & { id: string; devices: number | null };
export type AlertDelivery = { mail: "SENT" | "OFF" | "NOT_READY" | "WRONG_ACCOUNT" | "FAILED"; pushed: number };
export const getAlertContacts = () => (MOCK ? mockAlerts.getAlertContacts() : request<{ mailReady: boolean; contacts: AlertContact[] }>("GET", "/api/admin/alert-contacts"));
/** id가 null이면 새로 넣는다 */
export const saveAlertContact = (id: string | null, input: AlertContactInput): Promise<void> =>
  MOCK ? mockAlerts.saveAlertContact(id, input) : id ? request("PUT", `/api/admin/alert-contacts/${id}`, input) : request("POST", "/api/admin/alert-contacts", input);
export const deleteAlertContact = (id: string): Promise<void> => (MOCK ? mockAlerts.deleteAlertContact(id) : request("DELETE", `/api/admin/alert-contacts/${id}`));
export const testAlertContact = (id: string) => (MOCK ? mockAlerts.testAlertContact() : request<AlertDelivery>("POST", `/api/admin/alert-contacts/${id}/test`));

// 관리자로 등록한 학생과 권한(#1009, #1266). 웹과 앱에 똑같이 적용한다. lastOpenedAt은 앱에서 관리 화면을 마지막으로 연 때다
export type AppAdminCandidate = { memberId: string; studentId: string; name: string; major: string | null };
export type AppAdmin = AppAdminCandidate & { registeredBy: string; registeredAt: string; lastOpenedAt: string | null; owner: boolean; permissions: AdminPermission[] };
export const getAppAdmins = () => request<AppAdmin[]>("GET", "/api/admin/app-admins");
export const findAppAdminCandidate = (studentId: string) => request<AppAdminCandidate>("POST", "/api/admin/app-admins/candidate", { studentId });
export const addAppAdmin = (memberId: string, permissions: AdminPermission[]) => request("PUT", `/api/admin/app-admins/${memberId}`, { permissions });
export const putAdminPermissions = (memberId: string, permissions: AdminPermission[]) => request("PUT", `/api/admin/app-admins/${memberId}/permissions`, { permissions });
export const putAdminOwner = (memberId: string) => request("PUT", `/api/admin/app-admins/${memberId}/owner`);
export const removeAppAdmin = (memberId: string) => request("DELETE", `/api/admin/app-admins/${memberId}`);

export const getServiceMessages = () => (MOCK ? mockMessages.getServiceMessages() : request<ServiceMessages>("GET", "/api/admin/service-messages"));
/** 하루 동안 한 도메인에서 보낸 앱 알림(#642). noDevice는 기기가 없어 알림함에만 남은 것, waiting은 다시 보낼 것이다 */
export type NotificationStat = { day: string; domain: string; label: string; total: number; sent: number; noDevice: number; failed: number; waiting: number };
export const getNotificationStats = () => request<NotificationStat[]>("GET", "/api/admin/notifications/stats");
export const sendServiceMessage = (body: Pick<ServiceMessage, "title" | "body">) =>
  MOCK ? mockMessages.sendServiceMessage(body) : request<ServiceMessage>("POST", "/api/admin/service-messages", body);

// 학교 주변의 맛집과 제휴 매장(#1022). 이름, 주소, 위치는 오지 않는다. 화면이 query로 카카오맵에서 찾아 placeId가 같은 결과를 보인다(lib/kakao.ts)
export type ShopKind = "MEAL" | "CAFE" | "BAR" | "ETC";
export type ShopMood = "ALONE" | "GROUP" | "LATE_NIGHT" | "STUDY";
export type ShopReportReason = "WRONG_INFO" | "CLOSED" | "DEAL_CHANGED" | "OTHER";
export type ShopArea = { id: string; name: string; hidden: boolean };
export type Shop = {
  id: string; placeId: string; placeUrl: string; /** 가게를 고를 때 직접 친 검색어 */ query: string; kind: ShopKind; areaId: string | null; area: string | null; ad: boolean;
  /** 추천 맛집인지. 아니면 제휴만 하는 매장이거나 추천받는 중이다 */ listed: boolean; againCount: number; /** 지금 하는 제휴의 내용 */ deal: string | null;
};
/** name은 매장이면 고를 때 친 검색어, 아니면 적은 이름이다. 학교 주변 매장이 아닌 제휴는 shop이 null이다. manage는 그 단체를 맡은 학생과 관리자에게만 온다. 학번은 관리자에게만 온다 */
export type ShopDeal = {
  id: string; name: string; shop: Shop | null; benefit: string; terms: string; endsOn: string | null; ended: boolean; photo: { id: string; url: string } | null;
  account: { id: string; name: string; kind: string; logoUrl: string | null };
  manage: { hiddenReason: string | null; uploader: { memberId: string | null; studentId: string | null; name: string } | null } | null;
};
export type ShopDetail = { shop: Shop; again: boolean; saved: boolean; menus: string[]; deals: ShopDeal[]; /** 추천받는 중인 요청 */ requestId: string | null };
export type ShopReview = { id: string; author: string; anonymous: boolean; mine: boolean; content: string; menu: string; moods: ShopMood[]; photos: { id: string; url: string }[]; createdAt: string; hiddenReason: string | null; /** 추천받는 중인 요청에 쓴 글인지. 고칠 수 없고 지우면 요청도 그만둔다 */ requested: boolean };
export type PlaceInput = { placeId: string; query: string; kind: ShopKind; areaId: string | null };
export type ShopReviewInput = { shopId: string | null; content: string; menu: string; moods: ShopMood[]; photoIds: string[]; authorDisplay: AuthorDisplay };
/** place와 name 가운데 하나만 준다 */
export type ShopDealInput = { place: PlaceInput | null; name: string | null; areaId: string | null; benefit: string; terms: string; endsOn: string | null; photoId: string | null };
/** query는 찾으려고 친 말, placeIds는 같은 말로 카카오맵에서 찾은 장소의 ID다. 둘 가운데 하나만 맞아도 나온다 */
export type ShopFilter = { areaId?: string; kind?: ShopKind; query?: string; placeIds?: string[] };
/** 이미 있는 장소. shopId가 있으면 볼 수 있는 가게, requestId가 있으면 추천받는 중이다 */
export type ShopPlace = { placeId: string; shopId: string | null; listed: boolean; requestId: string | null; kind: ShopKind; areaId: string | null };
/** 추천 맛집으로 등록해 달라는 요청. ENDED는 시간 안에 추천을 다 받지 못한 것, CLOSED는 그만뒀거나 내린 것이다. review는 볼 수 없으면 null, closedReason은 내 요청에만 있다 */
export type ShopRequest = { id: string; shop: Shop; review: ShopReview | null; votes: number; required: number; voted: boolean; mine: boolean; state: "OPEN" | "LISTED" | "ENDED" | "CLOSED"; closedReason: string | null; expiresAt: string };
export const getShopAreas = () => request<ShopArea[]>("GET", `${SHOPS}/areas`);
export const getShopDeals = () => request<ShopDeal[]>("GET", `${SHOPS}/deals`);
const shopParams = ({ areaId, kind, query, placeIds }: ShopFilter, page: number) => new URLSearchParams({ page: String(page), ...(areaId && { areaId }), ...(kind && { kind }), ...(query && { query }), ...(placeIds?.length && { placeIds: placeIds.join() }) });
export const getShops = (filter: ShopFilter, page = 0) => request<Paged<Shop>>("GET", `${SHOPS}?${shopParams(filter, page)}`);
export const getShopPlaces = (ids: string[]) => request<ShopPlace[]>("GET", `${SHOPS}/places?ids=${ids.join()}`);
export const getSavedShops = (page = 0) => request<Paged<Shop>>("GET", `${SHOPS}/saved?page=${page}`);
export const getShop = (id: string) => request<ShopDetail>("GET", `${SHOPS}/${encodeURIComponent(id)}`);
export const setShopAgain = (id: string, on: boolean) => request(on ? "PUT" : "DELETE", `${SHOPS}/${id}/again`);
export const setShopSaved = (id: string, on: boolean) => request(on ? "PUT" : "DELETE", `${SHOPS}/${id}/save`);
export const reportShop = (id: string, reason: ShopReportReason, detail: string) => request("PUT", `${SHOPS}/${id}/report`, { reason, detail });
const withPhotoUrls = (it: ShopReview): ShopReview => ({ ...it, photos: it.photos.map(({ id, url }) => ({ id, url: `${BASE_URL}${url}` })) });
/** 내가 쓴 것이 맨 앞에 온다 */
export const getShopReviews = async (shopId: string, page = 0) => {
  const found = await request<Paged<ShopReview>>("GET", `${SHOP_REVIEWS}?shopId=${encodeURIComponent(shopId)}&page=${page}`);
  return { ...found, content: found.content.map(withPhotoUrls) };
};
export const createShopReview = (body: ShopReviewInput) => request<{ id: string }>("POST", SHOP_REVIEWS, body);
const SHOP_REQUESTS = "/api/shop-requests";
const withReviewPhotos = (it: ShopRequest): ShopRequest => ({ ...it, review: it.review && withPhotoUrls(it.review) });
/** 추천받는 중인 요청을 곧 끝나는 것부터 준다 */
export const getShopRequests = (filter: ShopFilter, page = 0) => request<Paged<ShopRequest>>("GET", `${SHOP_REQUESTS}?${shopParams(filter, page)}`);
/** 7일 안에 요청했지만 등록하지 못한 내 요청 */
export const getMyEndedShopRequests = () => request<ShopRequest[]>("GET", `${SHOP_REQUESTS}/ended`);
export const getShopRequest = async (id: string) => withReviewPhotos(await request<ShopRequest>("GET", `${SHOP_REQUESTS}/${encodeURIComponent(id)}`));
export const createShopRequest = (place: PlaceInput, review: ShopReviewInput) => request<{ id: string }>("POST", SHOP_REQUESTS, { place, review });
/** 추천한 뒤의 요청을 준다. 이 추천으로 등록했으면 state가 LISTED다 */
export const voteShopRequest = async (id: string) => withReviewPhotos(await request<ShopRequest>("POST", `${SHOP_REQUESTS}/${id}/votes`));
export const putShopReview = (id: string, body: ShopReviewInput) => request("PUT", `${SHOP_REVIEWS}/${id}`, body);
export const deleteShopReview = (id: string) => request("DELETE", `${SHOP_REVIEWS}/${id}`);
const accountDeals = (accountId: string) => `${OFFICIAL}/${encodeURIComponent(accountId)}/deals`;
export const getAccountDeals = (accountId: string) => request<ShopDeal[]>("GET", accountDeals(accountId));
export const createAccountDeals = (accountId: string, deals: ShopDealInput[]) => request("POST", accountDeals(accountId), { deals });
export const putAccountDeal = (accountId: string, id: string, body: ShopDealInput) => request("PUT", `${accountDeals(accountId)}/${id}`, body);
export const endAccountDeal = (accountId: string, id: string) => request("POST", `${accountDeals(accountId)}/${id}/end`);
export const deleteAccountDeal = (accountId: string, id: string) => request("DELETE", `${accountDeals(accountId)}/${id}`);

export type AdminShopState = "LISTED" | "REQUESTED" | "UNLISTED" | "DEAL" | "REPORTED" | "HIDDEN";
type ShopPerson = { memberId: string; studentId: string; name: string };
/** requested는 추천받는 중인지다 */
export type AdminShop = { shop: Shop; requested: boolean; hiddenReason: string | null; reviewCount: number; openReports: number; createdAt: string };
export type AdminShopRequest = { id: string; shop: Shop; requester: ShopPerson; content: string; votes: number; required: number; state: ShopRequest["state"]; closedReason: string | null; createdAt: string; expiresAt: string };
export type AdminShopReview = { id: string; writer: ShopPerson; authorDisplay: AuthorDisplay; content: string; menu: string; moods: ShopMood[]; files: Attachment[]; openReports: number; hiddenReason: string | null; deletedAt: string | null; createdAt: string };
/** reviewId가 있으면 한 줄 평의 신고다 */
export type AdminShopReport = { id: string; shopId: string; shopName: string; reviewId: string | null; content: string | null; reason: ReportReason | ShopReportReason; detail: string; reporter: Reporter | null; createdAt: string; handledAt: string | null; handledBy: string | null };
export type AdminShopDetail = { detail: AdminShop; requests: AdminShopRequest[]; deals: ShopDeal[]; reviews: AdminShopReview[]; reports: AdminShopReport[]; actions: AdminAction[] };
/** place가 지금과 다르면 카카오 장소를 다시 연결한다 */
export type AdminShopInput = { place: PlaceInput; ad: boolean };
const ADMIN_SHOPS = "/api/admin/shops";
export const getAdminShops = ({ query = "", areaId, state }: { query?: string; areaId?: string | null; state?: AdminShopState | null }, page = 0) =>
  request<Paged<AdminShop>>("GET", `${ADMIN_SHOPS}?${new URLSearchParams({ query, page: String(page), ...(areaId && { areaId }), ...(state && { state }) })}`);
export const getAdminShopDeals = () => request<ShopDeal[]>("GET", `${ADMIN_SHOPS}/deals`);
export const getAdminShopAreas = () => request<ShopArea[]>("GET", `${ADMIN_SHOPS}/areas`);
export const getAdminShopReports = (open: boolean, page: number) => request<Paged<AdminShopReport>>("GET", `${ADMIN_SHOPS}/reports?open=${open}&page=${page}`);
export const getAdminShopRequests = (open: boolean, page: number) => request<Paged<AdminShopRequest>>("GET", `${ADMIN_SHOPS}/requests?open=${open}&page=${page}`);
export const adminShopApi = {
  get: (id: string) => request<AdminShopDetail>("GET", `${ADMIN_SHOPS}/${encodeURIComponent(id)}`),
  update: (id: string, body: AdminShopInput) => request("PUT", `${ADMIN_SHOPS}/${id}`, body),
  /** 까닭이 null이면 다시 보인다. 제휴와 한 줄 평도 같다 */
  hide: (id: string, reason: string | null) => request("PUT", `${ADMIN_SHOPS}/${id}/hidden`, { reason }),
  /** 추천을 기다리지 않고 등록한다 */
  list: (id: string) => request("PUT", `${ADMIN_SHOPS}/${id}/listed`),
  closeRequest: (id: string, reason: string) => request("PUT", `${ADMIN_SHOPS}/requests/${id}/close`, { reason }),
  handleReports: (id: string) => request("PUT", `${ADMIN_SHOPS}/${id}/reports`),
  createArea: (name: string) => request("POST", `${ADMIN_SHOPS}/areas`, { name, hidden: false }),
  updateArea: ({ id, name, hidden }: ShopArea) => request("PUT", `${ADMIN_SHOPS}/areas/${id}`, { name, hidden }),
  createDeal: (accountId: string, deal: ShopDealInput) => request<{ id: string }>("POST", `${ADMIN_SHOPS}/deals`, { accountId, deal }),
  updateDeal: (id: string, deal: ShopDealInput) => request("PUT", `${ADMIN_SHOPS}/deals/${id}`, deal),
  hideDeal: (id: string, reason: string | null) => request("PUT", `${ADMIN_SHOPS}/deals/${id}/hidden`, { reason }),
  uploadPhoto: (file: File) => { const form = new FormData(); form.append("file", file); return request<UploadedImage>("POST", `${ADMIN_SHOPS}/deals/photos`, form); },
  hideReview: (id: string, reason: string | null) => request("PUT", `${ADMIN_SHOPS}/reviews/${id}/hidden`, { reason }),
  dismissReview: (id: string) => request("PUT", `${ADMIN_SHOPS}/reviews/${id}/reports`),
  photoUrl: (review: AdminShopReview, fileId: string) => `${BASE_URL}${review.deletedAt ? `/api/admin/files/${fileId}/content` : `${ADMIN_SHOPS}/reviews/${review.id}/photos/${fileId}`}`,
};

// 회원 관리(#348). 회원을 찾아 저장된 데이터를 모두 보고 정지, 탈퇴를 처리한다.
export type Paged<T> = { content: T[]; page: { size: number; number: number; totalElements: number; totalPages: number } };
export type SuspensionScope = "COMMUNITY" | "SERVICE" | "EXAM";
/** endsAt이 null이면 영구 정지다. active는 풀지 않았고 기간도 끝나지 않은 정지다. */
export type Suspension = { id: number; studentId: string; scope: SuspensionScope; reason: string; suspendedBy: string; createdAt: string; endsAt: string | null; liftedAt: string | null; liftedBy: string | null; active: boolean };
export type AdminMemberSummary = { id: string; studentId: string; name: string; major: string | null; grade: string | null; enrollmentStatus: string | null; joinedAt: string; lastQuestionAt: string | null; /** 접속 시각을 남기기 전에 가입하고 그 뒤로 들어오지 않았으면 null이다 */ lastSeenAt: string | null; serviceSuspended: boolean; communitySuspended: boolean };
/** 가입한 회원 수. recent는 오늘을 넣은 최근 7일에 가입한 회원, suspended는 지금 유효한 정지가 있는 회원, online은 지금 접속 중인, visited는 오늘 접속한 회원이다. */
export type AdminMemberCounts = { total: number; today: number; recent: number; suspended: number; online: number; visited: number };
/** 마지막 접속으로 거르는 기준. ONLINE은 5분 안에, TODAY는 오늘 접속한 회원이다. */
export type MemberSeen = "ONLINE" | "TODAY";
export type AdminMemberNotice = { id: string; title: string; url: string; at: string };
export type AdminMember = Profile & Pick<AdminMemberSummary, "id" | "studentId" | "name" | "major" | "grade" | "enrollmentStatus" | "joinedAt"> & {
  interests: string[]; careerGoal: string; /** 성적을 볼 권한이 없으면 null이다 */ academic: Academic | null; competency: Competency | null;
  saves: AdminMemberNotice[]; views: AdminMemberNotice[]; photoUrl: string | null; suspensions: Suspension[];
};
export type AdminQuestion = { id: string; memberId: string; studentId: string; name: string; question: string; response: SearchResponse; askedAt: string };
export type AdminActivity = { loginFailures: { studentId: string; address: string; failureCount: number }[]; crawlFinishedAt: string[] };
export type AdminAction = { id: number; adminName: string; /** 서버의 AdminActionType. 화면이 모르는 종류도 올 수 있다 */ type: string; /** 탈퇴한 학생이거나 학생이 없는 일이면 비어 있을 수 있다 */ studentId: string; detail: string; createdAt: string };
export type SuspendInput = { scope: SuspensionScope; days: number | null; reason: string };
const member = (id: string) => `/api/admin/members/${encodeURIComponent(id)}`;
export const getAdminMembers = (query: string, page: number, seen?: MemberSeen) =>
  MOCK ? mockMembers.getAdminMembers(query, page, seen) : request<Paged<AdminMemberSummary>>("GET", `/api/admin/members?query=${encodeURIComponent(query)}&page=${page}${seen ? `&seen=${seen}` : ""}`);
export const getAdminMemberCounts = () => (MOCK ? mockMembers.getAdminMemberCounts() : request<AdminMemberCounts>("GET", "/api/admin/members/counts"));
export const getAdminMember = (id: string) => (MOCK ? mockMembers.getAdminMember(id) : request<AdminMember>("GET", member(id)));
/** memberId가 없으면 전체 회원의 질문이다. */
export const getAdminQuestions = (page: number, memberId?: string) =>
  MOCK ? mockMembers.getAdminQuestions(page, memberId) : request<Paged<AdminQuestion>>("GET", `${memberId ? member(memberId) : "/api/admin"}/questions?page=${page}`);
export const getSuspensions = (page: number) => (MOCK ? mockMembers.getSuspensions(page) : request<Paged<Suspension>>("GET", `/api/admin/suspensions?page=${page}`));
export const getAdminActivity = () => (MOCK ? mockMembers.getAdminActivity() : request<AdminActivity>("GET", "/api/admin/activity"));
export const getAdminActions = (page: number) => (MOCK ? mockMembers.getAdminActions(page) : request<Paged<AdminAction>>("GET", `/api/admin/actions?page=${page}`));
// 회원의 알림(#895). 기기를 골라 종류별 테스트 푸시를 보내고 결과를 본다. path가 null이면 알림 상세를 연다.
export type PushDevice = { id: string; platform: "IOS" | "ANDROID"; createdAt: string; updatedAt: string };
export type NotificationSample = { code: string; domain: string; domainLabel: string; label: string; title: string; body: string; path: string | null };
export type MemberPushInfo = {
  devices: PushDevice[]; samples: NotificationSample[];
  settings: {
    enabled: boolean; keywords: string[]; quiet: { enabled: boolean; start: string; end: string };
    domains: { code: string; label: string; enabled: boolean; kinds: { code: string; label: string; enabled: boolean }[] }[];
  };
};
export type DeviceDelivery = { deviceId: string; outcome: "SENT" | "EXPIRED" | "FAILED" };
export type SentNotification = { id: string; domain: string; title: string; body: string; path: string | null; pushStatus: string; delivered: number; read: boolean; test: boolean; createdAt: string };
export const getAdminMemberPush = (id: string) => request<MemberPushInfo>("GET", `${member(id)}/push`);
export const sendTestPush = (id: string, body: Pick<NotificationSample, "domain" | "title" | "body" | "path"> & { deviceIds: string[] }) =>
  request<DeviceDelivery[]>("POST", `${member(id)}/push/test`, body);
export const getSentNotifications = (id: string, page: number) => request<Paged<SentNotification>>("GET", `${member(id)}/notifications?page=${page}`);
// 로그(#761). 날짜는 최근 것부터 온다. 파일이 크면 끝부분만 오고 truncated가 true다.
export type LogSource = "BACKEND" | "WORKER" | "FRONTEND";
export type LogFile = { date: string; size: number };
export type LogContent = { text: string; truncated: boolean };
export const getLogFiles = (source: LogSource) => (MOCK ? mockLogs.getLogFiles() : request<LogFile[]>("GET", `/api/admin/logs/${source}`));
export const getLogContent = (source: LogSource, date: string) => (MOCK ? mockLogs.getLogContent(date) : request<LogContent>("GET", `/api/admin/logs/${source}/${date}`));
export const logDownloadUrl = (source: LogSource, date: string) => `${BASE_URL}/api/admin/logs/${source}/${date}/download`;
export const suspendMember = (id: string, body: SuspendInput) => (MOCK ? mockMembers.suspendMember(id, body) : request("POST", `${member(id)}/suspensions`, body));
export const liftSuspension = (id: number) => (MOCK ? mockMembers.liftSuspension(id) : request("POST", `/api/admin/suspensions/${id}/lift`));
export const withdrawMember = (id: string, studentId: string) => (MOCK ? mockMembers.withdrawMember(id, studentId) : request("POST", `${member(id)}/withdraw`, { studentId }));
/** 그 학번의 오늘 로그인 실패 기록을 지운다. unlocked가 false면 지울 기록이 없었다. */
export const unlockLogin = (studentId: string) => (MOCK ? mock.unlockLogin(studentId) : request<{ unlocked: boolean }>("POST", "/api/admin/login-unlock", { studentId }));

/** 관리자가 보는 커뮤니티 게시판. 글이 있으면 지울 수 없다. */
export type AdminBoard = { id: string; name: string; description: string; hidden: boolean; postCount: number } & Pick<Board, "space" | "topic">;
/** 고칠 때 space와 topic이 null이면 있던 값이 그대로 남는다 */
export type BoardBody = Pick<AdminBoard, "name" | "description" | "space" | "topic">;
const BOARDS = "/api/admin/community/boards";
export const getAdminBoards = () => request<AdminBoard[]>("GET", BOARDS);
export const createBoard = (body: BoardBody) => request<{ id: string }>("POST", BOARDS, body);
export const putBoard = (id: string, body: BoardBody) => request("PUT", `${BOARDS}/${id}`, body);
export const putBoardOrder = (boardIds: string[]) => request("PUT", `${BOARDS}/order`, { boardIds });
export const putBoardHidden = (id: string, hidden: boolean) => request("PUT", `${BOARDS}/${id}/hidden`, { hidden });
export const deleteBoard = (id: string) => request("DELETE", `${BOARDS}/${id}`);

// 과목 별칭(#914). 학생이 과목을 영어 이름이나 줄임말로 찾을 때 쓴다. edited는 관리자가 고친 과목이고 AI가 다시 바꾸지 않는다.
export type CourseAlias = { courseName: string; aliases: string[]; edited: boolean; updatedAt: string };
const COURSE_ALIASES = "/api/admin/course-aliases";
export const getCourseAliases = (query: string, page: number) => request<Paged<CourseAlias>>("GET", `${COURSE_ALIASES}?query=${encodeURIComponent(query)}&page=${page}&size=20`);
export const putCourseAliases = (courseName: string, aliases: string[]) => request("PUT", COURSE_ALIASES, { courseName, aliases });

/** 신고한 학생. 신고한 뒤에 탈퇴했으면 null로 온다 */
export type Reporter = { memberId: string; studentId: string; name: string };
/** 신고된 글이나 댓글 하나. 댓글이면 title은 댓글이 달린 글의 제목이다. marketPostId는 장터 글이거나 장터 글에 단 댓글일 때만 있는 그 글의 ID다. suspended인데 suspendedUntil이 null이면 영구 정지다. 단체로 올린 학생이 탈퇴했으면 author가 null이다. */
export type ReportedContent = {
  target: "POST" | "COMMENT" | FeedTarget; id: string; marketPostId: string | null; /** 같이 하기의 글일 때 marketPostId와 같다 */ gatherPostId: string | null; boardName: string; title: string; content: string; hidden: boolean; createdAt: string;
  author: { memberId: string; studentId: string; name: string; major: string | null; display: "ANONYMOUS" | "PARTIAL" | "FULL"; suspended: boolean; suspendedUntil: string | null; pastSuspensions: number } | null;
  /** 단체의 이름으로 올렸을 때만 있다. 이때 author는 실제로 올린 학생이다 */ account?: { id: string; name: string } | null;
  reports: { reason: "ABUSE" | "SEXUAL" | "SPAM" | "PRIVACY" | "PROHIBITED_TRADE" | "OTHER"; detail: string; createdAt: string; reporter: Reporter | null }[];
  /** 학생이 지웠을 때만 있다 */
  deletedAt: string | null;
  handledAt: string | null; handledBy: string | null; files: Attachment[];
  /** 스토리에 얹은 것. 스토리에만 있다 */ stickers?: AdminSticker[];
};
export type FeedTarget = "FEED_POST" | "FEED_COMMENT" | "STORY" | "STORY_ANSWER";
type StickerStudent = { memberId: string; studentId: string; name: string };
/** 스토리의 눌러서 답하는 스티커. answers는 질문의 답이고 숨기거나 지운 것도 온다 */
export type AdminSticker = {
  id: string; type: "MENTION" | "LINK" | "POLL" | "QUESTION" | "REACTION" | "SLIDER"; text: string; url: string | null; emoji: string | null; options: string[]; mention: StickerStudent | null;
  answers: { id: string; member: StickerStudent; content: string; hidden: boolean; deletedAt: string | null; createdAt: string }[];
};
// 공식 계정(#1021). 동아리는 이름과 맡은 학생을 동아리 화면에서 바꾼다
export type OfficialKind = "COUNCIL" | "COLLEGE" | "DEPARTMENT" | "OTHER" | "CLUB";
export type OfficialRole = "PRESIDENT" | "VICE_PRESIDENT" | "STAFF" | "LEADER" | "OPERATOR";
export type AdminOfficial = {
  id: string; type: OfficialType; kind: OfficialKind; name: string; introduction: string; logoUrl: string | null; stoppedAt: string | null; stopReason: string | null;
  deletedAt: string | null; /** 지운 계정의 글을 저절로 완전히 지울 때 */ purgesAt: string | null; purgedAt: string | null;
  operators: { memberId: string; studentId: string; name: string; role: OfficialRole }[]; followerCount: number; /** 계정과 올린 것의 확인하기 전인 신고 */ reportCount: number;
  /** 계정의 신고. 목록에서는 비어 있다 */ reports: ReportedContent["reports"];
};
export type OfficialInput = { kind: OfficialKind; name: string; introduction: string; leaderStudentId?: string };
export type OfficialContent = {
  id: string; content: string; createdAt: string; hidden: boolean; hiddenReason: string | null; deletedAt: string | null; deletedBy: string | null;
  /** 실제로 올린 학생. 탈퇴했으면 null */ uploader: { memberId: string; studentId: string; name: string } | null; reportCount: number; files: Attachment[];
};
const ADMIN_OFFICIALS = "/api/admin/official-accounts";
export const getAdminOfficials = () => request<AdminOfficial[]>("GET", ADMIN_OFFICIALS);
export const adminOfficialApi = {
  get: (id: string) => request<AdminOfficial>("GET", `${ADMIN_OFFICIALS}/${id}`),
  getContents: (id: string, target: FeedTarget, page: number) => request<Paged<OfficialContent>>("GET", `${ADMIN_OFFICIALS}/${id}/contents?target=${target}&page=${page}`),
  getActions: (id: string) => request<AdminAction[]>("GET", `${ADMIN_OFFICIALS}/${id}/actions`),
  create: (account: OfficialInput, logo: File | null) => {
    const form = new FormData();
    form.append("account", new Blob([JSON.stringify(account)], { type: "application/json" }));
    if (logo) form.append("file", logo);
    return request<{ id: string }>("POST", ADMIN_OFFICIALS, form);
  },
  update: (id: string, body: OfficialInput) => request("PUT", `${ADMIN_OFFICIALS}/${id}`, body),
  changeLogo: (id: string, file: File) => request("PUT", `${ADMIN_OFFICIALS}/${id}/logo`, fileForm(file)),
  changeLeader: (id: string, studentId: string) => request("PUT", `${ADMIN_OFFICIALS}/${id}/leader`, { studentId }),
  addOperator: (id: string, studentId: string) => request("POST", `${ADMIN_OFFICIALS}/${id}/operators`, { studentId }),
  removeOperator: (id: string, memberId: string) => request("DELETE", `${ADMIN_OFFICIALS}/${id}/operators/${memberId}`),
  stop: (id: string, reason: string) => request("POST", `${ADMIN_OFFICIALS}/${id}/stop`, { reason }),
  resume: (id: string) => request("POST", `${ADMIN_OFFICIALS}/${id}/resume`),
  remove: (id: string) => request("DELETE", `${ADMIN_OFFICIALS}/${id}`),
  restore: (id: string) => request("POST", `${ADMIN_OFFICIALS}/${id}/restore`),
  /** 되돌릴 수 없다 */
  purge: (id: string, reason: string) => request("POST", `${ADMIN_OFFICIALS}/${id}/purge`, { reason }),
  handleReports: (id: string) => request("PUT", `${ADMIN_OFFICIALS}/${id}/reports`),
  hide: (target: FeedTarget, id: string, reason: string) => request("POST", `${ADMIN_OFFICIALS}/contents/${target}/${id}/hide`, { reason }),
  show: (target: FeedTarget, id: string) => request("POST", `${ADMIN_OFFICIALS}/contents/${target}/${id}/show`),
  fileUrl: (target: FeedTarget, id: string, { id: fileId, url }: Attachment) => (url ? adminFileUrl(url) : `${BASE_URL}${FEED_REPORTS}/${target}/${id}/files/${fileId}/content`),
};

/** 신고된 공개 프로필 하나. */
export type ReportedProfile = Pick<ReportedContent, "reports" | "hidden" | "handledAt" | "handledBy"> & {
  memberId: string; studentId: string; name: string; major: string | null; introduction: Introduction; avatar: AvatarCode; photoUrl: string | null;
};
export const getProfileReports = (open: boolean, size: number) =>
  request<Paged<ReportedProfile>>("GET", `/api/admin/profile-reports?open=${open}&page=0&size=${size}`);
/** 관리자는 학생과 다른 쿠키로 로그인해서 사진을 받는 주소가 다르다 */
export const adminPhotoUrl = (photoUrl: string | null) => photoUrl && photoUrl.replace("/api/", "/api/admin/");
export const deleteMemberPhoto = (memberId: string) => request("DELETE", `/api/admin/members/${memberId}/photo`);
export const handleProfileReport = (memberId: string, action: "HIDE" | "RESTORE" | "DISMISS") => request("PUT", `/api/admin/profile-reports/${memberId}`, { action });
type ReportTarget = Pick<ReportedContent | ReportedMessage, "target" | "id">;
const reportPath = ({ target, id }: ReportTarget) => (target === "MESSAGE" ? `${CHAT_REPORTS}/${id}` : isFeedTarget(target) ? `${FEED_REPORTS}/${target}/${id}` : `/api/admin/community/reports/${target}/${id}`);
export const getCommunityReports = (open: boolean, size: number) =>
  request<Paged<ReportedContent>>("GET", `/api/admin/community/reports?open=${open}&page=0&size=${size}`);
const FEED_REPORTS = "/api/admin/feed/reports";
export const isFeedTarget = (target: string): target is FeedTarget => target === "FEED_POST" || target === "FEED_COMMENT" || target === "STORY" || target === "STORY_ANSWER";
export const getFeedReports = (open: boolean, size: number) =>
  request<Paged<Omit<ReportedContent, "title" | "boardName" | "marketPostId" | "gatherPostId"> & { postContent: string | null }>>("GET", `${FEED_REPORTS}?open=${open}&page=0&size=${size}`)
    .then((r): Paged<ReportedContent> => ({ ...r, content: r.content.map((it) => ({ ...it, marketPostId: null, gatherPostId: null, boardName: it.target === "STORY" || it.target === "STORY_ANSWER" ? "스토리" : "피드",
      title: it.target === "STORY" ? "스토리" : it.target === "FEED_POST" ? "피드 사진" : it.postContent || "글 없이 올린 사진" })) }));
/** 사진까지 지우고 되돌릴 수 없다 */
export const deleteReportedFeed = (content: ReportTarget) => request("DELETE", reportPath(content));
export const reportedFileUrl = (report: ReportTarget & Pick<ReportedContent, "files">, fileId: string) => {
  const { target, id, files } = report, url = files.find((file) => file.id === fileId)?.url;
  return url ? adminFileUrl(url) : `${BASE_URL}${target === "MESSAGE" || isFeedTarget(target) ? reportPath(report) : `/api/admin/community/posts/${id}`}/files/${fileId}/content`;
};
/** 지운 글에 남긴 파일은 관리자용 경로로 온다. 나머지는 이미 전체 주소다 */
export const adminFileUrl = (url: string) => (url.startsWith("/") ? BASE_URL + url : url);
export const handleReport = (content: ReportTarget, action: "HIDE" | "RESTORE" | "DISMISS") => request("PUT", reportPath(content), { action });
/** 신고된 채팅 메시지 하나. title과 targetId는 방이 딸린 글의 것이고, 보낸 학생이 탈퇴했으면 author가 null이다 */
export type ReportedMessage = Omit<ReportedContent, "target" | "marketPostId" | "gatherPostId" | "boardName" | "deletedAt"> & { target: "MESSAGE"; roomId: string; kind: ChatRoomKind; targetId: string; emoticon: SentEmoticon | null; shared: AdminShared | null };
/** 채팅으로 보낸 글이나 스토리. official이면 memberId와 name은 단체의 것이다. 줄까지 사라졌으면 memberId가 null이고, 사진까지 지웠으면 photo가 null이다 */
export type AdminShared = {
  type: Exclude<FeedTarget, "FEED_COMMENT" | "STORY_ANSWER">; id: string; memberId: string | null; studentId: string | null; name: string | null; official: boolean; /** 본문의 앞 100자 */ content: string | null;
  hidden: boolean; deletedAt: string | null; /** 24시간이 지난 스토리 */ expired: boolean; photo: Attachment | null;
};
export type ReportedMessageNearby = { sender: "REPORTED" | "OTHER" | "WITHDRAWN"; content: string; photoCount: number; documentCount: number; createdAt: string };
const CHAT_REPORTS = "/api/admin/chat/reports";
export const getChatReports = (open: boolean, size: number) =>
  request<Paged<Omit<ReportedMessage, "target">>>("GET", `${CHAT_REPORTS}?open=${open}&page=0&size=${size}`)
    .then((r): Paged<ReportedMessage> => ({ ...r, content: r.content.map((it) => ({ ...it, target: "MESSAGE" })) }));
/** 앞뒤 대화. 부를 때마다 관리 기록에 남는다 */
export const getReportedMessageContext = (id: string) => request<{ before: ReportedMessageNearby[]; after: ReportedMessageNearby[] }>("GET", `${CHAT_REPORTS}/${id}/context`);
// 모든 채팅방(#774). 관리자는 신고되지 않은 대화도 본다. 부를 때마다 관리 기록에 남는 것은 getAdminChatRoom뿐이다
/** members는 먼저 들어온 세 명이고 memberCount는 나간 사람까지 센다. 대화가 없었으면 lastMessageAt이 null이다 */
export type AdminChatRoom = { id: string; kind: ChatRoomKind; targetId: string; title: string; members: string | null; memberCount: number; createdAt: string; lastMessageAt: string | null };
/** 보낸 학생이 탈퇴했거나 NOTICE면 memberId, studentId, name이 null이다 */
export type AdminChatMessage = Pick<ChatMessage, "id" | "seq" | "content" | "files" | "createdAt" | "emoticon"> & { type: Exclude<ChatMessage["type"], "HIDDEN">; memberId: string | null; studentId: string | null; name: string | null; hidden: boolean; /** 세종캠퍼스 이름으로 보낸 관리자 */ adminName: string | null; shared: AdminShared | null; /** 이전 서버의 응답에는 없다 */ reactions?: { type: ChatReactionType; count: number; members: { memberId: string; studentId: string; name: string }[] }[] };
export type AdminChatMessages = { messages: AdminChatMessage[]; hasMore: boolean };
/** 방이 딸린 글이 사라졌으면 post가 null이다. joinedAt은 처음 들어온 때다 */
export type AdminChatRoomDetail = {
  room: AdminChatRoom; /** 장터 글의 종류나 동아리 이름 */ label: string | null; post: { title: string; content: string; hidden: boolean; deletedAt: string | null } | null; withdrawn: boolean; latest: AdminChatMessages;
  participants: { memberId: string; studentId: string; name: string; joinedAt: string; leftAt: string | null }[];
};
export type AdminMemberChat = { roomId: string; kind: ChatRoomKind; title: string; joinedAt: string; leftAt: string | null; messageCount: number; lastSentAt: string | null };
const ADMIN_CHAT = "/api/admin/chat";
export const getAdminChatRooms = (query: string, kind: ChatRoomKind | null, page: number) =>
  request<Paged<AdminChatRoom>>("GET", `${ADMIN_CHAT}/rooms?query=${encodeURIComponent(query)}&page=${page}${kind ? `&kind=${kind}` : ""}`);
export const getAdminChatRoom = (id: string) => request<AdminChatRoomDetail>("GET", `${ADMIN_CHAT}/rooms/${encodeURIComponent(id)}`);
export const getAdminChatMessages = (roomId: string, beforeSeq: number) => request<AdminChatMessages>("GET", `${ADMIN_CHAT}/rooms/${encodeURIComponent(roomId)}/messages?beforeSeq=${beforeSeq}`);
export const adminChatPhotoUrl = (messageId: string, fileId: string) => `${BASE_URL}${ADMIN_CHAT}/messages/${messageId}/files/${fileId}/content`;
export const getAdminMemberChats = (memberId: string, page: number) => request<Paged<AdminMemberChat>>("GET", `${ADMIN_CHAT}/members/${encodeURIComponent(memberId)}/rooms?page=${page}`);

/** 관리자가 세종캠퍼스 이름으로 학생 한 명과 말하는 방(#1224). 아직 보낸 적이 없으면 chatRoomId와 last로 시작하는 것이 null이다. left는 학생이 방에서 나갔는지다 */
export type SupportRoom = {
  memberId: string; studentId: string; name: string; major: string | null; grade: string | null; avatar: AvatarCode; photoUrl: string | null; chatRoomId: string | null; left: boolean; unreadCount: number;
  /** 마지막 메시지의 글. 사진이나 파일만 보냈으면 비어 있다 */ lastMessage: string | null; /** 마지막 메시지를 세종캠퍼스가 보냈는지 */ lastOfficial: boolean | null; lastMessageAt: string | null;
};
const SUPPORT = "/api/admin/support";
export const supportApi = {
  /** unread면 새 답장이 있는 방만 준다 */
  getRooms: (unread: boolean, page: number) => request<Paged<SupportRoom>>("GET", `${SUPPORT}?unread=${unread}&page=${page}&size=50`),
  getRoom: (memberId: string) => request<SupportRoom>("GET", `${SUPPORT}/${encodeURIComponent(memberId)}`),
  /** clientMessageId는 메시지마다 새로 만들고, 다시 보낼 때는 같은 값을 쓴다 */
  send: (memberId: string, body: { clientMessageId: string; content: string }) => request("POST", `${SUPPORT}/${encodeURIComponent(memberId)}/messages`, body),
  read: (memberId: string, seq: number) => request("PUT", `${SUPPORT}/${encodeURIComponent(memberId)}/read`, { seq }),
};

// 모든 장터 글(#758). 숨긴 글과 학생이 지운 글도 온다
/** 숨긴 글은 마감됐어도 HIDDEN이고, 지운 글은 늘 DELETED다 */
export type AdminMarketState = "OPEN" | "CLOSED" | "HIDDEN" | "DELETED";
/** memberId, studentId, name, major는 글쓴이고 item.author는 학생에게 보이는 이름이다. openReportCount는 처리 전인 신고의 수다. chatCount는 학생이 한 번이라도 말한 방만 센다 */
export type AdminMarketItem = { item: MarketItem & { commentCount: number }; hidden: boolean; memberId: string; studentId: string; name: string; major: string | null; reportCount: number; openReportCount: number; deletedAt: string | null };
export type AdminMarketDetail = {
  post: AdminMarketItem; content: string; images: (Attachment & { url: string })[]; rooms: AdminChatRoom[];
  participants: { memberId: string; studentId: string; name: string; major: string | null; selected: boolean; joinedAt: string }[];
  reports: (ReportedContent["reports"][number] & Pick<ReportedContent, "handledAt" | "handledBy">)[];
};
const ADMIN_MARKET = "/api/admin/market/items";
/** prohibitedOnly면 처리한 것까지 금지된 거래로 신고된 글만 온다 */
export const getAdminMarketItems = ({ query, type, state, prohibitedOnly }: { query: string; type: MarketType | null; state: AdminMarketState | null; prohibitedOnly: boolean }, page: number) =>
  request<Paged<AdminMarketItem>>("GET", `${ADMIN_MARKET}?${new URLSearchParams({ query, prohibitedOnly: String(prohibitedOnly), page: String(page), ...(type && { type }), ...(state && { state }) })}`);
export const getAdminMarketItem = (id: string) => request<AdminMarketDetail>("GET", `${ADMIN_MARKET}/${encodeURIComponent(id)}`);
export const setMarketItemHidden = (id: string, hidden: boolean) => request("PUT", `${ADMIN_MARKET}/${encodeURIComponent(id)}/hidden`, { hidden });

// 같이 하기의 모든 글(#987). 숨긴 글과 학생이 지운 글도 온다
export type AdminGathering = Omit<AdminMarketItem, "item"> & { item: Gathering };
export type AdminGatherDetail = {
  post: AdminGathering; content: string; rooms: AdminChatRoom[]; reports: AdminMarketDetail["reports"];
  /** selected가 거짓이면 지원하고 기다리는 학생이다 */
  participants: { memberId: string; studentId: string; name: string; major: string | null; role: string | null; message: string; selected: boolean; joinedAt: string }[];
  /** 글쓴이가 내보낸 학생. 탈퇴했으면 누구인지는 없다. restoredAt은 다시 참여할 수 있게 풀었을 때만 있다 */
  removals: { memberId: string | null; studentId: string | null; name: string | null; major: string | null; removedAt: string; restoredAt: string | null }[];
  actions: { type: string; adminName: string; createdAt: string }[];
};
const ADMIN_GATHER = "/api/admin/gatherings";
/** reportedOnly면 처리 전인 신고가 있는 글만 온다 */
export const getAdminGatherings = ({ query, type, state, reportedOnly }: { query: string; type: GatherType | null; state: AdminMarketState | null; reportedOnly: boolean }, page: number) =>
  request<Paged<AdminGathering>>("GET", `${ADMIN_GATHER}?${new URLSearchParams({ query, reportedOnly: String(reportedOnly), page: String(page), ...(type && { type }), ...(state && { state }) })}`);
export const getAdminGathering = (id: string) => request<AdminGatherDetail>("GET", `${ADMIN_GATHER}/${encodeURIComponent(id)}`);
export const setGatheringHidden = (id: string, hidden: boolean) => request("PUT", `${ADMIN_GATHER}/${encodeURIComponent(id)}/hidden`, { hidden });
export const closeAdminGathering = (id: string) => request("PUT", `${ADMIN_GATHER}/${encodeURIComponent(id)}/closed`);

export type MemberActivityKind = "COMMUNITY" | "LIKE" | "MARKET" | "GATHER" | "CHAT" | "REVIEW" | "EXAM" | "CLUB" | "SAVE" | "REPORT" | "CREDIT" | "PAYMENT" | "QUESTION";
/** 학생이 한 일 하나. title은 대상, content는 학생이 쓴 글이고, roomId는 채팅일 때만 있다. deletedAt, targetId, files는 학생이 지운 것에만 있다 */
export type MemberActivity = { kind: MemberActivityKind; at: string; memberId: string; studentId: string; name: string; action: string; title: string; detail: string | null; content: string | null; roomId: string | null; deletedAt: string | null; targetId: string | null; files: (Attachment & { url: string })[] };
/** memberId가 없으면 모든 학생이 최근 30일 동안 한 일이다. deletedOnly면 학생이 지운 것만 온다 */
export const getMemberActivities = (kind: MemberActivityKind | null, deletedOnly: boolean, page: number, memberId?: string) =>
  request<Paged<MemberActivity>>("GET", `${memberId ? member(memberId) : "/api/admin"}/activities?page=${page}${kind ? `&kind=${kind}` : ""}${deletedOnly ? "&deleted=true" : ""}`);

// AI 답변 신고 처리(#325)
export type AnswerReportStatus = "OPEN" | "RESOLVED" | "DISMISSED";
export type AnswerReport = { question: AdminQuestion; reason: AnswerReportReason; status: AnswerReportStatus; reportedAt: string; handledAt: string | null; handledBy: string | null };
export const getAnswerReports = (open: boolean, page: number, size = 20) => request<Paged<AnswerReport>>("GET", `/api/admin/answer-reports?open=${open}&page=${page}&size=${size}`);
export const putAnswerReportStatus = (id: string, status: AnswerReportStatus) => request("PUT", `/api/admin/answer-reports/${encodeURIComponent(id)}/status`, { status });

// AI 답변 평가 보기(#513). 선택 수는 지금 등록된 두 지침으로 만든 답만 센다
export type AnswerFeedback = { question: AdminQuestion; rating: AnswerRating; reason: AnswerFeedbackReason | null; ratedAt: string };
export type AnswerFeedbackSummary = { likes: number; dislikes: number; reasons: Partial<Record<AnswerFeedbackReason, number>>; comparing: boolean; currentChosen: number; candidateChosen: number };
export const getAnswerFeedbacks = (rating: AnswerRating, page: number) => request<Paged<AnswerFeedback>>("GET", `/api/admin/answer-feedbacks?rating=${rating}&page=${page}`);
export const getAnswerFeedbackSummary = () => request<AnswerFeedbackSummary>("GET", "/api/admin/answer-feedbacks/summary");

// 알림함. 앱의 알림함과 같은 목록이다. path가 없고 공지가 있으면 묶음 알림이라 그 공지들을 보여 준다
export type InboxItem = { id: string; title: string; body: string; path: string | null; read: boolean; createdAt: string; noticeCount: number };
const INBOX = "/api/me/notifications";
// 30일이 지나면 지워지고 하루에 몇 개만 와서 앱처럼 한 번에 받는다
export const getInbox = () => request<PageOf<InboxItem>>("GET", `${INBOX}?size=100`);
export const getInboxItem = (id: string) => request<{ notification: InboxItem; notices: DocumentCard[] }>("GET", `${INBOX}/${encodeURIComponent(id)}`);
export const countInbox = () => request<{ count: number }>("GET", `${INBOX}/unread-count`);
export const readInboxItem = (id: string) => request("PUT", `${INBOX}/${encodeURIComponent(id)}/read`);
export const readInbox = () => request("PUT", `${INBOX}/read`);

// 문의와 오류 제보(#832). environment는 오류 제보에만 있고, 화면에 보인 글자를 그대로 보낸다
export type InquiryType = "QUESTION" | "BUG";
export type InquiryStatus = "OPEN" | "IN_PROGRESS" | "DONE";
export type InquiryEnvironment = { client: string | null; device: string | null; screen: string | null };
export type Inquiry = { id: string; type: InquiryType; content: string; status: InquiryStatus; images: Attachment[]; answer: string | null; answeredAt: string | null; createdAt: string };
export const getInquiries = (size: number) => request<Paged<Inquiry>>("GET", `/api/inquiries?size=${size}`);
export const getInquiry = (id: string) => request<Inquiry>("GET", `/api/inquiries/${encodeURIComponent(id)}`);
export const createInquiry = (body: { type: InquiryType; content: string; imageFileIds: string[]; environment: InquiryEnvironment | null }) => request<Inquiry>("POST", "/api/inquiries", body);
export const inquiryImageUrl = (id: string, fileId: string) => `${BASE_URL}/api/inquiries/${id}/images/${fileId}/content`;
export type AdminInquiry = { inquiry: Inquiry; sender: { memberId: string; studentId: string; name: string; major: string | null }; answeredBy: string | null; handledAt: string | null; handledBy: string | null; version: number } & InquiryEnvironment;
/** 처리함은 세지 않는다. 한 건도 없는 조합은 빠진다 */
export type InquiryCount = { type: InquiryType; status: InquiryStatus; count: number };
export const getAdminInquiries = (type: InquiryType | null, status: InquiryStatus, size: number) =>
  request<Paged<AdminInquiry>>("GET", `/api/admin/inquiries?status=${status}&size=${size}${type ? `&type=${type}` : ""}`);
export const getInquiryCounts = () => request<InquiryCount[]>("GET", "/api/admin/inquiries/counts");
export const putInquiryStatus = (id: string, status: InquiryStatus, version: number) => request<AdminInquiry>("PUT", `/api/admin/inquiries/${id}/status`, { status, version });
export const answerInquiry = (id: string, answer: string, version: number) => request<AdminInquiry>("PUT", `/api/admin/inquiries/${id}/answer`, { answer, version });
export const adminInquiryImageUrl = (id: string, fileId: string) => `${BASE_URL}/api/admin/inquiries/${id}/images/${fileId}/content`;

/** 이모티콘 관리. applicant는 신청한 학생이고, 관리자가 만들었거나 탈퇴했으면 null이다. 학생이 직접 내렸으면 handledBy가 null이다 */
export type AdminEmoticonPack = Pick<EmoticonPack, "id" | "name" | "summary" | "maker" | "defaultPack" | "emoticons"> & {
  status: EmoticonStatus; rejectReason: string | null; receivedCount: number; version: number; createdAt: string; publishedAt: string | null; handledAt: string | null; handledBy: string | null;
  applicant: { memberId: string; studentId: string; name: string } | null;
};
/** 새로 만들 때는 version이 null이다. 기본 묶음은 그림이 8개보다 적어도 된다 */
export type AdminEmoticonPackInput = Omit<EmoticonPackInput, "original" | "keepable"> & { defaultPack: boolean; version: number | null };
const ADMIN_PACKS = "/api/admin/emoticon-packs";
export const getAdminEmoticonPacks = (status: EmoticonStatus, page: number) => request<Paged<AdminEmoticonPack>>("GET", `${ADMIN_PACKS}?status=${status}&page=${page}&size=20`);
export const getAdminEmoticonPack = (id: string) => request<AdminEmoticonPack>("GET", `${ADMIN_PACKS}/${encodeURIComponent(id)}`);
export const createAdminEmoticonPack = (body: AdminEmoticonPackInput) => request<AdminEmoticonPack>("POST", ADMIN_PACKS, body);
export const putAdminEmoticonPack = (id: string, body: AdminEmoticonPackInput) => request<AdminEmoticonPack>("PUT", `${ADMIN_PACKS}/${id}`, body);
export const putAdminEmoticonStatus = (id: string, body: { status: EmoticonStatus; rejectReason: string | null; version: number }) => request<AdminEmoticonPack>("PUT", `${ADMIN_PACKS}/${id}/status`, body);
export function uploadAdminEmoticonImage(file: File): Promise<UploadedImage> {
  const form = new FormData();
  form.append("file", file);
  return request<UploadedImage>("POST", `${ADMIN_PACKS}/images`, form);
}

/** 학생과 동아리가 올리는 교내 소식. 시각은 세계 표준시로 온다. 첫 포스터가 목록에 보인다 */
export type StudentNewsKind = "PERFORMANCE" | "EXHIBITION" | "CONTEST" | "GATHERING" | "ETC";
export type StudentNewsContent = { kind: StudentNewsKind; title: string; startsAt: string; endsAt: string; place: string | null; description: string; linkUrl: string | null; posterIds: string[] };
/** 올린 이름. 둘 다 없으면 세종캠퍼스다 */
export type StudentNewsHost = { club: { id: string; name: string; logoUrl: string | null } | null; /** 동아리가 아닌 단체의 공식 계정. kind는 "학생회"나 "단체"다 */ group: { id: string; name: string; kind: string; logoUrl: string | null } | null; member: FeedMember | null };
export type StudentNews = StudentNewsContent & { id: string; host: StudentNewsHost; ended: boolean; saved: boolean; /** 고치고 내릴 수 있다 */ mine: boolean; reported: boolean };
export type StudentNewsStatus = "PENDING" | "APPROVED" | "REJECTED" | "HIDDEN";
/** reason은 돌려보내거나 내린 까닭이다. HIDDEN인데 비어 있으면 올린 사람이 내린 것이다. edit은 올라간 소식을 고친 내용이고, 그 reason이 있으면 돌려보낸 것이다 */
export type MyStudentNews = { news: StudentNews; status: StudentNewsStatus; reason: string | null; edit: { content: StudentNewsContent; reason: string | null } | null; /** 단체의 소식일 때만 있다 */ uploader: Uploader | null };
/** clubId가 null이면 내 이름으로 올린다 */
export type StudentNewsInput = StudentNewsContent & { clubId: string | null; groupId: string | null };
export type StudentNewsReportReason = "AD" | "FALSE_INFO" | "COPYRIGHT" | "UNPLEASANT";
const STUDENT_NEWS = "/api/student-news", studentNewsPath = (id: string) => `${STUDENT_NEWS}/${encodeURIComponent(id)}`;
export const getStudentNewsList = () => request<StudentNews[]>("GET", STUDENT_NEWS);
export const getSavedStudentNews = () => request<StudentNews[]>("GET", `${STUDENT_NEWS}/saved`);
export const getStudentNews = (id: string) => request<StudentNews>("GET", studentNewsPath(id));
export const getMyStudentNewsList = () => request<MyStudentNews[]>("GET", `${STUDENT_NEWS}/mine`);
export const getMyStudentNews = (id: string) => request<MyStudentNews>("GET", `${STUDENT_NEWS}/mine/${encodeURIComponent(id)}`);
export const createStudentNews = (body: StudentNewsInput) => request<{ id: string }>("POST", STUDENT_NEWS, body);
export const putStudentNews = (id: string, body: StudentNewsInput) => request("PUT", studentNewsPath(id), body);
export const takeDownStudentNews = (id: string) => request("PUT", `${studentNewsPath(id)}/take-down`);
export const deleteStudentNews = (id: string) => request("DELETE", studentNewsPath(id));
export const setStudentNewsSave = (id: string, saved: boolean) => request(saved ? "PUT" : "DELETE", `${studentNewsPath(id)}/save`);
export const reportStudentNews = (id: string, reason: StudentNewsReportReason) => request("PUT", `${studentNewsPath(id)}/report`, { reason });
export const studentNewsPosterUrl = (id: string, posterId: string) => `${BASE_URL}${studentNewsPath(id)}/posters/${posterId}`;

/** 관리자가 나눠 보는 칸. REMOVED에는 내린 것과 지운 것이 함께 있다 */
export type StudentNewsTab = "PENDING" | "LIVE" | "REJECTED" | "ENDED" | "REMOVED";
export type StudentNewsAction = "APPROVE" | "REJECT" | "TAKE_DOWN" | "RESTORE" | "DELETE" | "PURGE" | "REPORT_DISMISS";
/** applicant는 마지막으로 신청한 학생이고, 탈퇴했거나 관리자가 만들었으면 null이다. deleteReason이 비어 있으면 올린 사람이 지운 것이다. actions와 reports는 하나를 볼 때만 온다 */
export type AdminStudentNews = {
  detail: MyStudentNews; applicant: { memberId: string; studentId: string; name: string } | null; /** 거짓이면 올린 동아리나 단체의 계정이 멈췄거나 지워져 보이지 않는다 */ hostOpen: boolean; version: number; appliedAt: string; deletedAt: string | null; deleteReason: string | null; purgeAt: string | null; openReports: number;
  actions: { type: string; adminName: string; detail: string; createdAt: string }[]; reports: { reason: StudentNewsReportReason; createdAt: string; handledAt: string | null; handledBy: string | null; reporter: Reporter | null }[];
};
export type ReportedStudentNews = { id: string; title: string; hostName: string; reasons: StudentNewsReportReason[]; reportedAt: string; handledAt: string | null; handledBy: string | null; visible: boolean };
const ADMIN_STUDENT_NEWS = "/api/admin/student-news", adminStudentNews = (id: string) => `${ADMIN_STUDENT_NEWS}/${encodeURIComponent(id)}`;
export const getAdminStudentNewsList = (tab: StudentNewsTab, page: number) => request<Paged<AdminStudentNews>>("GET", `${ADMIN_STUDENT_NEWS}?tab=${tab}&page=${page}&size=20`);
export const getStudentNewsCounts = () => request<Record<StudentNewsTab, number>>("GET", `${ADMIN_STUDENT_NEWS}/counts`);
export const getReportedStudentNews = (open: boolean, page: number) => request<Paged<ReportedStudentNews>>("GET", `${ADMIN_STUDENT_NEWS}/reports?open=${open}&page=${page}&size=20`);
export const getAdminStudentNews = (id: string) => request<AdminStudentNews>("GET", adminStudentNews(id));
export const createAdminStudentNews = (body: StudentNewsInput) => request<{ id: string }>("POST", ADMIN_STUDENT_NEWS, body);
export const putAdminStudentNews = (id: string, body: StudentNewsInput) => request("PUT", adminStudentNews(id), body);
export const handleStudentNews = (id: string, body: { action: StudentNewsAction; reason: string | null; version: number }) => request("PUT", `${adminStudentNews(id)}/status`, body);
export const uploadAdminStudentNewsPoster = (file: File) => request<{ id: string }>("POST", `${ADMIN_STUDENT_NEWS}/posters`, fileForm(file));
export const adminStudentNewsPosterUrl = (id: string, posterId: string) => `${BASE_URL}${adminStudentNews(id)}/posters/${posterId}`;

// 공부 타이머(#1262). 타이머는 앱에서만 켜고 웹은 기록과 순위를 본다. 시간은 모두 초다
export type StudyPeriod = "DAY" | "WEEK" | "MONTH";
export type StudyScope = "FRIEND" | "MAJOR" | "GRADE" | "ALL";
export type StudyGroupBy = "MAJOR" | "GRADE";
/** admissionYear는 빈 글자일 수 있다 */
export type StudyRank = { rank: number; name: string; admissionYear: string; major: string | null; avatar: AvatarCode; photoUrl: string | null; mine: boolean; seconds: number };
type StudyJoin = { joined: boolean; /** 관리자가 나를 순위에서 뺐다 */ excluded: boolean };
/** myMajor와 myGrade는 학교가 알려 주지 않았으면 null이다. me는 100위 밖이어도 오고, 아직 0초이거나 순위에서 빠졌으면 null이다 */
export type StudyRanking = StudyJoin & { myMajor: string | null; myGrade: string | null; entries: StudyRank[]; me: StudyRank | null };
/** rank는 사람이 모자라 순위에 들지 못했으면 null이다 */
export type StudyGroup = { rank: number | null; name: string; averageSeconds: number; studentCount: number; mine: boolean };
/** entries는 requiredCount명 이상이 공부한 학과나 학년, mine은 내 학과나 학년(모르면 null)이다 */
export type StudyGroupRanking = StudyJoin & { requiredCount: number; entries: StudyGroup[]; mine: StudyGroup | null };
export type StudySession = { id: string; startedAt: string; /** 재고 있으면 null */ endedAt: string | null; seconds: number };
/** days는 공부한 날만 있고, 새벽 5시를 넘긴 기록은 두 날에 나눠 센다 */
export type StudyRecords = { days: { date: string; seconds: number }[]; sessions: StudySession[] };
const STUDY = "/api/me/study";
/** 새벽 5시에 바뀌는 오늘 날짜 */
export const getStudyToday = () => request<{ today: string }>("GET", STUDY).then((it) => it.today);
export const getStudyRecords = (month: string) => request<StudyRecords>("GET", `${STUDY}/records?month=${month}`);
export const getStudyRanking = (period: StudyPeriod, scope: StudyScope) => request<StudyRanking>("GET", `${STUDY}/ranking?period=${period}&scope=${scope}`);
export const getStudyGroupRanking = (period: StudyPeriod, by: StudyGroupBy) => request<StudyGroupRanking>("GET", `${STUDY}/ranking/groups?period=${period}&by=${by}`);
export const setStudyRankingJoined = (joined: boolean) => request(joined ? "PUT" : "DELETE", `${STUDY}/ranking`);

export type AdminStudyMember = { memberId: string; studentId: string; name: string; major: string | null; joined: boolean; excluded: boolean; /** 순위에서 뺀 학생이 아니면 null */ excludedAt: string | null; excludedReason: string | null; running: boolean; /** 지운 기록은 빼고 센다 */ sessionCount: number; totalSeconds: number; lastStartedAt: string | null };
/** 직접 끝냄, 답이 없어 끝남, 앱을 나가서 끝남, 관리자가 끝냄 */
export type StudyEndReason = "STOP" | "LIMIT" | "LEFT" | "ADMIN";
export type AdminStudySession = StudySession & { /** 재고 있으면 null */ endReason: StudyEndReason | null; removedAt: string | null };
const ADMIN_STUDY = "/api/admin/study";
export const getAdminStudyMembers = (query: string, excludedOnly: boolean, page: number) => request<Paged<AdminStudyMember>>("GET", `${ADMIN_STUDY}/members?query=${encodeURIComponent(query)}&excluded=${excludedOnly}&page=${page}`);
/** 보면 관리 기록이 남는다 */
export const getAdminStudySessions = (memberId: string, page: number) => request<Paged<AdminStudySession>>("GET", `${ADMIN_STUDY}/members/${memberId}/sessions?page=${page}`);
export const removeStudySession = (id: string, reason: string) => request("POST", `${ADMIN_STUDY}/sessions/${id}/remove`, { reason });
export const restoreStudySession = (id: string) => request("POST", `${ADMIN_STUDY}/sessions/${id}/restore`);
export const excludeFromStudyRanking = (memberId: string, reason: string) => request("POST", `${ADMIN_STUDY}/members/${memberId}/exclude`, { reason });
export const includeInStudyRanking = (memberId: string) => request("POST", `${ADMIN_STUDY}/members/${memberId}/include`);
/** 최근에 처리한 200건 */
export const getStudyActions = () => request<AdminAction[]>("GET", `${ADMIN_STUDY}/actions`);
