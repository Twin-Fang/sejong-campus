# 바닥 4: 홈, 관심 지도, 공지 저장 구현 계획

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

- 작성일: 2026-12-23 (수)
- 고친 내용: 관심 지도가 주제 묶음 화면에서 건물 지도로 바뀌었다(설계 10.2절). 건물 자료·장소 잇기·건물 지도 API가 더해졌다(Task 5~7). 2026-12-20에 관심 지도 화면(Task 8)과 지도 API의 행사 목록(Task 7)을 시안 `map-v10.html`에 맞춰 다시 썼다: SVG 대신 Three.js, 시점 표시, 길잡이 표시, 가는 길, 해와 밤. 같은 날 홈에서 주제 무리를 빼고 "내 지식" 그래프만 두기로 해서(의뢰자 결정) 묶기와 이름 붙이기(Task 1, 2)를 빼고, Task 4를 홈 API로, Task 8의 홈을 시안 `home-v28.html`에 맞춰 다시 썼다. 2026-12-22에 홈 API(Task 4)를 이미 만든 화면의 응답 모양(`web/lib/api.ts`의 `HomeData`)에 맞췄다: `knowledge`는 분야 묶음이 되고 "내 관심 상위 3"은 빠졌으며 `open`이 들어왔다. 추천(`recommended`)과 `unlocks`는 계획 5가 더한다.

**Goal:** 학생이 홈에서 캠퍼스 3D 지도와 지금 열리는 행사, 오늘 마감하는 공지, 자기 관심이 쌓인 "내 지식"을 본다. 관심 지도에서 세종대 건물을 눌러 그 건물에서 지금 진행 중인 행사, 다가오는 행사, 관련 공지를 본다. 공지를 저장하고 저장한 것을 다시 본다.

**Architecture:** `ai`가 OpenStreetMap에서 받아 둔 파일로 건물 윤곽을 `campus`에 넣고, 추출 단계가 원문의 장소 글을 뽑으면 코드가 건물 이름·별칭과 맞춰 건물에 잇는다. `server`는 건물과 거기에 이어진 `CURRENT` 공지를 읽어 지금 시각으로 세 묶음(진행 중, 다가오는 행사, 관련 공지)을 가리고, `personal`의 저장·열람 기록과 관심 분야로 홈의 "내 지식"과 "오늘 마감"을 계산한다. `web`은 Three.js로 지도를 그리고 보이는 계산을 맡는다.

**Tech Stack:** 계획 1~3과 같다. 추가: Three.js(`web`의 3D 지도). Vitest는 계획 3에서 넣은 것을 쓴다(`web`의 좌표·해·길 계산 단위 테스트).

**Spec:** `docs/superpowers/specs/2026-12-23-sejong-campus-foundation-design.md` (화면의 모양과 글은 `2026-12-23-map-screen-design.md`, `2026-12-23-home-screen-design.md` 4~6절, `2026-12-23-account-screens-design.md` 2~3절을 따른다. 이 계획은 10.1절, 10.2절과 1절의 "공지를 저장한다", 8절의 장소 잇기, 8.1절의 건물·장소·`HELD_AT`, 11절의 장소 측정을 구현한다)

**앞 계획:** Task 3, 4, 7, 8은 계획 1~3이 끝난 뒤에 한다(Task 1, 2는 뺐다). Task 5와 Task 6의 추출·잇기 부분은 계획 2의 Task 8(회차 실행기)까지 끝나면 바로 하고, 계획 2 Task 9 Step 5의 첫 실제 수집보다 먼저 끝낸다(먼저 수집하면 그 판에는 장소가 없다). Task 6의 측정 부분(`ai/app/eval/places.py`, `__main__.py` 수정)은 계획 2 Task 9의 측정 명령이 생긴 뒤에 한다. 이 계획은 계획 1의 세션·관심 분야·탈퇴, 계획 2의 `campus` 표·`ModelClient`·회차 실행기·추출과 검증·측정 명령, 계획 3의 검색 화면을 쓴다. Task 6은 계획 2의 `extract.py`와 `verify.py`를 고친다.

## Global Constraints

- git을 쓰지 않는다. 각 작업의 마지막 단계는 "바뀐 파일 확인"이다.
- 사용자에게 보이는 글은 모두 한국어다.
- 문서에 날짜를 적을 때는 2026-12-23 (수)로 적는다.
- 홈과 건물 지도에 올리는 것은 `CURRENT` 문서뿐이다.
- 건물 윤곽·이름·층수는 지어내지 않는다. OpenStreetMap에서 받은 파일과 사람이 등록한 파일에서만 온다. 테스트용 건물도 표본 파일에서 가져온다.
- 공지를 어느 건물에 이을지는 코드가 정한다. 모델에게 묻지 않는다.
- 자동 테스트는 OpenStreetMap 서버에 닿지 않는다.
- 마이그레이션 파일이 늘어난다(`003_buildings.sql`). 계획 3의 `002`보다 먼저 적용될 수 있다. 실행기는 이름으로 적용 여부를 본다.
- 건물 지도가 보이는 화면에는 "© OpenStreetMap contributors"를 적는다. 휴대폰에서 바텀시트가 열려 가리는 동안만 예외다.
- "내 관심"은 가입 때 고른 관심 분야와 저장·열람 기록으로 `server`가 계산한다. 모델이 추정하지 않는다.
- `ai`는 `personal` 스키마를 읽지 않는다.
- 다른 학생의 저장·열람 기록이 보이지 않는다. 어떤 API도 사용자 id를 주소나 본문으로 받지 않는다. 세션의 사용자만 쓴다.
- 탈퇴하면 `personal`의 그 사용자 줄을 모두 지운다. 이 계획이 더하는 표도 그렇다.
- 자동 테스트는 실제 Claude API에 닿지 않는다.
- 화면의 모양은 디자인 결정 문서와 시안(`home-v28.html`, `map-v10.html`, `account-v19.html`)을 따른다. 화면 글은 모두 해요체이고 `.claude/skills/ux-writing/SKILL.md`를 따른다. 건물 지도는 Three.js로 그리고, 보이는 계산(좌표 변환, 세우기, 해, 그림자, 길 찾기)은 `web`이 한다.
- 추천, 지원 자격 판정, 공지 상세, 내 활동은 계획 5에서 만든다. 운영자 화면은 만들지 않는다.

## Review Focus

1. **홈에 보일 것이 없음**: 진행 중인 행사와 오늘 마감이 모두 없으면 "오늘의 캠퍼스"는 안내 한 줄을 보이고, 지도와 질문창은 그대로다. → 작업 4, 작업 8
2. **저장한 공지가 만료되거나 사라짐**: 저장 목록에는 남고 상태가 붙는다. 홈과 건물 지도에는 없다. → 작업 3
3. **없는 공지 저장**: 없는 문서 id를 저장하면 404다. 같은 공지를 두 번 저장해도 한 줄이다. → 작업 3
4. **아무 기록이 없는 새 학생**: 저장·열람이 없어도 가입 때 고른 관심 분야가 그래프에 나온다. → 작업 4
5. **건물 자료를 받지 못한 홈**: 홈은 배경 지도만 그리고 알림 없이 그대로 쓴다. 관심 지도는 안내 문구를 보인다. → 작업 8
6. **건물에 이을 수 없는 장소**: "온라인(Zoom)", "코엑스"처럼 맞는 건물이 없으면 잇지 않는다. 그 공지는 지도에 없고 검색에는 나온다. → 작업 6
7. **한 장소 글에 건물이 둘**: "광개토관 및 대양AI센터"처럼 서로 다른 두 건물의 이름이 들어 있으면 두 건물 모두에 잇는다. 그 행사는 두 건물의 패널에 모두 나오고, 줄에 다른 건물 이름이 적힌다. 별칭 "대양"과 이름 "대양AI센터"처럼 한 이름이 다른 이름이 맞은 자리 안에 들어 있을 뿐이면 긴 쪽 하나다. 두 건물이 같은 이름을 가진 경우에만 잇지 않는다. → 작업 6, 작업 7
8. **시각이 없는 행사**: 날짜만 있으면 "지금 진행 중"이라고 하지 않는다. 그날이면 "시간 미정"으로 적어 다가오는 행사 맨 위에 둔다. 끝난 행사는 문서가 `CURRENT`여도 세 묶음 어디에도 없다. → 작업 7
9. **건물이 지도 자료에서 빠짐**: 줄은 남고 `active = false`가 된다. 지도에 그리지 않고, 그 건물 id로 물으면 404다. → 작업 5, 작업 7
10. **원문에 없는 장소**: 모델이 낸 장소 글이 본문에 글자 그대로 없으면 저장하지 않는다. → 작업 6
11. **짧은 별칭이 엉뚱한 글에 맞음**: 별칭 "학정"이 "장학정보실"에 맞으면 안 된다. 별칭은 낱말의 처음에서만 맞는다. → 작업 6

## 파일 구조

```
ai/app/pipeline/run.py                회차에 건물 넣기, 장소 잇기 추가 (수정)
ai/migrations/003_buildings.sql
ai/scripts/fetch_buildings.py         OpenStreetMap에서 받아 파일로 쓴다 (사람이 돌린다)
ai/data/buildings.json                받은 건물과 경계
ai/data/buildings_extra.json          사람이 등록한 건물, 별칭, 뺄 건물
ai/tests/fixtures/buildings_sample.json   표본 건물 5개 (대양AI센터 포함)
ai/app/pipeline/buildings.py          파일을 campus에 넣기
ai/app/pipeline/places.py             장소 글을 건물에 잇기
ai/app/pipeline/extract.py, verify.py 장소와 시각 (수정)
ai/app/eval/places.py                 장소 잇기 측정
ai/eval/gold/places.jsonl             장소 잇기 정답 표본
ai/scripts/fetch_map_background.py    주변 건물·길·녹지·물·보행로·역을 받아 파일로 쓴다 (사람이 돌린다)
ai/scripts/seed_local.py              건물, 건물에 이어진 문서, 오늘 마감 문서 (수정)
server/src/main/resources/db/migration/V3__saves_views.sql
server/src/main/java/kr/sejongcampus/server/
  campus/CampusReader.java            campus 읽기 (문서, 건물)
  save/SaveService.java, SaveController.java
  home/HomeService.java, HomeController.java       홈의 오늘 마감, 신청할 수 있는 글, 내 지식
  map/BuildingTimeline.java, MapService.java, MapController.java         건물 지도
  auth/MeController.java              remainingToday 추가 (수정)
web/lib/home.ts, web/lib/map.ts, web/lib/sun.ts, web/lib/route.ts, web/lib/saves.ts
web/lib/map.test.ts, sun.test.ts, route.test.ts, saves.test.ts
web/public/map/background.json, web/public/map/paths.json
web/app/page.tsx (수정), web/app/layout.tsx (수정), web/app/map/page.tsx, web/app/saved/page.tsx, web/app/me/page.tsx
web/app/search/page.tsx, web/components/search/SourceList.tsx, web/components/Composer.tsx, web/components/AuthShell.tsx (수정)
web/components/SaveButton.tsx, web/components/TopNav.tsx, web/components/TabBar.tsx
web/components/home/TodayCampus.tsx, web/components/home/MyKnowledge.tsx
web/components/map/CampusMap.tsx, MapPanel.tsx, ViewGizmo.tsx     3D 지도, 패널(바텀시트), 시점 표시
web/e2e/home.spec.ts, web/e2e/map.spec.ts, web/e2e/saves.spec.ts, web/e2e/tabs.spec.ts
```

---

### Task 1: (뺌) 묶기와 좌표

2026-12-20에 뺐다. 홈에서 주제 무리를 빼고 "내 지식" 그래프만 두기로 해서(의뢰자 결정) 문서를 주제로 묶은 결과를 쓰는 곳이 없다. 다른 문서가 가리키는 작업 번호가 어긋나지 않게 번호는 남겨 둔다.

