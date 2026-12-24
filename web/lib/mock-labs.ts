// 연구실 모집의 고정 응답. 글, 이름, 연락처는 모두 지어낸 것이다. 올리거나 고친 글은 화면을 새로 고치면 처음으로 돌아간다.
// 댓글, 좋아요, 지우기는 커뮤니티 것을 쓰므로 여기서 함께 흉내 낸다. sessionStorage의 cg_mock_case가 recruits-empty면 빈 목록이다.
import { ApiError, type Comment, type CommunityTarget, type LabPost, type LabPostDetail, type LabPostFilter, type LabPostInput, type PageOf, type Professor } from "./api";
import { getProfessors } from "./mock";

const PAGE = 20;
const wait = <T,>(value: T) => new Promise<T>((r) => setTimeout(() => r(value), 150));
const day = (days: number) => new Date(Date.now() + days * 86_400_000).toLocaleDateString("sv-SE", { timeZone: "Asia/Seoul" });
const ago = (hours: number) => new Date(Date.now() - hours * 3_600_000).toISOString();
const LONG_FIELD = "자율비행 제어와 경로 계획, Reinforcement-Learning-Based-Multi-Agent-Navigation";

type Row = Omit<LabPostDetail, "post"> & { post: Omit<LabPost, "state"> };
const row = (id: string, title: string, professor: [string | null, string, string[], string], rest: Partial<Row["post"]>, detail: Partial<Omit<Row, "post">> = {}): Row => ({
  post: { id, type: "RECRUIT", title, professorKey: professor[0], professorName: professor[1], departments: professor[2], researchField: professor[3],
    targets: ["UNDERGRADUATE"], startsOn: null, endsOn: null, author: "20학번 예시학과 김**", commentCount: 0, createdAt: ago(1), ...rest },
  content: "함께 연구할 학생을 찾아요.\n매주 한 번 모여 논문을 읽고, 학기마다 작은 과제를 하나씩 맡아요.", applyMethod: "lab@example.com으로 자기소개를 보내 주세요.",
  mine: false, liked: false, likeCount: 0, files: [], ...detail,
});
const HONG: [string, string, string[], string] = ["p1", "홍길동", ["컴퓨터공학과", "인공지능데이터사이언스학과"], "인공지능, 컴퓨터 비전"];
const LEE: [string, string, string[], string] = ["p3", "이보기", ["우주항공시스템공학부 지능형드론융합전공"], LONG_FIELD];
let rows: Row[] = [
  row("lab-1", "컴퓨터 비전 연구실에서 겨울방학 학부연구생을 찾아요", HONG, { targets: ["UNDERGRADUATE", "MASTER"], startsOn: day(-7), endsOn: day(10), createdAt: ago(2) }, { likeCount: 3 }),
  row("lab-2", "오늘까지 석사 과정 연구생을 모집해요", HONG, { targets: ["MASTER"], startsOn: day(-14), endsOn: day(0), createdAt: ago(20) }),
  row("lab-3", "드론 연구실 봄학기 모집", LEE, { targets: ["MASTER", "DOCTOR"], startsOn: day(7), endsOn: day(30), createdAt: ago(30) }),
  row("lab-4", "관광 데이터 연구실 학부연구생 상시 모집", ["p4", "박견본", ["호텔관광외식경영학부 호텔관광경영학전공"], "관광 데이터 분석"], { createdAt: ago(50), author: "20학번 소프트웨어학과 테**" }, { mine: true }),
  row("lab-5", "연구실에서 만든 길 안내 로봇을 소개해요", HONG, { type: "PROMOTION", targets: [], createdAt: ago(70) }, { applyMethod: "", content: "학생들과 만든 로봇을 소개해요. 궁금한 점은 댓글로 물어보세요." }),
  row("lab-6", "가을학기 학부연구생 모집", LEE, { startsOn: day(-30), endsOn: day(-1), createdAt: ago(720) }),
  // 교수가 목록에서 빠진 글이다
  row("lab-7", "구조 실험을 도와줄 학부연구생을 찾아요", [null, "최가상", ["건축공학과"], "내진 구조"], { endsOn: day(5), createdAt: ago(800) }),
];
const comments = new Map<string, Comment[]>();

