# sejong-campus web

세종대 교내 정보를 묻고, 지도에서 보고, 저장하는 화면이다. 로그인, 내 정보, 질문은 서버(`../server`)를 부른다. 저장, 홈 공지 목록, 공지 상세, 지도, 내 활동은 서버에 아직 없어 그 구역만 비거나 오류로 보인다.

무엇을 왜 이렇게 만들었는지는 `docs/PRD.md` 7절과 `docs/superpowers/specs/`의 화면별 디자인 결정에 있다. 만든 순서와 시안과 다르게 둔 것은 `docs/superpowers/plans/2026-12-23-frontend-first.md`에 있다.

## 실행

```bash
npm install
NEXT_PUBLIC_MOCK=1 npm run dev -- --port 3100
```

http://localhost:3100 을 연다. `NEXT_PUBLIC_MOCK=1`을 주지 않으면 서버를 부른다. 서버 주소는 `NEXT_PUBLIC_API_BASE_URL`이고, 비우면 개발은 `http://localhost:8080`, 운영 빌드는 `https://api.sejong-campus.chuseok22.com`이다. 학교 주변의 지도는 `NEXT_PUBLIC_KAKAO_MAP_KEY`(카카오맵 JavaScript 키)가 있을 때만 보이고, 카카오에 등록한 주소에서만 나온다. 서버를 부를 때는 3000번 포트로 띄운다(서버 dev 설정이 허용하는 주소).

| 명령 | 하는 일 |
|---|---|
| `NEXT_PUBLIC_MOCK=1 npm run dev -- --port 3100` | 개발 서버 |
| `npm run lint` | ESLint |
| `npm run build` | 운영 빌드. 고정 응답이 켜져 있으면 실패한다(아래) |

## 버전

Next.js 16.5.3(App Router), React 19.3.1, TypeScript 5, Three.js 0.187, `@seed-design/css` 3.7.1(토큰만 쓴다).

이 Next.js는 예전 판과 다른 곳이 많다. 코드를 쓰기 전에 `AGENTS.md`를 읽는다.

## 값 고르기

`app/globals.css`의 변수를 쓴다. 값을 바꾸면 쓰는 화면이 모두 바뀐다.

| 고를 값 | 쓰는 것 |
|---|---|
| 글자 크기 12~18px | `var(--font-12)` ~ `var(--font-18)`. 그 밖의 크기와 `clamp()`는 숫자로 쓴다 |
| 모서리 | SEED의 `var(--seed-radius-*)`: `r0_5`(2) `r1`(4) `r1_5`(6) `r2`(8) `r2_5`(10) `r3`(12) `r3_5`(14) `r4`(16) `r5`(20) `r6`(24) `full`(알약) |
| SEED에 없는 모서리 | `var(--radius-3)`, `var(--radius-5)`, `var(--radius-22)`, `var(--radius-28)`. 원은 `50%` |
| 튀는 움직임 | `var(--ease-bounce)`, 더 크게 튀려면 `var(--ease-bounce-strong)` |

- 되풀이되지 않는 값은 변수로 만들지 않고 숫자로 쓴다.
- 여러 값 중에서 고르는 칩은 `components/Chip.tsx`를 쓴다. 늘어놓는 간격만 감싸는 쪽에서 정한다.

## 실패를 알리는 법

| 상황 | 쓰는 것 |
|---|---|
| 화면 전체를 못 불러옴 | `<LoadFailed title="글을 불러오지 못했어요" desc={reasonOf(err)} />` |
| 화면의 한 구역만 못 불러옴 | `<SectionFailed message={`글을 불러오지 못했어요. ${reasonOf(err)}`} onRetry={reload} />`. 빈 목록이나 0으로 보이지 않는다 |
| 누른 일이 실패함(저장, 보내기) | `attempt()`나 `toastError()`. 적던 내용은 그대로 둔다 |
| 로그인이 풀림(401) | 화면에서 다루지 않는다. `lib/api.ts`가 알리고 `MeGate`가 로그인으로 보냈다가 보던 곳으로 돌아온다. 로그인 없이 열리는 화면은 그대로 둔다 |

- 두 컴포넌트는 `components/state/AppStates.tsx`에 있다. `onRetry`를 주지 않으면 화면을 새로 연다. 여백과 글자 크기는 `className`으로 바꾸고, 버튼을 가득 채우려면 `wide`를 준다.
- 길게 적는 화면에는 `<LeaveGuard now={[지금 값]} from={[처음 값]} />`(`components/LeaveGuard.tsx`)를 둔다. 적은 것이 있을 때만 나가기 전에 묻는다. 문구를 화면에 맞추려면 같은 파일의 `useAskLeave(적은 것이 있는지, 제목, 설명)`을 쓰고 `dialog`를 그린다. 링크가 아닌 버튼으로 떠나는 곳은 `leaveWith(() => ...)`로 감싼다.
- 글을 적는 칸은 `useState` 대신 `lib/kept.ts`의 `useKept("이름", 처음 값)`을 쓴다. 쓰는 중에 로그인이 풀려도 다시 로그인하면 적던 값이 돌아온다.

## 고정 응답