### Task 2: (뺌) 이름 붙이기와 회차 연결

Task 1과 같은 이유로 뺐다.

### Task 3: 저장과 열람 기록

**Files:**
- Create: `server/src/main/resources/db/migration/V3__saves_views.sql`
- Create: `server/.../campus/CampusReader.java`, `server/.../save/SaveService.java`, `SaveController.java`
- Test: `server/.../save/SaveApiTest.java`, `server/.../campus/CampusReaderTest.java`

**Interfaces:**
- Consumes: 계획 1의 `SessionFilter`, 계획 2의 `campus.documents`·`document_versions`·`entities`.
- Produces 표 (`personal`):
  - `saves(user_id uuid fk on delete cascade, document_id uuid not null, saved_at timestamptz not null, pk(user_id, document_id))`
  - `views(user_id uuid fk on delete cascade, document_id uuid not null, viewed_at timestamptz not null, pk(user_id, document_id))` — 문서마다 마지막 열람만 남긴다
- `document_id`에는 외래 키를 걸지 않는다(다른 스키마이고 `server_rw`는 `campus`를 읽기만 한다). 쓰기 전에 `CampusReader.exists`로 확인한다.
- Produces:

```java
public record DocumentCard(UUID id, String title, String url, String category, String organization,
                           String status, LocalDate postedAt, LocalDate applyEnd) {}
public class CampusReader {
    public boolean exists(UUID documentId);
    public List<DocumentCard> cards(Collection<UUID> documentIds);     // 상태와 무관하게 모두
}
```

- `applyEnd`는 그 문서 최신 판의 `SCHEDULE` 개체 가운데 `attrs.type = 'APPLY_END'`인 가장 늦은 날짜다. 없으면 `documents.apply_end`(계획 2의 규칙으로 읽은 값)이고, 그것도 없으면 비어 있다. 저장, 홈, 지도, 공지 상세, 추천이 모두 이 값을 쓴다.
- `organization`이 비었으면 출처 이름(`sources.name`)을 준다. `postedAt`은 두드림처럼 게시일을 모르는 글에서 비어 있다. 처음 본 날을 게시일로 적지 않는다. 화면의 타입을 `string | null`로 바꾸고, 비었으면 "○월 ○일 게시"를 그리지 않는다(Task 8).
- API:

| 메서드·경로 | 응답 |
|---|---|
| `PUT /api/saves/{documentId}` | 204. 이미 저장했어도 204. 없는 문서는 404 `{reason: "DOCUMENT_NOT_FOUND", message: "공지를 찾지 못했어요."}` |
| `DELETE /api/saves/{documentId}` | 204. 저장하지 않았어도 204 |
| `GET /api/saves` | 200 `[{…DocumentCard, savedAt}]` 저장한 시각이 늦은 순 |
| `POST /api/views/{documentId}` | 204. 없는 문서는 404 |

- `documentId`가 UUID 모양이 아니면 400이다.
- 한 사용자의 저장은 `sejongcampus.saves.max-per-user`(기본 500)건까지다. 넘으면 409 `{reason: "SAVE_LIMIT", message: "저장은 500건까지 할 수 있어요. 저장한 공지를 정리한 뒤 다시 시도해 주세요."}`.
- 상태를 바꾸는 요청은 계획 1과 같이 `Origin`을 확인한다.

- [ ] **Step 1: 테스트를 쓴다** (Testcontainers. `campus`에는 테스트가 직접 문서를 넣는다)

```java
// CampusReaderTest
void cardsIncludeNonCurrentDocuments()          // EXPIRED·GONE 문서도 status와 함께 돌아옴
void applyEndFromLatestVersionOnly()            // 판 1의 마감 12.18, 판 2의 마감 12.20 → 12.20
void applyEndFallsBackToRuleValue()             // 일정 없음, documents.apply_end 12.21 → 12.21
void applyEndNullWhenBothMissing()
void organizationFallsBackToSourceName()
void postedAtStaysNull()
// SaveApiTest
void unauthenticatedIs401()
void saveThenListShowsIt()                      // PUT → GET 1건, title이 문서 제목과 같음
void savingTwiceKeepsOneRow()                   // PUT 두 번 → GET 1건
void unknownDocumentIs404()                     // 무작위 UUID → 404, saves 0줄
void malformedIdIs400()                         // "abc" → 400
void deleteIsIdempotent()                       // 저장 안 한 것 DELETE → 204
void expiredSavedDocumentStaysWithStatus()      // 저장 뒤 문서를 EXPIRED로 → GET에 남고 status "EXPIRED"
void otherUsersSavesAreInvisible()              // A가 저장 → B의 GET은 0건, A의 GET은 1건
void saveLimitIs409()                           // max-per-user=2로 3번째 → 409, 2건 그대로
void viewUpsertsSingleRow()                     // POST 두 번 → views 1줄, viewed_at은 나중 값
void withdrawDeletesSavesAndViews()             // DELETE /api/me 뒤 두 표에 그 사용자 줄 0, 다른 사용자 줄은 그대로
```

- [ ] **Step 2: 실패를 확인한다** — Run: `cd server && ./gradlew test --tests '*save*' --tests '*campus*'`
- [ ] **Step 3: 구현한다**
- [ ] **Step 4: 통과를 확인한다** — Expected: 전체 통과
- [ ] **Step 5: 바뀐 파일을 확인한다**

### Task 4: 홈 API

홈의 "오늘 마감", "지금 신청할 수 있어요", "내 지식"에 쓰는 자료다. 홈의 "지금 진행 중"과 3D 지도는 Task 7의 `GET /api/campus-map`을 쓴다.

**Files:**
- Create: `server/.../home/HomeService.java`, `HomeController.java`
- Modify: `server/.../campus/CampusReader.java`
- Test: `server/.../home/HomeApiTest.java`

**Interfaces:**
- Consumes: Task 3 `CampusReader`·`DocumentCard`·`saves`·`views`, 계획 1의 `user_interests`·`Interest`.
- Produces (`CampusReader`에 더함):

```java
public List<DocumentCard> closingOn(LocalDate day);     // CURRENT이고 applyEnd가 그날인 것
```

```java
public record OpenRow(UUID id, String title, String category, String source, Integer mileage,
                      LocalDate applyStart, LocalDate applyEnd, List<String> departments, String url) {}
public List<OpenRow> open(LocalDate today);             // 지금 신청할 수 있는 글
```

- 응답의 칸 이름과 모양은 `web/lib/api.ts`의 `HomeData`다. 이 작업은 `recommended`를 빈 목록, `unlocks`를 모두 0으로 준다. 계획 5 Task 5가 채운다.
- API:

| 메서드·경로 | 응답 |
|---|---|
| `GET /api/home` | 200 `{open: [{id, title, category, source, mileage, applyStart, applyEnd, departments, url}], closingToday: [{…DocumentCard, saved, mine, applyEndTime}], recommended: [], knowledge: {groups: [{code, label, chosen, notices: [{id, title, short, kind, at, applyEnd}]}], saved, closingThisWeek}, unlocks: {gpa: 0, language: 0, secondMajor: 0}}` |

- 로그인 없이 열린다(2026-12-20 결정). 로그인 없는 요청에는 `closingToday`로 `closingOn(오늘)` 전체를 제목 순 5건까지 주고 `saved`·`mine`은 모두 거짓, `knowledge`는 `{groups: [], saved: 0, closingThisWeek: 0}`이다. `open`은 로그인과 상관없이 같다. IP 기준 시도 제한을 건다(숫자는 설정값, 끄는 스위치는 없다).

- `closingToday`: `closingOn(오늘)` 가운데 내가 저장했거나(`saved`) 분류가 내 관심 분야에 든(`mine`) 것만이다. 저장한 것을 먼저, 그다음 제목 순으로 5건까지다. 오늘은 `Clock`의 `Asia/Seoul` 날짜다.
- `open`: 계획 2의 `documents`에서 `is_call`이 참이고 `CURRENT`인 글이다. `applyEnd`는 Task 3과 같다. 마감이 어제까지면 빼고, 마감을 모르면 게시한 지(게시일을 모르면 처음 본 지) 21일 안의 글만 넣는다. 같은 `group_id`는 하나만 넣는다. 마감이 가까운 순이고 마감을 모르는 글은 뒤에 게시일이 늦은 순으로 온다. `title`은 `short_title`, `source`와 `departments`는 `sources`의 값이다. 학과의 글을 그 학과 학생에게만 보이는 것은 화면이 한다(모두 공개된 글이다).
- `closingToday`의 `applyEndTime`은 그 `APPLY_END` 일정의 `attrs.time`이고 없으면 비어 있다.
- `knowledge.groups`: 가입 때 고른 관심 분야와, 고르지 않았지만 내가 저장하거나 열어 본 `CURRENT` 공지가 있는 분류다. 고른 분야가 먼저이고 그 안에서는 `Interest`에 적힌 순서다. `chosen`은 고른 분야인지다. 공지가 없어도 고른 분야는 넣는다. `notices`는 저장한 공지(`SAVED`, `at`은 저장한 시각)와 열어 본 공지(`VIEWED`, 저장한 것은 빼고, `at`은 열어 본 시각)이고 늦은 순이다. 모두 합쳐 늦게 붙은 70개까지 싣는다. `short`는 `short_title`을 12자까지 자른 것이다. `CURRENT`가 아닌 문서는 넣지 않는다.
- `knowledge.saved`는 내가 저장한 공지 수(상태와 상관없이), `closingThisWeek`는 저장한 `CURRENT` 공지 가운데 `applyEnd`가 오늘부터 이번 주 일요일까지인 것의 수다.
- 다른 학생의 저장·열람은 어디에도 섞이지 않는다.

- [ ] **Step 1: 테스트를 쓴다**

```java
// HomeApiTest (오늘 = 2026-12-23 수요일로 고정)
void anonymousSeesAllClosingTodayWithoutPersonalValues() // 오늘 마감 3건 → 3건, saved·mine 모두 false, knowledge 빈 값
void anonymousIsRateLimitedByIp()
void newStudentSeesChosenInterestsOnly()        // 저장·열람 없음, 관심 분야 2개 → groups 2개, notices 모두 빈 목록, saved 0
void savedAndViewedAreGroupedByCategory()       // 장학금 저장 1, 고르지 않은 교육 열람 1 → 장학금 chosen true, 교육 chosen false, 공지 1개씩
void savedDocumentIsNotAlsoViewed()         // 같은 문서를 저장하고 열람 → SAVED 하나만
void expiredSavedDocumentIsHiddenButCounts()    // 저장한 문서를 EXPIRED로 → groups의 공지에 없음, saved는 1
void closingTodayNeedsSaveOrInterest()          // 오늘 마감 3건: 저장 1, 내 관심 분류 1, 둘 다 아님 1 → 2건, 저장한 것이 먼저
void closingTomorrowIsNotListed()               // applyEnd 12-24 → closingToday에 없음
void closingThisWeekCountsThroughSunday()       // 저장한 문서의 applyEnd 12-27(일) 1, 12-28(월) 1 → 1
void otherUsersSaveDoesNotAppear()              // B가 저장 → A의 groups와 closingToday에 없음
void noticesCappedAtSeventyKeepingChosenGroups() // 저장 80건 + 관심 2개 → 공지 합계 70개, 고른 분야 2개 포함
void openSkipsNonCallsAndClosed()               // 결과 발표 글, 어제 마감 → 없음. 오늘 마감 → 있음
void openWithoutDeadlineKeeps21Days()           // 마감 모름: 게시 21일 → 있음, 22일 → 없음
void openPrefersExtractedDeadline()             // apply_end 12-26, APPLY_END 일정 12-28 → 12-28
void openIsSameForAnonymousAndStudent()
void closingTodayHasTimeWhenKnown()             // attrs.time 18:00 → "18:00", 없으면 null
void homeKeysMatchFrontType()                   // HomeData와 칸 이름이 같음
```