const missing = () => new ApiError(404, "RESOURCE_NOT_FOUND", "요청한 정보를 찾지 못했어요.");
function toPost({ post }: Row): LabPost {
  const today = day(0);
  const state = post.type === "PROMOTION" ? null : post.startsOn && post.startsOn > today ? "NOT_YET" : post.endsOn && post.endsOn < today ? "CLOSED" : "OPEN";
  return { ...post, state, commentCount: comments.get(post.id)?.length ?? 0 };
}
async function find(id: string): Promise<Row> {
  await wait(null);
  const found = rows.find((it) => it.post.id === id);
  if (!found) throw missing();
  return found;
}
export async function getLabPosts({ query, department, target, type, professorKey, openOnly }: LabPostFilter, page: number): Promise<PageOf<LabPost>> {
  await wait(null);
  const found = (sessionStorage.getItem("cg_mock_case") === "recruits-empty" ? [] : rows).map(toPost).filter((it) =>
    [it.title, it.researchField, it.professorName, ...it.departments].join(" ").toLowerCase().includes(query.toLowerCase())
    && (!department || it.departments.includes(department)) && (!target || it.targets.includes(target)) && (!type || it.type === type)
    && (!professorKey || it.professorKey === professorKey) && (!openOnly || it.state === "OPEN"));
  return { content: found.slice(page * PAGE, (page + 1) * PAGE), page: { totalElements: found.length } };
}
export async function getLabPost(id: string): Promise<LabPostDetail> { const found = await find(id); return { ...found, post: toPost(found) }; }

async function professorOf(key: string | null): Promise<Professor> {
  const found = (await getProfessors()).find((it) => it.id === key);
  if (!found) throw new ApiError(400, "INVALID_REQUEST", "연구실을 목록에서 골라 주세요.");
  return found;
}
export async function createLabPost(body: LabPostInput): Promise<{ id: string }> {
  const lab = await professorOf(body.professorKey), id = `lab-new-${Date.now()}`;
  rows = [apply(row(id, body.title, [lab.id, lab.name, lab.departments, ""], { createdAt: ago(0), author: "20학번 소프트웨어학과 테**" }, { mine: true }), body), ...rows];
  return { id };
}
const apply = (old: Row, { type, title, researchField, targets, startsOn, endsOn, content, applyMethod }: LabPostInput): Row =>
  ({ ...old, content, applyMethod, post: { ...old.post, type, title, researchField, targets, startsOn, endsOn } });
export async function putLabPost(id: string, body: LabPostInput): Promise<void> {
  const old = await find(id), next = apply(old, body);
  if (body.professorKey && body.professorKey !== old.post.professorKey) {
    const lab = await professorOf(body.professorKey);
    next.post = { ...next.post, professorKey: lab.id, professorName: lab.name, departments: lab.departments };
  }
  rows = rows.map((it) => (it === old ? next : it));
}

export const getComments = (postId: string): Promise<Comment[]> => wait(comments.get(postId) ?? []);
export async function createComment(postId: string, content: string): Promise<{ id: string }> {
  const id = `comment-${Date.now()}`;
  comments.set(postId, [...(await getComments(postId)), { id, author: "20학번 소프트웨어학과 테**", authorProfileId: null, postAuthor: false, content, deleted: false, mine: true, liked: false, likeCount: 0, createdAt: ago(0), replies: [] }]);
  return { id };
}
export async function deleteContent({ kind, id }: CommunityTarget): Promise<void> {
  await wait(null);
  if (kind === "posts") rows = rows.filter((it) => it.post.id !== id);
  else comments.forEach((list, postId) => comments.set(postId, list.filter((it) => it.id !== id)));
}
export async function setLike({ id }: CommunityTarget, liked: boolean): Promise<void> {
  await wait(null);
  rows = rows.map((it) => (it.post.id === id ? { ...it, liked, likeCount: it.likeCount + (liked ? 1 : -1) } : it));
}