- `NEXT_PUBLIC_MOCK=1`이면 `lib/api.ts`의 함수가 서버 대신 `lib/mock.ts`의 고정 응답을 돌려준다. 화면은 `lib/api.ts`만 부른다.
- 이 값을 켠 채로 운영 빌드를 하면 `next.config.ts`가 막는다.
- 가짜 로그인: 학번 `20000001`은 처음 온 학생(온보딩으로 간다), `20000002`는 가입한 학생(홈으로 간다), `20000003`은 잠긴 포털 계정, `20000004`는 포털 연결 실패, 그 밖은 틀렸다는 문구가 나온다. 틀리면 다음부터 사람 확인을 묻고, 같은 학번으로 세 번 틀리면 막힌다. 막힌 학번은 `/admin/login-unlock`에서 푼다(새로 고치면 횟수가 처음으로 돌아간다). 비밀번호는 아무 값이나 되고, 어디에도 보내거나 저장하지 않는다.
- 질문 답변은 질문에 든 낱말로 경우를 고른다: 못찾음, 만료, 꺾쇠, 장애, 크레딧, 예산.
- 개발에서만 주소에 `?sun=18:30`을 붙이면 그 시각의 지도를 본다.

## 주소

| 주소 | 화면 | 로그인 |
|---|---|---|
| `/` | 홈 | 없어도 열린다 |
| `/map` | 관심 지도 | 없어도 열린다 |
| `/search` | 질문 답변 | 필요 |
| `/knowledge` | 내 지식 | 필요 |
| `/community`, `/community/boards`, `/community/mine` | 커뮤니티 첫 화면, 게시판 글 목록, 내 활동(알림). 처음에는 이용 동의가 먼저 나온다 | 필요 |
| `/community/write`, `/community/{글}`, `/community/{글}/edit` | 글쓰기, 글 상세, 글 고치기 | 필요 |
| `/saved` | 저장 (내 정보에서 연다) | 필요 |
| `/me` | 내 정보 | 필요 |
| `/notifications`, `/notifications/{알림}` | 알림함, 묶음 알림의 공지들. 머리줄의 종으로 연다 | 필요 |
| `/login` | 로그인 | |
| `/onboarding` | 온보딩 | |
| `/admin/login` | 관리자 로그인 | |
| `/admin/settings` | 운영 설정 (`/admin`은 여기로 보낸다) | 관리자 |
| `/admin/login-unlock` | 로그인 제한 풀기 | 관리자 |
| `/dev/components` | 컴포넌트 모아 보기 | 개발에서만 열린다 |

## 폴더

```
app/
  layout.tsx, globals.css     바탕 틀, SEED 토큰과 대표색
  (app)/                      머리줄·바닥줄·아래 탭이 붙는 화면
    layout.tsx                Header, Footer, TabBar, MeGate
    page.tsx                  홈
    map/ search/ knowledge/ saved/ me/   화면 하나에 폴더 하나
  (auth)/                     로그인, 온보딩, 관리자 로그인 (AuthShell)
  admin/                      관리자 화면. 옆 메뉴가 붙고 학생 화면의 틀은 쓰지 않는다
  dev/components/             컴포넌트 모아 보기
components/
  Button, TextField, Dialog, StepBar, Icon, Logo, Wordmark,
  Toaster, SaveButton, Chip      공통 컴포넌트
  Header, Footer, Nav(TabBar), ServiceMove, AuthShell    화면 틀
  Composer                    질문창
  KnowledgeGraph              지식 그래프
  knowledge/                  GraphCanvas(내 지식 그래프), KnowledgePanel
  home/                       TodayCampus, MyKnowledge, BuildingNames
  map/                        CampusMap(3D 지도), MapPanel(건물 패널)
  search/                     Turn(묻고 답하기 한 번), SourceList(출처)
lib/
  api.ts                      화면이 부르는 API
  mock.ts, mock-shapes.ts     고정 응답, 교내 건물의 덩어리
  mock-admin.ts               관리자 API의 고정 응답
  me.tsx                      로그인 상태와 MeGate
  map/scene.js                Three.js로 지도를 세운다
  map/sun.ts, route.ts, project.ts, data.ts   해 위치, 걸어가는 길, 좌표 변환, 배경 자료
  campus.ts, saves.ts, highlight.ts     행사 글자, 저장 목록 나누기, 날짜 형광펜
  interests.ts, profileItems.ts         분류 11개, 포털 항목 이름
  ask.ts, signupDraft.ts      화면 사이에 메모리로만 넘기는 값
  toast.ts, reveal.ts         알림, 원으로 퍼지는 전환
mocks/campus-buildings.json   건물 28개의 이름, 층수, 바닥 윤곽
public/map/                   지도 배경과 길 (© OpenStreetMap contributors)
```

- 바닥줄은 홈·저장·내 정보에만 있다. 화면을 가득 쓰는 질문 답변, 관심 지도, 내 지식에는 없다.
- 아래 탭은 760px 이하에서, 위쪽 메뉴는 761px 이상에서 나온다. 전체 메뉴(`AllMenu`)는 모든 폭에서 나오고, 홈 바로가기와 함께 `components/features.ts`의 목록을 쓴다.
- 동아리처럼 자기 메뉴를 가진 서비스는 그 폴더의 `service.ts`에 이름과 메뉴를 적고 `components/service.ts`의 목록에 더한다. 머리줄과 아래 탭이 그 주소에서 바뀐다.
- 화면 글은 모두 해요체다. 규칙은 `.claude/skills/ux-writing/SKILL.md`에 있다.