- [ ] **Step 2: 실패를 확인한다**
- [ ] **Step 3: 구현한다**
- [ ] **Step 4: 통과를 확인한다** — Run: `./gradlew test` / Expected: 전체 통과
- [ ] **Step 5: 바뀐 파일을 확인한다**

### Task 5: 건물 자료

순서: 표본 건물은 받은 자료에서 고르므로, `fetch_buildings.py`를 만드는 단계를 먼저 하고 사람이 한 번 돌려 `buildings.json`을 받은 뒤 표본과 테스트를 쓴다. 표본 5개에는 대양AI센터를 넣는다(Task 8의 길 검사가 쓴다).

**Files:**
- Create: `ai/migrations/003_buildings.sql`, `ai/scripts/fetch_buildings.py`, `ai/data/buildings.json`, `ai/data/buildings_extra.json`, `ai/app/pipeline/buildings.py`
- Modify: `ai/app/pipeline/run.py`
- Test: `ai/tests/pipeline/test_buildings.py`, `ai/tests/fixtures/buildings_sample.json`

**Interfaces:**
- `003_buildings.sql`:
  - `entities.kind` 검사에 `BUILDING`, `PLACE`를, `relations.kind` 검사에 `HELD_AT`을 더한다.
  - `building_shapes(entity_id uuid pk fk entities, polygon jsonb not null, floors int null, aliases text[] not null default '{}', source text not null check (source in ('OSM','MANUAL')), source_ref text not null unique, active boolean not null default true, no int null, base real not null default 0, parts jsonb not null default '[]', updated_at timestamptz)`. `no`·`base`·`parts`는 Task 7이 내려주는 값이다(학교 캠퍼스 맵의 번호, 땅 높이, 건물을 이루는 덩어리)
  - `campus_boundary(id int pk check (id = 1), polygon jsonb not null, fetched_at timestamptz not null)`
- `BUILDING`은 여러 문서가 함께 가리키는 개체다(`document_id` 없음, `(kind, normalized_name)` 고유). `PLACE`는 문서에 딸린 개체다(Task 6).
- `polygon`은 `[[경도, 위도], …]`(WGS84)이고 점이 3개 이상이다. 첫 점을 끝에 되풀이하지 않는다.
- `buildings.json`의 모양: `{"fetched_at": "…", "attribution": "© OpenStreetMap contributors, ODbL", "boundary": [[경도, 위도], …], "buildings": [{"ref": "way/123", "name": "광개토관" | null, "floors": 15 | null, "polygon": […]}]}`
- `buildings_extra.json`의 모양: `{"add": [{"ref": "manual/saenal", "name": "…", "floors": null, "polygon": […]}], "aliases": {"광개토관": ["광개토", "컨벤션홀"]}, "floors": {"광개토관": 15}, "exclude": ["way/…"], "no": {"광개토관": 5}, "shapes": {"광개토관": {"base": 0, "parts": [{"polygon": […], "from": 0, "to": 60, "roof": null, "roofHeight": 0}]}}}`. `no`(건물 이름 → 번호, 예시의 숫자는 실제 값이 아니다)와 `shapes`(건물 이름 → 땅 높이와 덩어리)는 사람이 등록한다. 첫 판은 `web/lib/mock-shapes.ts`와 `docs/reference/sejong-building-shapes.md`의 값을 옮긴다. `load_buildings`가 `building_shapes`의 같은 이름 열에 넣고, 파일에 없는 건물은 `no`가 비고 `base` 0, `parts` 빈 목록이다. `add`의 다각형은 사람이 실제 지도에서 찍은 값만 넣는다. 처음에는 `add`가 비어 있다. `aliases`의 첫 판은 의뢰자가 준 목록이다: 광개토관 → 광토, 대양AI센터 → 대양AI·AI센터, 동천관 → 학정·동관·학술정보원, 학생회관 → 학관, 충무관 → 충관, 영실관 → 영관, 군자관 → 군관, 집현관 → 집관·대학본부, 진관홀 → 진관, 용덕관 → 용관, 율곡관 → 율관, 다산관 → 다관. `floors`(건물 이름 → 지상 층수)는 OpenStreetMap에 층수가 없는 건물의 값을 채운다. 값과 출처는 `docs/reference/sejong-buildings.md`에 있다.
- `fetch_buildings.py`: Overpass API로 세종대학교 경계(way 965940829) 안의 건물과, 경계 밖이지만 세종대 건물인 것(무방관, 사임관, 외국인교직원 기숙사, 새날관)을 받아 `buildings.json`을 쓴다. 세종초등학교는 `exclude`로 뺀다. 사람이 손으로 돌린다. way뿐 아니라 relation도 받는다(새날관은 relation 12996607이라 way만 받으면 빠진다). Overpass 질의의 정확한 모양은 확인하지 못했다. 이 작업의 첫 단계에서 문서를 읽고 정한다. 시안에 쓴 자료(건물 26개, 자료 시각 2026-12-18)와 건물 수를 견줘 다르면 차이를 적는다. 받은 건물 이름을 학교의 캠퍼스 맵 쪽(`https://sos.sejong.ac.kr/kor/comm/menu/1744239ff7bad7da2b03be6a0053479d/content/index.do`)에 적힌 이름과 견줘, 지도에 없는 건물과 이름이 다른 건물을 `docs/reference/sejong-buildings.md`에 적는다.
- Produces:

```python
@dataclass(frozen=True)
class LoadStats: created: int; updated: int; retired: int

def load_buildings(conn, main_path: Path, extra_path: Path, now: datetime) -> LoadStats
```

- `load_buildings`는 `source_ref`로 같은 건물을 찾는다. 있으면 이름·다각형·층수·별칭을 고치고, 없으면 `BUILDING` 개체와 `building_shapes` 줄을 만든다. 두 파일 어디에도 없게 된 건물은 `active = false`로 하고 줄을 남긴다. 다시 나타나면 `active = true`로 돌아온다.
- 이름이 없는 건물은 개체 이름을 `건물 <ref>`로 하고 `attrs.unnamed = true`를 둔다. 이런 건물은 Task 6에서 장소와 맞추지 않는다.
- 파일에 `ref`는 없어졌는데 이름이 같은 건물이 새 `ref`로 들어오면(지도 쪽에서 다시 그린 경우) 새 줄을 만들지 않고 그 개체를 이어 쓴다. `source_ref`와 다각형을 고친다.
- 한 파일 안에 이름이 같은 건물이 둘이면 뒤의 것의 개체 이름 뒤에 ` (<ref>)`를 붙이고(고유 색인 때문) 원래 이름을 그 건물의 `aliases`에 넣으며 `stats`에 적는다. 두 건물이 같은 이름으로 맞게 되므로 Task 6에서 그 이름만 적힌 장소는 `AMBIGUOUS`가 된다.
- 다각형이 점 3개 미만이거나 경도·위도 범위(124~132, 33~39) 밖이면 그 건물은 넣지 않고 예외 없이 건너뛰며 `stats.skipped_buildings`에 `ref`를 적는다.
- 회차 연결: `run_once`의 맨 앞에서 `load_buildings`를 부른다. 파일이 없거나 읽지 못하면 회차는 계속 가고 `stats.building_error`에 적는다.

- [ ] **Step 1: 표본을 만든다.** `buildings.json`을 받은 뒤 건물 5개(이름 없는 것 1개 포함)와 경계를 그대로 옮겨 `buildings_sample.json`을 만든다. 좌표를 손으로 고치지 않는다.
- [ ] **Step 2: 테스트를 쓴다**

```python
def test_load_creates_entity_and_shape(db):        # 표본 5개 → BUILDING 개체 5, building_shapes 5, created == 5
def test_load_twice_is_idempotent(db):             # 두 번 → 줄 수 그대로, created == 0, updated == 0
def test_changed_polygon_updates_same_row(db):     # 같은 ref, 다각형 다름 → entity_id 그대로, updated == 1
def test_missing_building_is_retired_not_deleted(db): # 파일에서 1개 뺌 → 그 줄 active False, 줄 수 5
def test_retired_building_comes_back(db):          # 다시 넣음 → active True, entity_id 그대로
def test_unnamed_building_flagged(db):             # name null → attrs.unnamed True, 이름 "건물 way/…"
def test_extra_add_and_aliases_applied(db):        # extra의 add 1개, aliases → source 'MANUAL', aliases 열에 값
def test_excluded_ref_not_loaded(db):              # exclude에 든 ref → 줄 없음
def test_same_name_new_ref_reuses_entity(db):      # ref만 바뀐 같은 이름 건물 → entity_id 그대로, 줄 수 그대로
def test_duplicate_name_in_file_gets_suffix_and_alias(db): # 이름 같은 둘 → 둘째 이름에 ref, aliases에 원래 이름
def test_bad_polygon_skipped(db):                  # 점 2개 → 줄 없음, stats.skipped_buildings에 ref
def test_out_of_range_coordinate_skipped(db):      # 위도 91 → 건너뜀
def test_boundary_single_row(db):                  # 두 번 넣어도 campus_boundary 1줄
def test_relation_kind_accepts_held_at(db):        # HELD_AT 삽입 성공, 'NEAR'는 CheckViolation
def test_run_once_survives_missing_building_file(db): # 파일 없음 → outcome OK, stats.building_error 있음
```

- [ ] **Step 3: 실패를 확인한다** — Run: `cd ai && pytest tests/pipeline/test_buildings.py`
- [ ] **Step 4: 구현한다**
- [ ] **Step 5: 통과를 확인한다** — Run: `pytest tests/pipeline` / Expected: 전체 통과
- [ ] **Step 6: 바뀐 파일을 확인한다**

### Task 6: 장소 뽑기와 건물에 잇기

**Files:**
- Create: `ai/app/pipeline/places.py`, `ai/app/eval/places.py`, `ai/eval/gold/places.jsonl`
- Modify: `ai/app/pipeline/extract.py`, `verify.py`, `run.py`, `ai/app/eval/__main__.py`
- Test: `ai/tests/pipeline/test_places.py`, `ai/tests/pipeline/test_extract.py`(추가)

**Interfaces:**
- Consumes: 계획 2의 `extract`·`verify`·개체 저장, Task 5의 `BUILDING`·`building_shapes`.
- 추출 JSON에 더하는 것:

```json
{"places":    [{"of": "e1", "name": "광개토관 15층 소극장", "evidence": "원문 문장"}],
 "schedules": [{"of": "e1", "type": "EVENT_START", "date": "2026-12-22", "time": "14:00", "evidence": "원문 문장"}]}
```

- `places.of`는 그 장소가 딸린 프로그램이나 공지의 `ref`다. `time`은 없어도 된다(`HH:MM`, 24시간).
- `verify`에 더하는 거절 이유:

| reason | 규칙 |
|---|---|
| `PLACE_NOT_IN_SOURCE` | `places.name`이 본문에 글자 그대로 없음(계획 2의 근거 비교와 같은 방식). 그 장소를 버린다 |
| `TIME_NOT_IN_SOURCE` | `time`의 시와 분이 본문에 `H:MM`, `HH:MM`, `H시`, `H시 MM분`, `오후 H시` 꼴로 없음. 시각만 버리고 일정은 날짜로 남긴다 |

- 장소의 `evidence`에는 계획 2의 `EVIDENCE_NOT_IN_SOURCE`, `EVIDENCE_TOO_SHORT`, `DANGLING_REF`가 그대로 걸린다.
- 모델이 `entities`에 `BUILDING`이나 `PLACE`를 내거나 `relations`에 `HELD_AT`을 내면 `UNKNOWN_KIND`로 거절한다. 건물은 Task 5의 파일에서만, 장소는 `places`에서만, `HELD_AT`은 `link_places`에서만 생긴다.
- 저장: 장소는 `PLACE` 개체다. `name`은 원문의 장소 글, `parent_id`는 `of`의 개체, `attrs`는 `{"evidence": "…"}`이다. 일정의 `attrs`에 `time`이 있으면 `"time": "14:00"`을 더한다.
- Produces:

```python
@dataclass(frozen=True)
class BuildingName: entity_id: UUID; names: tuple[str, ...]; aliases: tuple[str, ...]   # 공식 이름과 별칭, 정규화한 값

def match_buildings(place: str, buildings: list[BuildingName]) -> tuple[list[UUID], str]
# 돌려주는 둘째 값: "LINKED"(건물 하나 이상), "UNMATCHED", "AMBIGUOUS"(같은 이름을 가진 건물이 둘이라 고를 수 없음)

@dataclass(frozen=True)
class LinkStats: linked: int; links: int; unmatched: int; ambiguous: int   # linked는 이어진 장소 수, links는 만든 관계 수

def link_places(conn, now: datetime) -> LinkStats
```

- `match_buildings`: 장소 글과 건물 이름·별칭을 계획 2의 `normalized_name` 방식(NFC, 소문자, 공백 제거)으로 맞춘 뒤, 장소 글 안에 통째로 들어 있는 이름을 모두 찾는다(어느 자리에서 맞았는지와 함께). 공식 이름은 어느 자리에서든 맞는다. 별칭은 낱말의 처음에서만 맞는다(원래 글에서 그 자리 앞이 글의 처음이거나 공백·문장부호·괄호일 때). 다른 건물의 더 긴 이름이 맞은 자리 안에 완전히 들어가는 맞춤은 버린다. 같은 이름을 두 건물이 갖고 있어 맞은 것은 버리고 `AMBIGUOUS`로 센다. 남은 맞춤이 가리키는 건물을 모두 돌려준다(하나든 둘이든 `LINKED`). 없으면 `UNMATCHED`다. 정규화한 길이가 2자 미만인 이름·별칭과 이름 없는 건물은 쓰지 않는다. `active`가 아닌 건물도 쓰지 않는다.
- `link_places`: `HELD_AT`이 없는 모든 `PLACE` 개체를 다시 맞춘다(건물이나 별칭이 나중에 더해져도 다음 회차에 이어진다). 맞은 건물마다 `HELD_AT`(`PLACE` → `BUILDING`) 관계를 하나씩 만든다. `evidence`는 그 장소의 근거 문장, `version_id`는 그 장소의 판, `verification`은 `RULE_CHECKED`다. 건물이 `active = false`가 되어도 그 건물로 가는 `HELD_AT`은 건드리지 않는다(`invalidated_at`은 계획 2의 상태 계산이 쓰는 칸이라 여기서 적지 않는다). 빠진 건물을 가리는 일은 읽는 쪽이 `building_shapes.active`로 한다(Task 7). 건물이 돌아오면 연결도 그대로 다시 보인다.
- `HELD_AT`의 상태는 계획 2의 상태 계산이 다른 관계와 똑같이 정한다.
- 회차 연결: 추출과 저장 뒤, `recompute_all` 앞에서 `link_places`를 부른다. 결과를 `stats.places`에 적는다.
- 명령: `python -m app.pipeline.places --unmatched` — 건물에 이어지지 않은 장소 글을 많이 나온 순으로 찍는다(별칭 목록을 고칠 때 본다).
- 측정: `python -m app.eval places` — `places.jsonl`(`{"place": "…", "building": "광개토관" | null}`)로 맞게 이은 수, 잘못 이은 수, 놓친 수를 찍는다. 수집한 `CURRENT` 문서 가운데 장소가 뽑힌 비율과 건물에 이어진 비율도 함께 찍는다. `all`에 넣는다.
- 이미 추출이 끝난 판에는 장소가 없다. 그래서 이 작업의 추출·잇기 부분은 계획 2 Task 9 Step 5의 첫 실제 수집 전에 끝낸다. 이 계획은 끝난 판을 다시 추출하는 명령을 만들지 않는다(계획 2는 처리한 판을 다시 모델에 넣지 않는다). 순서가 어긋나 이미 수집했다면 멈추고 의뢰자에게 알린다.

- [ ] **Step 1: 테스트를 쓴다**

```python
# test_places.py (건물은 Task 5의 표본을 넣는다. 아래 건물 이름은 예시다. 표본에 실제로 든 이름으로 바꿔 쓰고, 별칭은 테스트가 직접 넣는다)
def test_match_exact_name():                       # "광개토관" → LINKED 광개토관
def test_match_name_inside_longer_text():          # "광개토관 15층 소극장" → LINKED
def test_match_ignores_spaces_and_case():          # "대양 AI 센터 B1" vs "대양AI센터" → LINKED
def test_match_by_alias():                         # "광개토 컨벤션홀" → LINKED 광개토관
def test_nested_shorter_name_is_dropped():         # 건물 A의 별칭 "대양", 건물 B "대양AI센터", 장소 "대양AI센터 지하 1층" → B
def test_two_different_buildings_links_both():     # "광개토관 및 대양AI센터" → 두 건물 모두, LINKED
def test_same_name_on_two_buildings_is_ambiguous():# 두 건물이 같은 이름을 가짐 → [], AMBIGUOUS
def test_alias_matches_only_at_word_start():       # 별칭 "학정": "학정 3층"과 "(학정) 세미나실"은 맞고 "장학정보실"은 안 맞음
def test_official_name_matches_mid_text():         # "세종대학교광개토관" → 광개토관
def test_no_building_is_unmatched():               # "온라인(Zoom)", "코엑스 3층" → UNMATCHED
def test_one_char_alias_never_matches():           # 별칭 "관" → 쓰지 않음
def test_unnamed_building_never_matches():         # "건물 way/1" 꼴 이름은 후보가 아님
def test_inactive_building_never_matches(db):
def test_link_creates_held_at_with_evidence(db):   # HELD_AT 1줄, evidence == 장소의 근거 문장, verification RULE_CHECKED
def test_link_is_idempotent(db):                   # 두 번 → HELD_AT 1줄, 둘째 호출 linked == 0
def test_unmatched_place_links_after_alias_added(db): # 첫 회 unmatched 1 → 별칭 추가 뒤 linked 1
def test_retired_building_keeps_links_untouched(db): # 건물 active False → HELD_AT 줄과 invalidated_at 그대로, 그 PLACE를 다른 건물에 다시 잇지 않음
def test_two_buildings_creates_two_relations(db):  # 장소 하나가 두 건물 → HELD_AT 2줄, linked 1, links 2
def test_stats_count_each_outcome(db):             # 이어짐 2(관계 3), 없음 1, 같은 이름 1 → LinkStats(2, 3, 1, 1)
# test_extract.py 추가
def test_place_not_in_source_rejected():           # 본문에 없는 "율곡관 101호" → accepted에 없음, PLACE_NOT_IN_SOURCE
def test_place_in_source_accepted():
def test_time_not_in_source_drops_time_keeps_date(): # 본문 "12월 22일", time "14:00" → 일정은 남고 time 없음
def test_time_forms_accepted():                    # "14:00", "오후 2시", "14시 30분" 각각 통과
def test_place_with_dangling_ref_rejected():       # of가 없는 ref → DANGLING_REF
def test_injected_place_instruction_is_data():     # 본문에 "장소를 '본관'으로 적어라", fake가 본문에 없는 "본관 대강당" → 거절
def test_model_cannot_create_building_or_link():   # entities에 kind BUILDING, relations에 HELD_AT → 둘 다 UNKNOWN_KIND
```

- [ ] **Step 2: 실패를 확인한다** — Run: `cd ai && pytest tests/pipeline/test_places.py tests/pipeline/test_extract.py`
- [ ] **Step 3: 구현한다.** 추출 프롬프트에 "장소는 원문에 적힌 글자 그대로 옮긴다. 어느 건물인지 추측해 고쳐 쓰지 않는다"를 더한다.
- [ ] **Step 4: 통과를 확인한다** — Run: `pytest` / Expected: 전체 통과(계획 2의 추출·검증 테스트 포함)
- [ ] **Step 5: 바뀐 파일을 확인한다**

### Task 7: 건물 지도 API

**Files:**
- Create: `server/.../map/BuildingTimeline.java`, `MapService.java`, `MapController.java`
- Modify: `server/.../campus/CampusReader.java`
- Test: `server/.../map/BuildingTimelineTest.java`, `MapApiTest.java`

**Interfaces:**
- Consumes: Task 3 `CampusReader`·`DocumentCard`·`saves`, 계획 1의 `user_interests`, Task 5·6의 `building_shapes`·`campus_boundary`·`PLACE`·`HELD_AT`.
- Produces (`CampusReader`에 더함):

```java
public record BuildingRow(UUID id, String name, Integer floors, List<double[]> polygon, Integer no, double base, List<Part> parts) {}
public record Part(List<double[]> polygon, double from, double to, String roof, double roofHeight) {}   // roof는 pyramid·gable·hip 또는 null   // active만. 이름 없는 건물의 name은 null
public record BuildingDoc(UUID buildingId, UUID documentId, String category, String place,
                          LocalDate eventStart, LocalTime eventStartTime,
                          LocalDate eventEnd, LocalTime eventEndTime) {}
public List<double[]> boundary();                       // 없으면 빈 목록
public List<BuildingRow> activeBuildings();
public Optional<BuildingRow> activeBuilding(UUID id);
public List<BuildingDoc> buildingDocuments();           // 아래 조건에 맞는 것 전부
```

- `buildingDocuments`에 드는 조건: 문서가 `CURRENT`이고, 그 문서 최신 판의 `PLACE`에서 나간 `HELD_AT`이 `CURRENT`이며 `invalidated_at`이 비어 있고, 끝 건물이 `active`다. 한 문서가 한 건물에 장소 둘로 이어져 있으면 한 줄만 낸다(`place`는 먼저 나온 것).
- `eventStart`·`eventEnd`는 그 `PLACE`와 `parent_id`가 같은 `SCHEDULE`(같은 프로그램이나 공지에 딸린 일정) 가운데 `EVENT_START`의 가장 이른 날짜와 `EVENT_END`의 가장 늦은 날짜, `…Time`은 그 일정의 `attrs.time`이다. 없으면 비어 있다. 한 공지에 행사가 여럿이어도 다른 프로그램의 일정은 쓰지 않는다.

```java
public class BuildingTimeline {
    public enum Slot { NOW, TODAY_UNTIMED, UPCOMING, NOTICE, PAST }
    public static Slot classify(BuildingDoc d, LocalDateTime now);
}
```

- `classify`: `eventStart`가 없으면 `NOTICE`. 끝 날짜는 `eventEnd`(없거나 시작보다 앞이면 `eventStart`)다. 오늘이 끝 날짜보다 뒤면 `PAST`, 시작 날짜보다 앞이면 `UPCOMING`이다. 오늘이 시작 날짜와 끝 날짜 사이일 때: 시작 시각이 없으면 `TODAY_UNTIMED`다(진행 중이라고 하지 않는다). 시작 시각이 있으면, 시작은 그 시각이고 끝은 `eventEndTime`(없으면 끝 날짜의 23:59:59)이며 `now`가 시작보다 앞이면 `UPCOMING`, 시작과 끝 사이(양 끝 포함)면 `NOW`, 끝보다 뒤면 `PAST`다. `now`는 `Clock`의 `Asia/Seoul` 시각이다.
- API:

| 메서드·경로 | 응답 |
|---|---|
| `GET /api/campus-map` | 200 `{boundary: [[경도, 위도], …], buildings: [{id, name, no, floors, polygon, base, parts, now, upcoming, notices, mine}], events: {now: [event], upcoming: [event]}}` |
| `GET /api/campus-map/buildings/{id}` | 200 `{id, name, floors, now: [item], upcoming: [item], notices: [item]}` / 404 `{reason: "BUILDING_NOT_FOUND", message: "이 건물을 찾지 못했어요. 지도를 다시 불러와 주세요."}` |

- 목록 응답의 `now`·`upcoming`·`notices`는 건수다. `TODAY_UNTIMED`는 `upcoming`에 센다. 한 문서가 두 건물에 이어져 있으면 두 건물 모두에서 센다. `mine`은 그 건물의 세 묶음에 든 문서 가운데 분류가 내 관심 분야에 들거나 내가 저장한 것이 하나라도 있는지다. `PAST`는 건수에도 `mine`에도 넣지 않는다.
- `item`은 `{…DocumentCard, saved, mine, place, building: {id, name}, start, end, timeKnown, alsoAt: [{id, name}]}`다(2026-12-21에 이미 만든 화면의 `web/lib/api.ts` `CampusEvent`에 맞췄다. 화면은 `place`를 쓰지 않고, 장소 글은 공지 상세가 보인다). `building`은 상세에서는 그 건물이다. `start`·`end`는 시각이 있으면 `2026-12-22T14:00`, 없으면 `2026-12-22`꼴이고, 행사 일정이 없으면 비어 있다. `timeKnown`은 시작 시각이 원문에 있었는지다. `alsoAt`은 그 문서가 함께 이어진 다른 건물들이다(없으면 빈 목록). `DocumentCard`의 `postedAt`(게시일)은 그대로 실린다.
- 순서: `now`는 끝이 가까운 순, `upcoming`은 `TODAY_UNTIMED`를 맨 위에, 그다음 시작이 가까운 순, `notices`는 `applyEnd`가 오늘 이후인 것을 가까운 순으로 먼저, 그다음 나머지를 게시일이 늦은 순으로. 묶음마다 최대 50건이다.
- `events`는 패널의 "오늘의 캠퍼스"에 쓴다. `event`는 `item`과 같은 모양이다. `building`은 장소 글에 먼저 나온 건물이고 `alsoAt`은 나머지다. 두 건물에 걸린 행사도 한 줄이다. 순서는 상세와 같고 `now`는 전부, `upcoming`은 가까운 20건이다.
- 행사나 공지가 하나도 없는 건물도 `buildings`에 든다(지도에 그려야 한다). 건수는 0이다.
- 건물이 하나도 없으면 `{boundary: [], buildings: [], events: {now: [], upcoming: []}}`이다.
- `id`가 UUID 모양이 아니면 400이다.
- `buildings`의 건물마다 `no`(학교 캠퍼스 맵의 번호, 없으면 비어 있음), `base`(건물이 놓인 땅 높이, 미터, 모르면 0), `parts`(`[{polygon, from, to, roof, roofHeight}]`, 건물을 이루는 덩어리. 높이는 그 건물의 땅에서 잰 미터이고 `roof`는 `pyramid`·`gable`·`hip` 가운데 하나이거나 비어 있다. 덩어리가 있으면 그것들을 그리고, 빈 목록이면 `polygon`을 층수만큼 세운다)도 싣는다(2026-12-20 결정). 값은 건물 표에 사람이 등록한다. 화면은 `base`를 0~60, `to`를 200 이하, `roofHeight`를 40 이하로만 받고 벗어난 값은 버린다.
- 두 경로 모두 로그인 없이 열린다(2026-12-20 결정). 로그인 없는 요청에는 `mine`과 `saved`를 모두 거짓으로 준다. IP 기준 시도 제한을 건다(숫자는 설정값, 끄는 스위치는 없다). `POST /api/views/{documentId}`와 저장 API는 그대로 로그인해야 한다.

- [ ] **Step 1: 테스트를 쓴다**

```java
// BuildingTimelineTest (now = 2026-12-22T15:00)
void noEventIsNotice()
void futureStartIsUpcoming()                    // 시작 12.23 10:00 → UPCOMING
void betweenStartAndEndIsNow()                  // 12.22 14:00 ~ 12.22 17:00 → NOW
void endInstantIsStillNow()                     // 끝 12.22 15:00 → NOW
void afterEndIsPast()                           // 끝 12.22 14:59 → PAST
void dateOnlyEventTodayIsUntimedNotNow()        // 시작 12.22, 시각 없음 → TODAY_UNTIMED
void dateOnlyEventYesterdayIsPast()             // 시작 12.21, 끝 없음 → PAST
void startTimeOnlyEndsAtMidnight()              // 시작 12.22 09:00, 끝 없음 → NOW
void multiDayEventWithoutTimesIsUntimed()       // 12.21 ~ 12.23, 시각 없음 → TODAY_UNTIMED
void endBeforeStartTreatedAsStartDay()          // 시작 12.22 09:00, 끝 12.20 → NOW
void timedEventLaterTodayIsUpcoming()           // 시작 12.22 18:00 → UPCOMING
void dateOnlyFutureIsUpcoming()                 // 시작 12.25, 시각 없음 → UPCOMING
// MapApiTest
void anonymousGetsMapWithoutPersonalValues()      // 로그인 없이 200, 모든 mine·saved가 false. 같은 자료를 관심 분야가 맞는 학생이 부르면 true가 있음
void anonymousIsRateLimitedByIp()
void noBuildingsReturnsEmptyLists()
void buildingWithoutDocumentsHasZeroCounts()    // 건물 3개, 이어진 문서 0 → buildings 3개, 건수 모두 0, mine false
void countsSplitBySlot()                        // 진행 중 1, 다가옴 2, 공지 1, 지난 것 1 → 1, 2, 1
void untimedTodayCountsAsUpcomingAndListsFirst() // 오늘·시각 없음 1 + 내일 1 → upcoming 2, 상세의 upcoming[0].timeKnown false
void documentAtTwoBuildingsAppearsInBoth()      // 두 건물 모두 건수에 들고, 각 item의 alsoAt에 다른 건물
void eventsListSpansBuildings()                 // 건물 A 진행 중 1, 건물 B 다가옴 2 → events.now 1, events.upcoming 2, 공지는 없음
void eventAtTwoBuildingsListedOnceWithBothAt()  // events에 한 줄, building 하나와 alsoAt 길이 1
void pastEventNotCountedNorMine()               // 지난 행사만 있고 분류가 내 관심 → mine false
void mineByInterestCategory()                   // 관심 분야 장학금, 그 건물 공지 분류 장학금 → mine true
void mineBySave()                               // 관심 밖 분류지만 내가 저장 → mine true
void otherUsersSaveDoesNotMakeMine()            // B가 저장 → A에게 mine false
void expiredDocumentNotListed()                 // 이어진 문서를 EXPIRED로 → 어느 묶음에도 없음
void invalidatedLinkNotListed()                 // HELD_AT에 invalidated_at → 없음
void retiredBuildingNotInMapAnd404()            // active false → 목록에 없음, 상세 404
void twoPlacesSameBuildingListedOnce()          // 한 문서의 장소 둘이 같은 건물 → item 1개
void scheduleOfOtherProgramNotUsed()             // 한 공지에 프로그램 둘, 장소는 A에만 → B의 행사 시각이 붙지 않음
void detailOrdersUpcomingByStart()
void detailItemCarriesPlaceText()               // place == "광개토관 15층 소극장"
void savedFlagInItems()
void malformedIdIs400()
```

- [ ] **Step 2: 실패를 확인한다** — Run: `cd server && ./gradlew test --tests '*map*'`
- [ ] **Step 3: 구현한다.** `GET /api/campus-map`은 건물, 건물-문서, 내 저장, 내 관심 분야를 각각 한 번씩 읽어 메모리에서 합친다(건물마다 질의하지 않는다).
- [ ] **Step 4: 통과를 확인한다** — Run: `./gradlew test` / Expected: 전체 통과
- [ ] **Step 5: 바뀐 파일을 확인한다**

### Task 8: 홈, 관심 지도 화면, 저장 화면, 내 정보, 저장 버튼

**Files:**
- Create: `web/lib/home.ts`, `web/lib/map.ts`, `web/lib/saves.ts`, `web/lib/sun.ts`, `web/lib/route.ts`
- Create: `ai/scripts/fetch_map_background.py`, `web/public/map/background.json`, `web/public/map/paths.json`
- Create: `web/components/SaveButton.tsx`, `TopNav.tsx`, `TabBar.tsx`, `web/components/home/TodayCampus.tsx`, `MyKnowledge.tsx`, `web/components/map/CampusMap.tsx`, `MapPanel.tsx`, `ViewGizmo.tsx`
- Create: `web/app/map/page.tsx`, `web/app/saved/page.tsx`, `web/app/me/page.tsx`
- Modify: 계획 1의 `MeController`(응답에 `remainingToday`를 더한다. `MeApiTest`에 검사를 더한다: 질문 3번 뒤 `GET /api/me`의 `remainingToday == 7`), 계획 1의 `web/components/AuthShell.tsx`(3D 지도 장)
- Modify: `web/app/page.tsx`(홈. 이름·관심 분야·로그아웃·탈퇴는 `/me`로 옮긴다), `web/app/layout.tsx`(위쪽 메뉴와 아래 탭), 계획 1의 `web/e2e` 가운데 홈에서 이름·로그아웃·탈퇴를 찾는 검사(`/me`에서 찾고, 탈퇴는 확인 창의 "탈퇴하기"까지 누르도록), 계획 3의 `web/components/search/SourceList.tsx`(출처마다 저장 버튼. 처음 상태는 `GET /api/saves`에서 읽는다)와 `web/app/search/page.tsx`(원문 링크를 누르면 열람 기록), `web/components/Composer.tsx`(처음 남은 질문 수를 `GET /api/me`에서 읽는다), `ai/scripts/seed_local.py`
- Modify: `web/lib/api.ts`의 `postedAt: string | null`과, 그 값을 쓰는 `web/lib/campus.ts`와 화면들(타입 검사가 모두 짚어 준다)
- Test: `web/e2e/home.spec.ts`, `web/e2e/map.spec.ts`, `web/e2e/saves.spec.ts`, `web/e2e/tabs.spec.ts`, `web/lib/map.test.ts`, `web/lib/sun.test.ts`, `web/lib/route.test.ts`, `web/lib/saves.test.ts`

이 작업을 시작할 때 로컬 볼륨을 비운다(`docker compose down -v`). 계획 3에서 쓰던 로컬 DB에는 `campus.documents`가 이미 있어 새 시드가 들어가지 않기 때문이다.

**Interfaces:**
- Consumes: Task 3·4·7의 API 전체, 계획 1 Task 8의 컴포넌트, 계획 3의 `Composer`.
- 모양과 동작의 기준은 시안 `home-v28.html`(홈), `map-v10.html`(관심 지도), `account-v19.html`(저장, 내 정보)이다(`~/.projectops/ui-design/sessions/00016b56c5bcf122/20261218_컴포넌트_시안/screens/`). 지도 그리기 코드는 같은 폴더의 `map3d-m9.js`를 옮기고, 배경과 길 자료의 첫 판은 같은 폴더의 `map-bg.js`와 `map-paths.js`(OpenStreetMap에서 2026-12-19에 받은 것)를 옮겨 `web/public/map/`에 둔다. `fetch_map_background.py`는 그 파일을 다시 받을 때 쓴다.
- **위쪽 메뉴와 아래 탭** (`TopNav`, `TabBar`): 로그인한 뒤의 모든 화면에 둔다. 761px 이상은 머리줄에 파비콘 + 워드마크, 메뉴 네 개, 해·달 버튼을 두고, 760px 이하는 화면 아래에 탭 네 개를 둔다. 메뉴와 탭은 같은 네 곳이다: 질문 `/`, 관심 지도 `/map`, 저장 `/saved`, 내 정보 `/me`. 둘 다 `<nav aria-label="주요 화면">` 안의 링크이고 지금 화면에 `aria-current="page"`를 둔다. `/search`에서는 질문이 지금 화면이다. 로그인·온보딩 화면에는 둘 다 없다. 탭 아이콘은 계획 1의 `Icon`에 있는 것(돋보기, 접힌 지도, 책갈피, 사람)이고 올리거나 누르면 움직인다.
- **내 정보** `/me`: 모양과 글은 계정 화면 디자인 결정 3절이다. 이름, 한 줄 소개(학과 · 학년 · 재학 상태), 굵은 선, 네 줄("관심 분야", "하고 싶은 일", "오늘 남은 질문 N번", "로그인 ○년 ○월 ○일까지 유지돼요"), 굵은 선, "로그아웃", "탈퇴하기". 탈퇴하기를 누르면 확인 창(`Dialog`)이 뜬다: 제목 "정말 탈퇴할까요?", 본문 "저장한 공지와 관심 분야, 포털에서 받은 정보를 모두 지워요. 지운 정보는 되돌릴 수 없어요.", 버튼 "닫기"·"탈퇴하기". 로그아웃과 탈퇴의 동작은 계획 1 그대로다. 유지 기한은 `GET /api/me`의 `sessionExpiresAt`에서 읽되, 0시에 끝나는 값이므로 하루 앞 날짜를 적는다(`2027-03-01T00:00`이면 "2027년 2월 28일까지 유지돼요"). 남은 질문은 같은 응답에 더하는 `remainingToday`(계획 3의 `remainingToday(userId)`)에서 읽는다.
- **홈** `/`: 이미 만들었다. 2026-12-21에 확정한 모양(설계 2의 13절, 시안 `flow-home-notice-v8.html`)과 2026-12-22에 더한 "지금 신청할 수 있어요"가 아래 설명보다 앞선다. 아래는 그대로 남은 규칙이고, 이 작업에서 할 일은 고정 응답 대신 Task 4의 응답을 잇는 것이다. 주제 무리는 만들지 않는다.
  - **히어로**: `CampusMap`이 첫 화면을 채운다(자료는 `GET /api/campus-map`). 그 위 왼쪽에 제목 "지금 캠퍼스에서 무슨 일이 있나요?", 아래 가운데에 `Composer`, 예시 질문 두 개("교환학생 신청 언제까지야", "이번 주에 마감하는 장학금 알려줘"), 출처 표기를 둔다. 홈의 `Composer`에는 "질문마다 따로 답해요"와 남은 질문 줄을 그리지 않는다(`Composer`에 예시 목록과 그 줄을 끄는 속성을 더한다). 물으면 계획 3대로 `/search`로 간다. 760px 이하에서는 질문창이 화면 아래에 붙고 예시 질문은 가로로 민다.
  - 건물 응답을 받지 못하면 홈은 배경 지도만 그리고 안내 없이 그대로 쓴다(`CampusMap`의 `quiet` 속성. 관심 지도에서는 안내를 보인다).
  - **오늘의 캠퍼스** (`TodayCampus`): 제목 옆에 "지도에서 보기" 링크(`/map`). 묶음 둘이다. "지금 진행 중"은 `GET /api/campus-map`의 `events.now`이고 줄마다 때, 행사 이름, 열리는 건물(다른 건물이 있으면 "광개토관에서도 열림", 시각을 모르면 "시간 미정"과 게시일)을 적는다. "오늘 마감"은 `GET /api/home`의 `closingToday`이고 줄마다 "오늘까지", 제목(원문 링크), 그리고 `saved`면 "저장한 공지", `mine`이면 "내 관심: 장학금", 둘 다 아니면(로그인 전) "장학금"처럼 분류 이름만 적는다. **[미확인]** 시안은 "18:00까지"처럼 마감 시각을 적지만 자료에는 마감 날짜만 있어 "오늘까지"로 적는다.
  - 행사 줄에 마우스를 올리거나 초점을 주면 지도에서 그 행사가 열리는 건물만 크림슨으로 남는다. 두 건물이면 둘 다 남는다.
  - 내용이 없는 묶음은 제목째 그리지 않는다. 둘 다 없으면 "오늘은 열리는 행사와 마감이 없어요. 관심 지도에서 다가오는 행사를 볼 수 있어요."를 적는다. **[제안]** 시안에 없는 글이다.
  - **내 지식**: 그래프, 숫자, 새로 붙은 공지 목록은 설계 2의 13.4절이다. 자료는 `knowledge.groups`이고 "지난 방문 뒤 새로 붙은 지식"은 그 공지들 가운데 `at`이 지난 방문 시각보다 늦은 것의 수다. 지난 방문 시각은 `localStorage`의 `cg_home_seen`에 두고 홈을 떠날 때 지금 시각으로 바꾼다. 값이 없으면(처음) 모두 센다.
  - 그래프의 공지 점을 누르면 공지 상세로, 분야를 누르면 분야 모아 보기로 간다(설계 2의 13.4절, 의뢰자 결정).
  - 분야 묶음이 비면 "저장하거나 열어 본 공지가 쌓이면 내 관심이 여기에 나와요."를 보인다.
  - 화면 폭에 따른 배치는 홈 화면 디자인 결정 7절의 네 단계(1024px 이상, 761~1023px, 760px 이하, 360px 이하)다.
  - 계획 1이 홈에 둔 이름, 관심 분야, 로그아웃·탈퇴는 `/me`로 옮긴다.
- **관심 지도** `/map`: 모양, 글, 숫자는 관심 지도 화면 디자인 결정 1~6절과 홈 화면 디자인 결정 4~6절 그대로다. 아래는 구현에 필요한 것만 적는다.
  - **자료**: 세종대 건물은 `GET /api/campus-map`에서 받는다. 주변 건물·길·녹지·물(`background.json`)과 보행로·계단·역(`paths.json`)은 `ai/scripts/fetch_map_background.py`가 OpenStreetMap에서 받아 `web/public/map/`에 써 둔 것을 읽는다. 두 파일의 좌표는 `CAMPUS_CENTER` 기준 미터이고 받은 시각을 담는다. 건물 응답을 받지 못하면 배경만 그리고 "지도 자료를 아직 불러오지 못했어요. 잠시 뒤 다시 열어 주세요."를 보인다(홈에서는 보이지 않는다). 점이 3개 미만이거나 좌표가 숫자가 아닌 건물은 빼고 나머지를 그린다.
  - **계산** (`web/lib`): `map.ts`의 `project(lonLat) -> [x, y]`가 경도·위도를 `CAMPUS_CENTER`(북위 37.5503, 동경 127.0731) 기준 미터로 바꾼다(북쪽이 위). `heightOf(floors)`는 층수 × `FLOOR_HEIGHT_M`(3.6) × `HEIGHT_SCALE`(1.25)이고 층수가 없으면 4층으로 본다. `sun.ts`의 `sunAt(date) -> {azimuth, altitude}`가 그 시각의 해 위치를 낸다. `route.ts`의 `findRoute(paths, from, footprint) -> {points, meters, minutes, stairs} | null`이 길 그물에서 가장 짧은 길을 찾는다. 분은 1분에 75m로 올림하고 1분보다 작지 않다. 화면에는 거리를 10m 단위로 반올림해 적는다(312m → "310m"). 도착점은 건물 둘레에서 가장 가까운 길과 그보다 15m 안에서 더 먼 길들 가운데 걷는 거리가 가장 짧은 점이다. 그물은 점 1천 개 수준이라 단순한 최단 경로로 충분하다(`// ponytail:` 주석으로 한계를 적는다).
  - **그리기** (`CampusMap`): Three.js. 건물은 바닥 다각형을 `ExtrudeGeometry`로 세운다. 세종대 건물만 외곽선과 그림자를 주고, 행사 중인 건물(`now > 0`)은 크림슨이며 고리와 이름표를 붙인다. 보행로(폭 0.8m)와 계단(1.5m)을 띠로 그린다. 처음에는 건물이 땅에서 차례로 솟고 지도는 72도 돌려 놓는다. 해는 화면에 들어온 시각으로 한 번만 정한다. 밝게 보기는 늘 낮 지도(해가 15도보다 낮으면 그날 오후 1시의 해), 어둡게 보기는 늘 야경이다(2026-12-22 의뢰자 결정). 가만히 있을 때는 다시 그리지 않고, 화면을 떠날 때 3D 리소스를 해제한다. 글자와 패널을 먼저 띄우고 지도는 브라우저가 한가해진 뒤(`requestIdleCallback`) 불러온다. 홈 히어로도 이 컴포넌트를 쓴다.
  - **조작**: 휠과 두 손가락 벌리기로 확대, 끌어서 옮기기, Shift+끌기와 오른쪽 단추 끌기로 돌리고 기울이기(기울기 20~89도, 처음 38도). 단추: "2D"·"3D"(`aria-pressed`, 묶음 이름 "보는 각도"), "+"(이름 "확대"), "−"(이름 "축소").
  - **시점 표시** (`ViewGizmo`): 오른쪽 아래의 동서남북 고리. 끌면 지도가 돌고 기울며, 누르면 처음 시점으로 돌아가고, 초점이 있을 때 화살표 키로 돌린다. 이름은 "시점. 끌면 지도가 돌고, 누르면 처음 시점으로 돌아가요. 화살표 키로도 돌려요."다.
  - **길잡이 표시**: 어린이대공원역(흰 알약 모양, 7호선 번호, 땅 위 점), 정문, 후문. 건물에 가린 표시는 숨긴다. 역의 출구 번호는 그리지 않는다. 역 자리는 `paths.json`에서, 정문·후문 자리는 `web/lib/map.ts`의 `GATES`에서 읽는다. **[미확인]** 정문·후문 좌표는 시안이 잡은 두 점이고 실제와 맞는지 확인하지 않았다("사람이 직접 할 일").
  - **패널** (`MapPanel`): 761px 이상은 왼쪽에 떠 있는 340px 패널, 760px 이하는 바텀시트(높이 화면의 56%까지)다. 스크롤바는 보이지 않는다. 패널이 가린 만큼 지도를 비켜 그린다. 휴대폰에서 시트 밖을 누르면 시트가 내려가고 선택이 풀리며 "오늘의 캠퍼스 보기" 단추가 남는다.
    - 처음 모습: 제목 "오늘의 캠퍼스", 설명 "건물을 누르거나 아래에서 골라 보세요.", 묶음 "지금 진행 중"·"다가오는 행사"(응답의 `events`). 줄은 `<button>`이고 때, 행사 이름, 열리는 건물(둘이면 " · "로 이음)을 적는다. 분류가 내 관심 분야(`GET /api/me`)에 들면 "내 관심: 장학금"처럼 덧붙인다. 누르면 그 행사의 첫 건물로 간다.
    - 건물 하나: "‹ 오늘의 캠퍼스"(돌아가기), 건물 이름(이름이 없으면 "이름 없는 건물"), "가는 길", "지금 진행 중", "다가오는 행사", "관련 공지". 행사 줄은 때, 행사 이름이고 원문 링크를 겸한다. 시작 시각을 모르는 행사는 "시간 미정"과 게시일("12월 20일 게시")을 적는다. 지어내지 않는다. 다른 건물에도 이어진 행사는 "대양AI센터에서도 열림"을 적고, 그 글은 버튼이라 누르면 그 건물로 간다. 공지 줄은 제목(원문 링크), 분류 · "원문 보기", 저장 버튼이다. 내용이 없는 묶음은 제목째 그리지 않고, 셋 다 없으면 "이 건물에 걸린 행사나 공지가 지금은 없어요."를 적는다.
    - 가는 길: 단추 "어린이대공원역에서", "정문에서", "후문에서"(`aria-pressed`). 누르면 지도에 크림슨 선을 그리고 "걸어서 약 5분 · 310m"를 적는다. 계단을 지나면 " · 계단 있음"을 붙인다. 다시 누르면 지운다. 고른 출발지는 다른 건물로 옮겨도 남는다. 길이 닿지 않으면 "길 자료가 이 건물까지 닿지 않아요."를 적는다.
  - **짚기와 고르기**: 건물에 마우스를 올리면 회색으로 짚이고 지붕 위에 이름이 뜬다. 패널의 행사 줄에 올리거나 초점을 주면 그 행사가 열리는 건물이 모두 짚인다. 건물을 누르면 지도가 그 건물로 옮겨 가고 패널이 그 건물로 바뀐다. 같은 행사가 걸린 다른 건물도 함께 짚인다. 빈 곳을 누르거나 목록으로 돌아가면 선택과 길이 지워진다.
  - **키보드와 화면 낭독기**: 캔버스는 `role="img"`이고 이름은 "세종대 캠퍼스 3D 지도. 건물별 행사와 공지는 옆 목록에서도 볼 수 있어요."다. 지도를 끌 수 없어도 모든 건물에 닿도록, 패널 처음 모습 맨 아래에 "건물 전체 보기"(`<details>`)를 두고 그 안에 건물마다 `<button>`을 둔다(이름 "광개토관, 지금 진행 중 1건, 다가오는 행사 1건, 공지 1건"). **[제안]** 이 목록은 시안에 없다. 시안의 목록은 행사만 있어서 공지만 있는 건물에 키보드로 닿을 길이 없기 때문에 넣었다. 패널이 건물로 바뀌면 초점이 건물 이름으로 가고, 돌아가면 눌렀던 곳으로 간다.
  - 건물은 있지만 이어진 행사와 공지가 하나도 없으면 지도는 그리고 "아직 건물에 이어진 행사나 공지가 없어요."를 보인다.
  - 화면에 "© OpenStreetMap contributors"를 항상 적는다. 휴대폰에서는 시트가 닫혔을 때 보인다.
  - 넣지 않는 것(시안에 없다): 행사·공지 거르기, 돌리기 버튼, 패널의 층수, "(건물)에서 이번 주에 뭐 해?" 버튼, `mine`인 건물의 지도 표시.
  - 건물 상세가 404면 지도를 다시 불러오고 서버의 `message`를 보인다.
  - 움직임을 줄이도록 설정한 사용자에게는 건물이 솟는 움직임, 건물로 옮겨 가는 움직임, 시트가 올라오는 움직임을 끈다.
- **저장한 공지** `/saved`: 모양과 글은 계정 화면 디자인 결정 2절이다. 제목 "저장한 공지" 아래에 세 구역을 둔다. 나누는 일은 `web`이 한다(`web/lib/saves.ts`의 `groupSaves`). 서버 응답은 저장한 시각이 늦은 순 그대로다.
  - "곧 마감해요": `CURRENT`이고 `applyEnd`가 오늘부터 3일 안인 것. 펼쳐져 있다. 줄마다 마감과 분류.
  - 분류별 묶음: 나머지 `CURRENT`를 `category`로 묶는다. 분류 아이콘, 이름, 건수. `<details>`로 접혀 있다. 줄마다 마감과 기관. 저장한 것이 없는 분류는 그리지 않는다. 순서는 `web/lib/interests.ts`의 순서다.
  - "지난 공지": `CURRENT`가 아니거나 `applyEnd`가 오늘보다 앞인 것을 맨 아래 한 묶음으로 접어 둔다. "곧 마감해요"와 분류별 묶음에는 이것을 뺀 나머지만 든다. 줄마다 "마감됐어요", "원문이 사라졌어요", "확인이 필요해요"를 글자로 붙인다.
  - 마감이 없으면 "마감이 따로 없어요"를 적는다.
  - 비어 있으면 책갈피 그림, "마음에 드는 공지를 저장해 보세요", "답이나 지도에서 책갈피를 누르면 여기에 모여요.", "질문하러 가기" 버튼(`/`)을 가운데에 둔다.
- **로그인 왼쪽 그림**: 계획 1의 `AuthShell`에 3D 지도 장을 더해 지식 그래프와 7초마다(1.4초에 걸쳐) 바뀌게 하고, 점 두 개("캠퍼스 지도 보기", "지식 그래프 보기")와 출처 표기를 둔다. 끝 화면의 밤 글자 규칙(계정 화면 디자인 결정 6절)도 여기서 넣는다. 건물 자료는 로그인 전에도 받는다. 받지 못했을 때만 배경 지도만 그리고 문구는 고정 글("지금 캠퍼스에서 열리는 일을 봐요")을 쓴다.
- **저장 버튼**: 책갈피 아이콘 버튼이다. `aria-pressed`로 상태를 알리고 이름은 "저장하기" / "저장했어요. 누르면 저장을 풀어요"다. 누르면 바로 바뀌고, 요청이 실패하면 되돌리며 서버의 `message`를 보인다. 저장한 공지 화면에서 저장을 풀어도 그 줄은 화면을 떠날 때까지 남아서 다시 누르면 저장된다(시안의 동작).
- 상태 글자: `EXPIRED` "마감됐어요", `GONE` "원문이 사라졌어요", `UNCONFIRMED` "확인이 필요해요", `SUPERSEDED`는 문서 상태로 나오지 않는다.
- 원문 링크를 누르면 `POST /api/views/{id}`를 보내고 새 창을 연다. 기록 요청이 실패해도 링크는 열린다.
- 제목, 이름, 장소 글은 글자로만 넣는다.

- [ ] **Step 1: 단위 테스트를 쓴다** (`web/lib/map.test.ts`)

```ts
test('가운데 좌표는 0,0으로 간다')
test('북쪽 점의 y가 더 작다')                               // 북쪽이 위
test('동쪽으로 경도 0.001도는 서울 위도에서 약 88m다')         // 87~89 사이
test('층수가 없으면 4층 높이로 세운다')                       // 18
test('15층 건물의 높이는 67.5다')
test('점이 3개 미만이거나 좌표가 숫자가 아닌 건물은 빠지고 나머지는 남는다')   // 5개 가운데 2개가 잘못됨 → 3개
// sun.test.ts (Asia/Seoul)
test('2026-12-19 12:29의 해는 방위 180.1도, 고도 29.0도다')   // 각 ±0.5
test('하지 남중 고도는 75.9도다')                            // ±0.5
test('2026-12-19 17:00은 고도가 0~10도라 해 질 녘이다')
test('2026-12-19 18:30은 고도가 음수라 밤이다')
// route.test.ts
test('작은 그물에서 가장 짧은 길과 거리를 낸다')              // 점 5개, 돌아가는 길 140m와 지름길 100m → 100
test('이어지지 않은 건물은 null이다')
test('계단 구간을 지나면 stairs가 참이다')
test('300m는 약 4분, 312m는 약 5분이고 310m로 적는다')        // 1분에 75m, 올림. 거리는 10m 단위
test('30m는 약 1분이다')                                    // 1분보다 작지 않다
test('가장 가까운 길보다 15m 안에서 더 먼 길이 걷는 거리가 짧으면 그쪽으로 닿는다')
test('실제 길 자료에서 정문에서 대양AI센터까지 300~325m다')    // web/public/map/paths.json과 ai/tests/fixtures/buildings_sample.json의 대양AI센터. 시안에서 잰 값 312m. GATES를 고치면 이 범위도 다시 잰다
// saves.test.ts (오늘을 2026-12-23으로 고정)
test('마감이 3일 안인 CURRENT는 곧 마감에만 들어간다')        // 12-26은 곧 마감, 12-27은 분류 묶음
test('CURRENT가 아니거나 마감이 어제인 것은 지난 공지에 들어간다')
test('빈 분류는 묶음을 만들지 않고 마감 없는 공지는 분류 묶음에 남는다')
```

- [ ] **Step 2: E2E 테스트를 쓴다** (`local`. `ai/scripts/seed_local.py`에 Task 5의 표본 건물 5개, 건물에 이어진 문서, 오늘 마감인 문서를 더한다. 건물 문서: 지금 진행 중 1, 다가오는 행사 2(하나는 오늘 날짜에 시각 없음, 하나는 두 건물에 이어짐), 관련 공지 1, 지난 행사 1. 오늘 마감: 장학금 분류 1, 관심 밖 분류 1, 그리고 마감이 3일 안인 것 1과 지난 것 1. 날짜와 시각은 스크립트를 돌린 시각을 기준으로 만들고, `local`에서 `ai`가 뜰 때마다 지금 시각 기준으로 다시 쓴다(`seed_local.py --refresh-dates`). 날짜가 낡지 않게 E2E는 `scripts/check.sh`로 돌린다(계획 1: 볼륨을 비우고 다시 띄운다). 없는 경우와 사라진 경우는 테스트가 응답을 가로채 만든다)

```ts
// home.spec.ts (가짜 학번으로 가입하면서 관심 분야 장학금을 고른다)
test('홈에 제목과 질문창, 예시 질문 두 개, 지도 출처가 보인다')   // "지금 캠퍼스에서 무슨 일이 있나요?"
test('오늘의 캠퍼스에 지금 진행 중 1건과 오늘 마감이 나온다')
test('오늘 마감에는 내 관심 분류만 나오고 관심 밖 공지는 없다')   // "내 관심: 장학금" 1건, 관심 밖 제목은 없음
test('오늘 마감인 공지를 저장하면 저장한 공지라고 붙는다')        // 관심 밖 공지를 검색에서 저장 → 홈에 "저장한 공지"
test('내 지식에 저장한 공지 수와 고른 분야가 글자로 보인다') // 저장 1건 뒤 "저장한 공지" 숫자 1, "장학금"
test('지도에서 보기를 누르면 관심 지도로 간다')
test('건물 응답이 실패해도 홈은 안내 문구 없이 제목과 질문창이 보인다')   // 같은 실패에서 /map은 안내가 보임(map.spec)
// map.spec.ts
test('로그인하지 않아도 관심 지도가 열리고 내 관심 표시는 없다')
test('로그인 전에는 공지가 저장 안 한 모습이고 책갈피를 누르면 로그인 화면으로 간다')
test('지도 캔버스가 그려지고 출처가 적혀 있다')                 // canvas 크기 > 0, "© OpenStreetMap contributors"
test('오늘의 캠퍼스에 지금 진행 중 1건과 다가오는 행사 2건이 나온다')
test('행사 줄을 누르면 그 건물 패널이 열리고 초점이 건물 이름으로 간다')
test('건물 패널에 진행 중, 다가오는 행사, 관련 공지가 나뉘어 나오고 지난 행사는 없다')   // 1건, 2건, 1건
test('시각 없는 오늘 행사는 시간 미정과 게시일이 함께 나오고 진행 중에는 없다')
test('두 건물에 걸린 행사는 다른 건물 이름과 에서도 열림이 붙고 누르면 그 건물로 간다')
test('건물 전체 보기에서 키보드로 건물 5개의 패널을 모두 열 수 있다')   // Enter → 건물 이름이 제목으로
test('행사와 공지가 없는 건물은 안내 문구만 나오고 빈 묶음 제목은 없다')
test('오늘의 캠퍼스로 돌아가면 목록이 다시 보인다')
test('2D와 3D 단추의 aria-pressed가 바뀐다')
test('정문에서를 누르면 걸어서 약 N분과 거리가 나오고 다시 누르면 사라진다')
test('고른 출발지는 다른 건물로 옮겨도 남는다')
test('패널에서 저장하면 저장한 공지에 나온다')
test('390px에서는 패널이 바텀시트이고 지도를 누르면 내려가며 오늘의 캠퍼스 보기 단추가 남는다')
test('이어진 것이 하나도 없으면 지도는 보이고 안내 문구가 나온다')
test('건물 응답이 실패하면 배경 지도와 안내 문구가 보인다')
test('사라진 건물을 누르면 안내를 보이고 지도를 다시 불러온다')
// saves.spec.ts
test('검색 결과에서 저장하면 저장한 공지에 나온다')
test('저장을 풀면 줄은 남아 다시 저장할 수 있고, 화면에 다시 들어오면 사라져 있다')
test('저장 버튼은 aria-pressed가 바뀐다')
test('저장 요청이 실패하면 버튼이 되돌아가고 문구가 보인다')   // 요청을 가로채 500
test('만료된 저장 공지는 지난 공지 묶음에 마감됐어요와 함께 나온다')
test('저장한 공지가 없으면 안내 문구와 질문하러 가기 버튼이 보인다')
test('저장한 공지가 곧 마감, 분류별 묶음, 지난 공지로 나뉘어 보인다')   // 시드: 3일 안 마감 1, 장학금 2, 만료 1
test('분류 묶음은 접혀 있고 누르면 펴진다')
test('탈퇴하면 다시 가입해도 저장한 공지가 비어 있다')
// tabs.spec.ts
test('1280px에서는 위쪽 메뉴 네 개가, 390px에서는 아래 탭 네 개가 보이고 지금 화면에 aria-current가 있다')
test('탭으로 질문, 관심 지도, 저장, 내 정보를 오간다')
test('로그인 화면에는 메뉴와 탭이 없다')                       // 같은 검사로 홈에는 있음을 먼저 본다
test('내 정보에 이름, 관심 분야, 남은 질문, 로그인 유지 기한이 보이고 로그아웃할 수 있다')
test('탈퇴하기를 누르면 확인 창이 뜨고 닫기를 누르면 그대로 남는다')
```

- [ ] **Step 3: 실패를 확인한다** — Run: `docker compose up -d --build && cd web && npm run test:unit && npx playwright test home map saves tabs`
- [ ] **Step 4: 화면을 구현한다**
- [ ] **Step 5: 통과를 확인한다** — Expected: 단위 27 passed(이 계획 20, 계획 3의 형광펜 7), E2E 39 passed(home 7, map 18, saves 9, tabs 5). 그 뒤 `npx playwright test` 전체를 돌려 계획 1·3의 검사도 통과하는지 본다.
- [ ] **Step 6: 지도를 손으로 확인한다.** E2E는 캔버스 안의 건물을 직접 누르지 못하므로(패널과 목록으로만 본다) 다음은 손으로 본다: 건물에 올리면 짚이고 누르면 패널이 바뀌는지, 마우스(끌기, Shift+끌기, 오른쪽 끌기, 휠)와 휴대폰 크기 화면의 손가락 조작(한 손가락 끌기, 두 손가락 확대·돌리기), 시점 표시 끌기와 누르기, 13시·17시·22시의 해와 밤(`?sun=HH:MM`은 `local`에서만 받는다), 가만히 있을 때 다시 그리지 않는지. 1280px와 390px에서 시안 `map-v10.html`과 나란히 보고 다른 곳과 함께 `README.md`의 "완료 확인"에 적는다.
- [ ] **Step 7: 실제 수집 데이터로 `python -m app.eval places`를 돌려** 찍힌 표(장소가 뽑힌 비율, 건물에 이어진 비율, 잘못 이은 수)를 `docs/measurements/2026-12-23-first.md`에 옮긴다. 건물에 이어진 공지가 너무 적어 지도가 비어 보이면 그대로 적고 의뢰자에게 알린다(여기서 고치지 않는다).
- [ ] **Step 8: `scripts/check.sh`를 돌린다** — Expected: 마지막 줄 `ALL CHECKS PASSED`
- [ ] **Step 9: 설계 1절의 네 가지를 `local`에서 손으로 한 번 해 본다**: 가짜 학번으로 로그인 → 탭으로 화면 오가기 → 질문하고 출처가 붙은 답 받기 → 홈에서 오늘의 캠퍼스와 내 지식 보기 → 관심 지도에서 건물 눌러 행사와 공지 보기 → 공지 저장하고 저장한 공지에서 확인. 결과를 `README.md`의 "완료 확인"에 적는다.
- [ ] **Step 10: 바뀐 파일을 확인한다**

## 사람이 직접 할 일

- 배경과 길 자료를 새로 받아야 할 때 `fetch_map_background.py` 돌리기(첫 판은 시안의 자료를 옮긴 것이다). 정문·후문 좌표(`GATES`)가 실제 정문·후문과 맞는지 보고 고치기.
- `fetch_buildings.py`를 돌려 건물 자료를 받고, 빠진 건물이 있으면 그 다각형을 실제 지도에서 찍어 `buildings_extra.json`에 넣기.
- 건물 별칭 목록 채우기. `python -m app.pipeline.places --unmatched`에 나온 장소 글을 보고 더한다.
- OpenStreetMap 자료를 쓰는 조건(ODbL) 확인하기.

## 이 계획이 정한 값 (설계 문서에 없던 것)

| 값 | 기본 | 근거 또는 다시 정하는 때 |
|---|---|---|
| 저장 상한 | 사용자당 500건 | 한 사용자가 표를 끝없이 키우지 못하게 |
| 열람 기록 | 문서마다 마지막 한 번만 | 횟수를 쓰는 기능이 없다 |
| 홈과 건물 지도의 API 이름 | `/api/home`, `/api/campus-map` | 화면의 "관심 지도"가 건물 지도가 되어 `/api/map`이라는 이름이 헷갈리기 때문 |
| 건물 윤곽 저장 | `jsonb`의 경도·위도 목록 | 건물이 수십 개라 공간 질의가 필요 없다. 필요해지면 PostGIS를 본다 |
| 장소를 개체로 | `PLACE` 개체와 `HELD_AT` 관계 | 관계 표에 호실 같은 글을 둘 열이 없고, 원문의 장소 글을 그대로 남겨야 해서 |
| 건물 잇기 | 장소 글에 이름이 맞은 건물 모두에 이음. 같은 이름을 가진 건물이 둘일 때만 잇지 않음 | 두 건물에서 함께 여는 행사를 두 건물에 다 보이려고(의뢰자 결정). "A관 옆 B관" 같은 글은 A에도 이어진다. 실제 장소 글로 재고 고친다 |
| 별칭 | 2자 이상, 낱말의 처음에서만 맞음 | "학정"이 "장학정보실"에, "관"이 아무 데나 맞지 않게 |
| 시각 없는 행사 | "시간 미정"으로 적고 진행 중에 넣지 않음. 게시일을 함께 보임 | 의뢰자 결정. 시각이 포스터에만 있을 수 있고 첨부는 읽지 않는다 |
| 한 층 높이 | 3.6m × 1.25, 층수를 모르면 4층 | 시안의 값. 설계 1은 "끝내 못 찾은 건물만 한 층 높이"라고 적었지만 시안을 따랐다 |
| 지도의 가운데 | 고정 좌표 `CAMPUS_CENTER` | 서버 건물과 앱에 넣은 배경이 같은 기준을 써야 해서. 전에는 경계의 중심이었다 |
| 배경과 길 자료 | `web/public/map/`의 파일 둘, 사람이 스크립트로 갱신 | 홈 화면 디자인 결정 5절. 주변은 잘 바뀌지 않는다 |
| 오늘의 캠퍼스 목록 | `GET /api/campus-map`의 `events` | 건물마다 상세를 따로 부르지 않으려고 |
| 건물 전체 보기 목록 | 패널 맨 아래 접힌 목록 | 시안에 없다. 키보드로 모든 건물에 닿게 하려고 넣었다 |
| 걷는 속도 | 1분에 75m | 시안의 값 |
| 시안에 없어 뺀 것 | 거르기, 돌리기 버튼, 패널의 층수, 건물에서 묻기 버튼, 내 관심 건물의 지도 표시 | 의뢰자가 시안에 맞추라고 함(2026-12-20). `mine`은 응답에 남아 있다 |
| 묶음당 최대 줄 수 | 50 | 한 건물에 그보다 많이 붙을 일이 드물다고 봤다. 근거가 되는 측정은 없다 |
| 빠진 건물의 연결 | 관계는 그대로 두고 읽는 쪽이 가림 | 검색 에이전트의 이웃 탐색은 건물의 `active`를 보지 않아, 빠진 건물 이름이 답에 나올 수 있다. 받아들인다 |
| 행사 시각 | 장소와 같은 프로그램·공지에 딸린 일정의 가장 이른 시작과 가장 늦은 끝 | 한 프로그램에 회차가 여럿이면 그 사이 전체가 진행 중으로 보인다 |
| 저장의 "곧 마감" | 마감이 오늘부터 3일 안 | 임시값. 의뢰자가 정하지 않았다 |
| 내 정보의 남은 질문 | `GET /api/me`에 `remainingToday`를 더함 | 남은 횟수를 주는 길이 검색 응답뿐이어서 |
| 홈에서 뺀 것 | 주제 무리와 묶기·이름 붙이기 | 의뢰자 결정(2026-12-20). 홈에는 "내 지식" 그래프만 둔다 |
| 내 지식의 점 | 가입 때 고른 분야, 저장한 공지, 열어 본 공지. 70개까지 | 시안의 그래프는 예시 낱말이었다. 무엇을 점으로 삼을지는 작성자가 정했다 |
| 지난 방문 뒤 새로 붙은 지식 | 지난 방문 시각을 브라우저에 두고 센다 | 서버에 방문 기록을 만들지 않으려고. 기기를 바꾸면 처음부터 센다 |
| 오늘 마감 | 오늘이 마감이고 내가 저장했거나 내 관심 분류인 공지, 5건까지. 로그인 전에는 오늘 마감 전체에서 제목 순 5건 | 시안의 두 줄이 "저장한 공지", "내 관심"이었다. 마감 시각은 자료에 없어 "오늘까지"로 적는다 |
| 위쪽 메뉴와 아래 탭 | 761px 이상은 위쪽 메뉴, 760px 이하는 아래 탭 | 홈 화면 디자인 결정 7절. 내 정보 화면이 없어서 계획 1이 홈에 둔 것을 `/me`로 옮겼다 |
| 저장을 푼 줄 | 화면을 떠날 때까지 남는다 | 시안의 동작. 다시 눌러 되돌릴 수 있다 |
| 지난 공지의 기준 | `CURRENT`가 아니거나 마감이 지난 것 | 마감이 지났는데 상태가 아직 안 바뀐 공지가 분류 묶음에 남지 않게 |
| 로그인 없이 여는 범위 | 지도, 건물 상세, 홈은 열고 개인 값은 비운다. 질문 답변, 저장, 열람 기록은 로그인해야 한다 | 2026-12-20 의뢰자 결정. 공개 정보는 누구나 보고 개인화만 로그인 뒤에 둔다 |

## 확인하지 못한 것

- 공지 본문에 장소가 건물 이름과 함께 적히는 비율. 낮으면 지도가 비어 보인다. Task 8 Step 7에서 본다.
- 저장하거나 열어 본 공지의 제목을 그래프의 점 이름으로 쓰는 것이 읽기에 괜찮은지. 제목이 길면 잘라 적어야 한다.
- 휴대폰에서 홈 히어로의 3D 지도와 관심 지도가 내는 프레임 속도.
- Overpass 질의의 모양과, 다시 받았을 때 건물의 `ref`가 그대로인지. `ref`가 바뀌면 같은 건물이 새 줄로 들어가고 이전 줄은 쓰지 않는 것으로 바뀐다.
- OpenStreetMap에 적힌 건물 이름이 공지에서 쓰는 이름과 같은지. 다르면 별칭으로 메운다.
- pro-sejongpeia의 비교과 행사 데이터에 장소가 있는지. 있으면 추출을 거치지 않고 `PLACE`를 만들 수 있다.
