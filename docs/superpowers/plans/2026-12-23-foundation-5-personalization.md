# 바닥 5: 자격 판정, 추천, 공지 상세, 내 활동 구현 계획

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

- 작성일: 2026-12-23 (수)

**Goal:** 학생이 공지마다 지원할 수 있는지와 그 근거를 보고, 홈에서 자기에게 맞는 공지를 받고, 평점·어학 점수·복수전공을 적거나 지우며, 내 활동을 본다. 지금 `web`의 고정 응답이 하는 일을 실제 서버가 한다.

**Architecture:** `ai`가 추출 때 지원 조건을 정해진 모양으로 뽑고 코드가 원문과 대조한다. `server`가 그 조건을 학생 값과 견줘 판정하고, 점수로 추천을 고른다. 모델은 조건을 읽을 때만 쓰고 판정과 추천에는 쓰지 않는다. 응답 모양은 이미 만든 `web/lib/api.ts`의 타입을 그대로 따른다.

**Tech Stack:** 계획 1~4와 같다. 더하는 것은 없다.

**Spec:** `docs/superpowers/specs/2026-12-23-personalization-design.md`(5, 6, 7, 8, 9, 14, 16절), `docs/superpowers/specs/2026-12-23-ai-design.md`(4, 9절). 응답 모양이 다르면 `web/lib/api.ts`가 맞다.

**앞 계획과 순서:**

- Task 1은 계획 4 Task 6(장소 뽑기)이 끝난 뒤, **계획 2 Task 9 Step 5의 첫 실제 수집보다 먼저** 한다. 먼저 수집한 판에는 조건이 없고, 다시 뽑는 명령도 없다.
- Task 2~7은 계획 1~4의 `server` 작업이 끝난 뒤에 한다. Task 8의 실제 측정은 첫 수집 뒤에 한다.

## Global Constraints

- git을 쓰지 않는다. 각 작업의 마지막 단계는 "바뀐 파일 확인"이다.
- 문서에 날짜를 적을 때는 2026-12-23 (수)로 적는다.
- 판정과 추천은 `server`의 코드가 한다. 모델에게 묻지 않는다.
- `ai`는 `personal` 스키마를 읽지 않는다. 학생의 값은 `ai`로 보내지 않는다.
- 학생 값이 비었거나 표준 값으로 옮기지 못하면 모름이다. 모르는 것을 맞음이나 어긋남으로 바꾸지 않는다.
- 공지 상세에 본문 전체와 요약 문장을 싣지 않는다. 뽑은 값과 원문 구절만 싣는다.
- 어떤 API도 사용자 id를 받지 않는다. 세션의 사용자만 쓴다.
- 평점, 어학 점수, 복수전공은 로그에 남기지 않는다.
- 탈퇴하면 이 계획이 더한 값과 기록도 모두 지운다.
- 상태를 바꾸는 요청은 계획 1과 같이 `Origin`을 확인한다.
- 시각 기준은 `Asia/Seoul`이고 `Clock`을 넣어 테스트에서 고정한다.
- 자동 테스트는 실제 Claude API에 닿지 않는다.
- 사용자에게 보이는 글은 해요체이고 `.claude/skills/ux-writing/SKILL.md`를 따른다.

## Review Focus

1. **값을 적지 않은 학생**: 평점 조건이 있는 공지는 "확인이 필요해요"다. "지원 대상이 아니에요"가 나오면 안 된다. → 작업 3
2. **조건을 잘못 뽑은 공지**: 원문과 맞지 않는 조건은 지우지 않고 `OTHER`로 바꾼다. 지우면 "지원할 수 있어요"가 쉽게 나온다. → 작업 1
3. **신청은 끝났지만 행사가 남은 공지**: 문서는 `CURRENT`여도 판정과 추천에서 빠지고 "신청이 끝났어요"가 나온다. → 작업 4, 작업 5
4. **값 하나만 고치기**: 평점만 보내면 어학 점수는 그대로다. `null`을 보내면 그 값만 지워진다. → 작업 2
5. **교내 와이파이**: 많은 학생이 한 주소를 함께 쓴다. 로그인한 요청은 주소가 아니라 사용자로 센다. → 작업 4

## 파일 구조

```
ai/migrations/004_departments.sql            학과와 별칭
ai/data/departments.json                     학과 69개의 id, 이름, 단과대, 별칭
ai/app/pipeline/departments.py               파일을 campus에 넣기, 이름을 id로 바꾸기
ai/app/pipeline/conditions.py                조건 검사
ai/app/pipeline/extract.py, verify.py, run.py  (수정)
ai/app/eval/eligibility.py, ai/eval/gold/eligibility.jsonl
server/src/main/resources/db/migration/V4__personalization.sql
server/.../user/ProfileService.java, ProfileController.java
server/.../eligibility/Condition.java, StudentFacts.java, StudentFactsFactory.java, EligibilityJudge.java
server/.../notice/NoticeReader.java, NoticeService.java, NoticeController.java
server/.../home/InterestScorer.java, Recommender.java, HomeService.java(수정)
server/.../activity/EventLog.java, ActivityService.java, ActivityController.java
server/.../web/PublicRateLimiter.java
web/lib/api.ts, web/lib/profileItems.ts      (수정)
```

---

### Task 1: 지원 조건 뽑기와 검사 (`ai`)

**Files:**
- Create: `ai/migrations/004_departments.sql`, `ai/data/departments.json`, `ai/app/pipeline/departments.py`, `ai/app/pipeline/conditions.py`
- Modify: `ai/app/pipeline/extract.py`, `verify.py`, `run.py`
- Test: `ai/tests/pipeline/test_conditions.py`, `test_departments.py`, `web/lib/departments.test.ts`

**Interfaces:**
- Consumes: 계획 2 Task 5의 `extract`·`verify`, 계획 4 Task 6까지 더한 추출 JSON.
- Produces 표 (`campus`): `departments(id text pk, name text unique not null, college text not null)`, `department_aliases(alias text pk, department_id text fk)`. `alias`는 공백을 뺀 이름이고, 지금 이름도 한 줄로 넣는다.
- `departments.json`은 `web/lib/departments.ts`에서 한 번 만들고, id는 `d001`부터 차례로 붙인 뒤 바꾸지 않는다. id에 단과대를 넣지 않는다.
- Produces:

```python
@dataclass(frozen=True)
class DepartmentNames: by_alias: dict[str, str]; by_group: dict[str, tuple[str, ...]]   # 단과대·학부 이름 → 학과 id들
def load_departments(conn) -> DepartmentNames          # 회차마다 파일을 넣고 돌려준다
def check_conditions(conditions: list[dict], evidence: str, names: DepartmentNames) -> list[dict]
```

- `check_conditions`는 받은 개수만큼 돌려준다. 통과한 `DEPARTMENT`의 `values`는 학과 id로 바뀐다. 통과하지 못한 조건은 `{"field": "OTHER", "values": [], "negate": false, "text": <그대로>}`가 된다. 목록이 비어 있으면 `OTHER` 하나를 돌려주고, 이때 `text`는 자격 개체의 이름이다(부르는 쪽이 채운다).
- 규칙:

| `field` | 통과하는 `values` | 근거 문장에 있어야 하는 것 |
|---|---|---|
| `GRADE` | `1`~`5` | 그 숫자들. "이상"이 있으면 가장 낮은 숫자만, "이하"가 있으면 가장 높은 숫자만 |
| `ENROLLMENT` | `재학`, `휴학`, `수료`, `졸업` | 그 낱말 |
| `DEPARTMENT` | 학과 이름, 별칭, 단과대나 학부 이름 | 그 이름(공백 무시). 단과대와 학부는 거기에 든 학과 id로 펼친다 |
| `DEGREE` | `학부`, `대학원` | 그 낱말. `대학원`은 "석사", "박사"도 된다 |
| `GPA` | 숫자 하나, 0 초과 4.5 이하 | 그 숫자. 근거에 `4.3`이나 `100점`, `백분위`가 있으면 `OTHER`(만점이 다르다) |
| `LANGUAGE` | `토익:800`처럼 시험과 점수 하나. 시험은 `토익`, `토플`, `텝스` | 점수와 시험 이름(`TOEIC`, `TOEFL`, `TEPS`도 된다) |

- `text`가 근거 문장에 없으면 `text`를 자격 개체의 이름으로 바꾼다.
- `field`가 다른 조건이 둘 이상이고 근거에 "또는", "혹은", "이거나", "중 하나"가 있으면 모두 `OTHER`다. "준하는"이나 "상응하는"이 있으면 `LANGUAGE`와 `GPA`는 `OTHER`다(다른 성적으로도 되는데 어긋남이라고 하지 않으려고).
- 여기서 근거는 그 자격을 가리키는 `REQUIRES` 관계의 `evidence`다. 비교하는 방법은 계획 2의 근거 비교와 같다.
- 자격 개체의 `attrs`는 `{"of": ["<프로그램 개체 id>"], "evidence": "…" | null, "conditions": […]}`다. `of`가 비면 공지 전체에 거는 자격이다. `server`는 `REQUIRES`가 아니라 이 `of`로 자격을 읽는다.
- 자격은 어떤 검사에 걸려도 사라지지 않는다. 걸린 `REQUIRES` 관계는 저장하지 않고 거절 기록을 남기되, 그 자격은 `of`를 그대로 두고 `evidence`를 `null`, 조건을 모두 `OTHER`로 바꿔 저장한다. "3학년 이상"처럼 10자가 안 되는 근거도 여기에 든다. 자격 개체의 이름이 거절되면 이름을 "지원 조건"으로 바꾼다. 가리키는 관계가 아예 없는 자격은 `of`를 비운다.

- [ ] **Step 1: 테스트를 쓴다**

```python
def test_grade_or_above_needs_lowest_number():   # ["3","4","5"], "3학년 이상 재학생" → 통과
def test_grade_not_in_evidence_becomes_other():  # ["2"], "3학년 이상" → OTHER, text는 그대로
def test_department_name_becomes_id():           # "컴퓨터공학과" → 그 학과의 id 하나
def test_college_expands_to_departments():       # "자연과학대학" → departments.json에서 그 단과대인 id 전부
def test_unknown_department_becomes_other():     # "공학계열" → OTHER
def test_gpa_on_other_scale_becomes_other():     # "4.3 만점에 3.0 이상" → OTHER
def test_language_accepts_english_name():        # "토익:800", "TOEIC 800점 이상" → 통과
def test_language_equivalent_becomes_other():    # "토익 800점 이상 또는 이에 준하는 성적" → OTHER
def test_or_across_fields_becomes_other():       # "소프트웨어학과 학생 또는 3학년 이상" → 모두 OTHER
def test_or_inside_one_field_stays():            # "3학년 또는 4학년", GRADE 하나 → 통과
def test_count_never_shrinks():                  # 조건 3개 가운데 2개가 틀림 → 3개, OTHER 2개
def test_empty_list_becomes_single_other():
def test_paraphrased_text_uses_entity_name():
def test_conditions_saved_on_entity(db):         # run_once 뒤 ELIGIBILITY의 attrs.conditions가 있음
def test_rejected_requires_keeps_other(db):      # 자격 둘 가운데 하나의 근거가 원문에 없음 → 자격 개체 2개, 걸린 쪽은 of 그대로, 조건은 모두 OTHER
def test_rejected_eligibility_name_is_kept(db):  # 이름에 원문에 없는 숫자 → 이름 "지원 조건", OTHER
def test_eligibility_without_relation_applies_to_notice(db): # of == []
def test_departments_load_is_idempotent(db):     # 두 번 넣어도 departments 69줄
```

```ts
// web/lib/departments.test.ts
test("화면의 학과 이름이 모두 ai/data/departments.json에 있다")   // 이름 집합이 서로 같다
```

- [ ] **Step 2: 실패를 확인한다** — Run: `cd ai && pytest tests/pipeline/test_conditions.py tests/pipeline/test_departments.py`
- [ ] **Step 3: 구현한다.** 추출 스키마와 지시문은 AI 설계 4.1, 4.2절을 쓴다.
- [ ] **Step 4: 통과를 확인한다** — Run: `cd ai && pytest`, `cd web && npm run test:unit` / Expected: 전체 통과
- [ ] **Step 5: 바뀐 파일을 확인한다**

### Task 2: 직접 적는 값, 관심 분야 더하기, 동의 항목 (`server`)

**Files:**
- Create: `V4__personalization.sql`, `user/ProfileService.java`, `ProfileController.java`
- Modify: `auth/SignupService.java`, `auth/PendingSignupStore.java`, `user/User.java`, `GET /api/me`의 응답, `web/lib/profileItems.ts`
- Test: `user/ProfileApiTest.java`, `auth/SignupServiceTest.java`(추가)

**Interfaces:**
- Produces 표 (`personal`):
  - `users`에 더함: `gpa numeric(3,2) null`, `language_test text null`, `language_score int null`, `second_major_kind text null`(`DOUBLE`, `MINOR`), `second_major_department_id text null`. 어학 둘과 복수전공 둘은 함께 있거나 함께 비어 있어야 한다(검사 제약).
  - `events(id bigserial pk, user_id uuid fk on delete cascade, kind text not null, document_id uuid not null, day date not null, at timestamptz not null)`. `kind`는 `RECO_SHOWN`, `DETAIL_OPENED`, `SOURCE_OPENED`. `kind = 'RECO_SHOWN'`인 줄에 `(user_id, document_id, day)` 부분 고유 색인.
- API:

| 메서드·경로 | 요청 | 응답 |
|---|---|---|
| `PATCH /api/me/profile` | `{gpa?, language?: {test, score}, secondMajor?: {kind, department}}` | 200 고친 뒤의 `Me` / 400 `INVALID_PROFILE` "적은 값을 다시 확인해 주세요." / 401 |
| `PUT /api/me/interests/{code}` | — | 200 고친 뒤의 `Me`. 이미 있어도 200 / 400 `INVALID_INTEREST` "고른 내용을 다시 확인해 주세요." / 401 |
| `POST /api/auth/signup` | 계획 1의 값 + `profile?`(위와 같은 모양) | 계획 1과 같다. 값이 틀리면 400 `INVALID_PROFILE`이고 표를 버리지 않는다 |
| `GET /api/me` | — | 계획 1의 값 + `gpa`, `language`, `secondMajor`(안 적었으면 `null`) |

- `PATCH`는 없는 칸과 `null`을 가른다. 없으면 그대로, `null`이면 지운다. 본문을 `JsonNode`로 받아 `has`로 본다.
- 검사: 평점은 0~4.5이고 소수 둘째 자리까지. 어학은 `토익` 10~990, `토플` 0~120, `텝스` 0~600. 학과는 `campus.department_aliases`에 있는 이름. 응답의 학과는 지금 이름이다.
- 가입의 검사는 표를 꺼내기 전에 한다. `PendingSignupStore.take`는 한 번만 꺼낼 수 있어, 먼저 꺼내면 값을 고쳐 다시 보낼 수 없다.
- 동의 항목(`items`)에 더하는 키와 화면 이름: `gpa` 평점, `language` 어학 점수, `secondMajor` 복수전공·부전공, `activity` 저장하거나 열어 본 공지와 추천받은 공지의 기록, `questionTransfer` 질문 글(답을 만드는 미국 회사 Anthropic에 보내고, 보통 30일 안에 지워져요. 이용 정책을 어긴 글은 2년까지 보관될 수 있어요). 첫 동의에 모두 넣는다. **[결정, 2026-12-22]** 판은 `CONSENT_VERSION`을 이 작업을 하는 날짜로 바꾼다.
- 아직 가입한 학생이 없으므로 다시 동의를 받는 화면은 만들지 않는다. 서비스를 연 뒤 항목이 늘면 그때 만든다. **[제안]**

- [ ] **Step 1: 테스트를 쓴다**

```java
// ProfileApiTest
void patchOneFieldKeepsOthers()            // 어학이 있는 학생에게 {gpa: 3.8} → gpa 3.8, language 그대로
void patchNullClearsOnlyThatField()        // {gpa: null} → gpa null, language 그대로
void patchOutOfRangeIs400AndKeepsValues()  // 4.51, -0.1, 토익 1000, 없는 시험 "오픽" → 400, DB 그대로
void patchUnknownDepartmentIs400()
void departmentAliasReturnsCurrentName()   // 옛 이름(별칭)으로 보내면 응답은 지금 이름
void anonymousIs401()
void patchWithoutOriginIsRejected()
void addInterestTwiceKeepsOneRow()
void addUnknownInterestIs400()
void profileIsNotLogged()                  // 로그에 "3.8"과 학과 이름이 없음
void withdrawDeletesProfileAndEvents()     // DELETE /api/me 뒤 그 사용자의 users, events 줄 0. 다른 사용자는 그대로
// SignupServiceTest
void signupStoresProfile()
void invalidProfileKeepsTicket()           // 틀린 평점 → 400, 같은 표로 고쳐 보내면 가입됨
void declinedSignupStoresNothing()         // agreed false + profile → users 0줄
void consentItemsIncludeNewKeys()          // 위 다섯 키가 consents.items에 있음
```

- [ ] **Step 2: 실패를 확인한다** — Run: `cd server && ./gradlew test --tests '*Profile*' --tests '*Signup*'`
- [ ] **Step 3: 구현한다**
- [ ] **Step 4: 통과를 확인한다** — Run: `./gradlew test` / Expected: 전체 통과
- [ ] **Step 5: 바뀐 파일을 확인한다**

### Task 3: 판정 (`server`)

**Files:**
- Create: `eligibility/Condition.java`, `StudentFacts.java`, `StudentFactsFactory.java`, `EligibilityJudge.java`
- Test: `eligibility/EligibilityJudgeTest.java`, `StudentFactsFactoryTest.java`

**Interfaces:**
- Produces:

```java
public record Condition(String field, List<String> values, boolean negate, String text, String evidence) {}
public record StudentFacts(Integer grade, String enrollment, String degree,
                           String departmentId, String departmentName,
                           String secondKind, String secondDepartmentId, String secondDepartmentName,
                           BigDecimal gpa, String languageTest, Integer languageScore) {}   // 모르면 null
public enum Result { MATCH, MISMATCH, UNKNOWN }
public enum Verdict { NOT_ELIGIBLE, CHECK, ELIGIBLE }           // 뒤로 갈수록 좋다
public record Judged(Condition condition, Result result, String basis) {}

public class EligibilityJudge {                                  // 순수 함수
    public static Judged judgeOne(Condition c, StudentFacts me);
    public static Verdict verdict(List<Judged> all);             // 비었으면 null
    public static Verdict best(Collection<Verdict> programs);    // null은 빼고 가장 좋은 것. 모두 null이면 null
}
public class StudentFactsFactory { public StudentFacts of(User user); }
```

- 조건 하나의 결과:

| `field` | `MATCH` | `basis` |
|---|---|---|
| `GRADE`, `ENROLLMENT`, `DEGREE` | 학생 값이 `values`에 있음 | 없음 |
| `DEPARTMENT` | 주전공이나 복수전공·부전공의 id가 `values`에 있음 | 복수전공으로 맞았으면 "복수전공 건축공학과 기준"(부전공이면 "부전공 …"). 어긋났으면 "주전공 컴퓨터공학과 기준", 복수전공이 있으면 "주전공 컴퓨터공학과, 복수전공 건축공학과 기준" |
| `GPA` | 학생 평점 ≥ 값 | "내가 적은 평점 3.8 기준"(끝의 0은 떼고 적는다. 3.80 → 3.8) |
| `LANGUAGE` | 시험이 같고 학생 점수 ≥ 값 | "내가 적은 토익 850 기준" |

- 학생 값이 `null`이면 `UNKNOWN`이다. 어학은 다른 시험의 점수만 있어도 `UNKNOWN`이다. `OTHER`는 늘 `UNKNOWN`이다.
- 주전공을 모르고 복수전공도 맞지 않으면 `UNKNOWN`이다.
- `negate`면 `MATCH`와 `MISMATCH`를 바꾼다. 다만 `DEPARTMENT`에서 복수전공만 걸리면 `UNKNOWN`이다("소프트웨어학과 제외"가 복수전공생까지 뜻하는지 글만으로는 모른다).
- `verdict`: 어긋남이 하나라도 있으면 `NOT_ELIGIBLE`, 모름이 있으면 `CHECK`, 모두 맞으면 `ELIGIBLE`.
- `StudentFactsFactory`는 포털 값을 표준 값으로 옮긴다. 학년은 앞의 숫자, 재학 상태와 과정은 아래 표, 학과는 `department_aliases`에서 공백을 빼고 찾는다. 표에 없는 값은 `null`이고, 그 값의 종류만 로그에 남긴다(학생을 알 수 있는 값은 남기지 않는다). 포털이 주는 글의 꼴은 확인하지 못했다. `재학`, `휴학`, `수료`, `졸업`이 글에 들어 있으면 그 값으로 시작하고, 실제 값을 본 뒤 표를 채운다. **[미확인]**

- [ ] **Step 1: 테스트를 쓴다**

```java
void missingGpaIsUnknownNotMismatch()          // GPA 3.0, 학생 null → UNKNOWN, 판정 CHECK
void gpaBoundaryMatches()                      // 3.0 대 3.00 → MATCH (compareTo로 견줌)
void lowerGpaIsMismatchWithBasis()             // 2.9 → MISMATCH, "내가 적은 평점 2.9 기준"
void otherLanguageTestIsUnknown()              // 토익:800, 학생 토플 100 → UNKNOWN
void secondMajorMatches()                      // basis "복수전공 건축공학과 기준"
void departmentMismatchNamesBothMajors()
void unknownMajorIsUnknown()
void negatedEnrollment()                       // ["휴학"] negate, 재학 → MATCH, 휴학 → MISMATCH
void negatedDepartmentWithSecondMajorOnlyIsUnknown()
void fifthGradeMatchesThirdOrAbove()           // ["3","4","5"], 5학년 → MATCH
void oneMismatchBeatsUnknown()                 // MISMATCH + UNKNOWN → NOT_ELIGIBLE
void otherAloneIsCheck()
void noConditionsHasNoVerdict()                // [] → null
void bestPicksEligibleProgram()                // NOT_ELIGIBLE, ELIGIBLE → ELIGIBLE
// 설계 2의 5.4절 학생 여섯 (재학생, 휴학생, 대학원생, 학과가 빈 학생, 복수전공생, 5학년) × 조건 표본 10개
void sixStudentsMatchAnswerTable()             // 정답표는 src/test/resources/eligibility-cases.csv. 틀린 ELIGIBLE과 틀린 NOT_ELIGIBLE을 따로 세어 찍는다
void portalValuesMap()                         // "3학년" → 3, "재학생" → "재학", 모르는 글 → null
```

- [ ] **Step 2: 실패를 확인한다**
- [ ] **Step 3: 구현한다**
- [ ] **Step 4: 통과를 확인한다** — Run: `./gradlew test --tests '*eligibility*'` / Expected: 전체 통과
- [ ] **Step 5: 바뀐 파일을 확인한다**

### Task 4: 공지 상세 API (`server`)

**Files:**
- Create: `notice/NoticeReader.java`, `NoticeService.java`, `NoticeController.java`, `activity/EventLog.java`, `web/PublicRateLimiter.java`
- Modify: 계획 4의 `HomeController`, `MapController`(같은 제한을 쓴다), `POST /api/views`
- Test: `notice/NoticeApiTest.java`, `activity/EventLogTest.java`, `web/PublicRateLimiterTest.java`

**Interfaces:**
- Consumes: Task 3, 계획 4의 `CampusReader`·`DocumentCard`·`saves`·`views`·`HELD_AT`.
- Produces: `GET /api/documents/{id}` → 200 `web/lib/api.ts`의 `NoticeDetail` / 400(UUID가 아님) / 404 `DOCUMENT_NOT_FOUND` "공지를 찾지 못했어요." / 429 `TOO_MANY_REQUESTS` "요청이 많았어요. 잠시 뒤 다시 시도해 주세요."
- Produces: `NoticeService.judge(Collection<UUID> ids, StudentFacts me): Map<UUID, JudgedNotice>` — 추천과 내 활동이 함께 쓴다. 문서마다 따로 묻지 않고 한 번에 읽는다. `JudgedNotice(Verdict verdict, List<ProgramResult> programs, String applyState)`.
- Produces: `EventLog.record(UUID userId, String kind, UUID documentId)`, `recordShown(UUID userId, List<UUID> ids)`(같은 날 두 번이면 그대로 둔다), `purge()`(180일이 지난 줄을 날마다 04:00에 지운다).
- 값을 채우는 방법. 모두 문서의 최신 판에서 읽는다.

| 칸 | 값 |
|---|---|
| `applyStart`, `applyEnd`, `applyEndTime` | `applyEnd`는 계획 4 Task 3의 값, `applyEndTime`은 그 일정의 시각. `applyStart`는 `APPLY_START`의 가장 이른 날, 없으면 `documents.apply_start` |
| `applyState` | 마감이 오늘보다 앞이면 `CLOSED`, 시작이 오늘보다 뒤면 `NOT_YET`, 나머지는 `OPEN`. 마감 날이라도 시각이 지났으면 `CLOSED` |
| `event` | 가장 이른 `EVENT_START`와 가장 늦은 `EVENT_END`. 시각이 둘 중 하나라도 없으면 날짜만 싣고 `timeKnown`은 거짓. 시작이 없으면 `null` |
| `place` | `PLACE`의 글을 " · "로 잇고, 이어진 건물을 겹치지 않게 모은다. 없으면 `null` |
| `eligibility` | 자격 개체의 `attrs.of`로 프로그램마다 한 묶음. `evidence`가 `null`이면 빈 글로 준다. 공지에 바로 붙은 조건은 모든 묶음에 넣는다. 프로그램에 붙은 조건이 없으면 `program`이 `null`인 묶음 하나. 자격이 하나도 없으면 빈 목록 |
| `submissions` | `SUBMISSION`의 이름 |

- 로그인하지 않았거나, 학생이 아니거나, `applyState`가 `CLOSED`거나, 문서가 `CURRENT`가 아니면 `verdict`와 조건의 `result`, `basis`가 모두 `null`이다. 로그인하지 않았으면 `saved`는 거짓이다.
- 로그인한 요청이면 `DETAIL_OPENED`를 적고 `views`를 고친다. 기록이 실패해도 상세는 돌려준다. `POST /api/views/{id}`는 `SOURCE_OPENED`도 적는다.
- `PublicRateLimiter`: 로그인 없는 요청은 주소마다 1분에 600번, 로그인한 요청은 사용자마다 1분에 120번. **[제안]** 교내 와이파이처럼 여럿이 한 주소를 쓰는 곳에서 막히지 않게 주소 쪽을 넉넉히 둔다. 서버 한 대의 메모리에서 센다(`// ponytail:` 주석으로 적는다).

- [ ] **Step 1: 테스트를 쓴다**

```java
void jsonKeysMatchFrontType()                  // 응답의 칸 이름이 NoticeDetail과 같다(빠진 것도 더한 것도 없음)
void anonymousSeesConditionsWithoutResults()   // text, evidence 있음. result, basis, verdict null, saved false
void studentSeesVerdictAndBasis()
void twoProgramsJudgedSeparately()             // 입문반 ELIGIBLE, 심화반 NOT_ELIGIBLE → verdict ELIGIBLE, 묶음 2
void noticeLevelConditionAppliesToEveryProgram()
void applyClosedButEventAheadHasNoVerdict()    // applyState CLOSED, verdict null, event 있음
void closedAfterTimeOnLastDay()                // 마감 오늘 18:00, 지금 18:01 → CLOSED, 17:59 → OPEN
void applyNotStartedIsJudged()                 // NOT_YET, verdict 있음
void rejectedEligibilityKeepsNoticeAtCheck()   // 맞는 자격 하나 + 근거가 거절된 자격 하나 → CHECK, ELIGIBLE이 아님
void noEligibilityIsEmptyListAndNullVerdict()
void onlyLatestVersionIsUsed()                 // 판 1과 2의 조건이 다름 → 판 2만
void expiredDocumentIs200WithoutVerdict()
void unknownIdIs404_malformedIdIs400()
void detailOpenedIsRecordedOnce_perRequest()   // 로그인 GET → events 1줄, views 1줄. 로그인 전 → 0줄
void eventFailureStillReturnsDetail()          // events 쓰기가 실패 → 200
void operatorHasNoVerdict()
void bodyIsNeverReturned()                     // 응답에 본문만의 문장이 없음. 같은 표본의 근거 문장은 있음
void shownIsOncePerDay()                       // 같은 날 두 번 → 1줄, 다음 날 → 2줄
void purgeKeeps180DaysExactly()                // 180일 된 줄은 남고 181일은 지움
void loggedInLimitCountsByUser()               // 한 주소에서 두 학생 → 따로 셈
```

- [ ] **Step 2: 실패를 확인한다**
- [ ] **Step 3: 구현한다**
- [ ] **Step 4: 통과를 확인한다** — Run: `./gradlew test` / Expected: 전체 통과
- [ ] **Step 5: 바뀐 파일을 확인한다**

### Task 5: 추천과 `unlocks` (`server`)

**Files:**
- Create: `home/InterestScorer.java`, `home/Recommender.java`
- Modify: `home/HomeService.java`, `application.yml`
- Test: `home/InterestScorerTest.java`, `RecommenderTest.java`, `HomeApiTest.java`(추가)

**Interfaces:**
- Consumes: Task 4 `NoticeService.judge`·`EventLog.recordShown`, 계획 4의 `saves`·`views`·`user_interests`·`GET /api/home`.
- Produces:

```java
public class InterestScorer {
    public record Signal(int saved, int viewed, boolean chosen) {}
    public static double score(Signal s);          // 3 * saved + 1 * viewed + (chosen ? 5 : 0)
}
public class Recommender {                          // 순수 함수
    public record Candidate(DocumentCard card, String applyState, UUID groupId, JudgedNotice judged) {}
    public record Pick(UUID id, Verdict verdict, String why, List<Judged> preview) {}
    public static List<Pick> pick(List<Candidate> candidates, Map<Interest, Double> scores, LocalDate today, Weights w);
}
```

- `GET /api/home`에 더하는 것: `recommended: Recommended[]`, `unlocks: {gpa, language, secondMajor}`. 모양은 `web/lib/api.ts`와 같다.
- 후보: 설계 2의 6.1절. `CURRENT`, `applyState`가 `CLOSED`가 아님, 학사와 일반을 뺀 아홉 분류, 저장하지 않음, `NOT_ELIGIBLE`이 아님, 같은 응답의 `closingToday`에 없음, 관심 항이나 대상 항이 0보다 큼. 같은 `group_id`의 문서는 하나만 올린다.
- 자격이 적혀 있지 않은 공지는 `verdict`를 `CHECK`로, `preview`를 빈 목록으로 싣는다. 화면의 타입이 `ELIGIBLE`과 `CHECK`만 받고, 빼 버리면 조건을 적지 않은 공지가 추천에 한 번도 못 나온다. **[제안]**
- 점수: `5 × 관심 + 3 × 대상 + 2 × 마감 + 1 × 새 글`. 각 항은 설계 2의 6.1절 표. 게시일을 모르는 글의 새 글 항은 처음 본 날로 센다. 내 분류 점수가 모두 0이면 관심 항은 0이다. 높은 순으로 5건, 한 분류에 2건까지, 같으면 마감이 가까운 것(없으면 뒤), 그다음 제목 순.
- `why`는 가중치를 곱한 값이 가장 큰 항으로 고른다. 같으면 표의 위쪽이 먼저다.

| 항 | 글 |
|---|---|
| 관심 | "내 관심: 장학금" |
| 대상 | 맞은 `DEPARTMENT`나 `GRADE` 조건의 `text` + " 대상"("3학년 이상 대상") |
| 마감 | "3일 남았어요", 오늘이면 "오늘까지예요" |
| 새 글 | "새로 올라왔어요" |

- `preview`는 판정이 나온 프로그램의 조건 앞에서 세 개까지다.
- `unlocks`: `CURRENT`이고 `applyState`가 `CLOSED`가 아닌 공지 가운데, 그 값을 적으면 결과가 달라질 수 있는 것의 수. `gpa`와 `language`는 그 조건이 `UNKNOWN`인 공지, `secondMajor`는 복수전공이 비어 있고 `DEPARTMENT`가 `MISMATCH`인 공지다. 이미 적은 값은 0이다. 로그인 전에는 모두 0이다. **[제안]**
- 로그인 전과 운영자의 `recommended`는 빈 목록이다. 학생에게 답할 때 올린 문서를 `recordShown`으로 적는다. 기록이 실패해도 홈은 돌려준다.
- 가중치와 날짜 기준은 `sejongcampus.reco.*`에 둔다.
- 모든 `CURRENT` 공지의 판정을 요청마다 계산한다. 공지가 수천 건이 되어 홈이 1초를 넘으면 그때 저장해 둔다(`// ponytail:` 주석).

- [ ] **Step 1: 테스트를 쓴다**

```java
void scoreUsesWeights()                        // saved 2, viewed 3, chosen → 14.0
void notEligibleIsNeverRecommended()
void closedApplicationIsNeverRecommended()     // 행사일이 남아 CURRENT인 공지
void nearDeadlineAloneIsNotEnough()            // 관심 0, 대상 0, 마감 내일 → 없음
void atMostTwoPerCategoryAndFiveTotal()
void savedAndClosingTodayAreSkipped()
void sameGroupAppearsOnce()
void deadlineRampBoundaries()                  // 남은 날 7 → 1, 30 → 0, 마감 없음 → 0, 18 → 12/23 (= (30-18)/(30-7))
void whyPicksLargestTerm()
void noEligibilityIsCheckWithEmptyPreview()
void newStudentWithInterestsGetsPicks()        // 저장·열람 없음, 관심 1개 → 그 분류의 공지
void unlocksCountsUnknownOnly()                // 평점 조건 공지 2건, 학생 평점 없음 → 2. 평점 3.8 → 0
void homeKeysMatchFrontType()                  // HomeData와 칸 이름이 같음
void anonymousHasNoRecommendationsAndZeroUnlocks()
void otherUsersActivityDoesNotChangeMyPicks()
void shownEventsMatchResponse()                // 응답의 id 집합 == events의 RECO_SHOWN 집합
```

- [ ] **Step 2: 실패를 확인한다**
- [ ] **Step 3: 구현한다**
- [ ] **Step 4: 통과를 확인한다** — Run: `./gradlew test` / Expected: 전체 통과
- [ ] **Step 5: 바뀐 파일을 확인한다**

### Task 6: 내 활동 API (`server`)

**Files:**
- Create: `activity/ActivityService.java`, `ActivityController.java`
- Test: `activity/ActivityApiTest.java`

**Interfaces:**
- Consumes: Task 4 `NoticeService.judge`, 계획 4의 `knowledge.groups` 계산.
- Produces: `GET /api/me/activity` → 200 `web/lib/api.ts`의 `Activity` / 401.
- `eligibleNow`는 `CURRENT`이고 `applyState`가 `OPEN`이며 학사와 일반이 아닌 공지 가운데 판정이 `ELIGIBLE`인 것의 수다. 저장한 공지도 센다. 추천 5건에 든 것만 세지 않는다. **[제안]**
- `saved`와 `closingThisWeek`는 `GET /api/home`의 `knowledge`와 같은 값이다. 같은 코드를 부른다.
- `byCategory`는 `knowledge.groups`에 `saved`와 `viewed` 수를 더한 것이다. 수는 `notices`를 자르기 전에 센다.

- [ ] **Step 1: 테스트를 쓴다**

```java
void keysMatchFrontType()
void eligibleNowCountsBeyondFive()             // 지원할 수 있는 공지 7건 → 7
void eligibleNowSkipsNotYetOpen()
void numbersEqualHome()                        // saved, closingThisWeek가 /api/home과 같음
void otherUsersAreInvisible()
void anonymousIs401()
```

- [ ] **Step 2: 실패를 확인한다**
- [ ] **Step 3: 구현한다**
- [ ] **Step 4: 통과를 확인한다**
- [ ] **Step 5: 바뀐 파일을 확인한다**

### Task 7: 화면을 서버에 잇기 (`web`)

화면은 이미 있다(설계 2의 16절). 모양은 고치지 않는다.

**Files:**
- Modify: `web/lib/api.ts`(서버를 부르는 갈래), `ai/scripts/seed_local.py`
- Test: `web/e2e/personalization.spec.ts`

**Interfaces:**
- `getNotice` → `GET /api/documents/{id}`(404면 `null`), `saveProfile` → `PATCH /api/me/profile`, `addInterest` → `PUT /api/me/interests/{code}`, `getActivity` → `GET /api/me/activity`, `signup`의 `profile`은 본문에 싣는다.
- `getHome`의 `open`은 서버 응답을 쓴다. 고정 응답(`NEXT_PUBLIC_MOCK=1`)은 지금처럼 `web/public/open.json`을 읽는다.
- 근거가 빈 글인 조건은 인용 줄을 그리지 않는다.
- `seed_local.py`가 `load_departments`를 부른다. `local`은 회차를 돌리지 않아(`PIPELINE_INTERVAL_HOURS=0`) 시드가 넣지 않으면 학과 표가 비고 복수전공을 저장할 수 없다.
- 시드에 더하는 것: 조건이 모두 맞는 공지, 평점 조건 공지, 대상이 아닌 공지, 프로그램이 둘인 공지, 신청은 끝나고 행사가 남은 공지, 조건이 없는 공지. 날짜는 시드를 돌린 날 기준이다.

- [ ] **Step 1: E2E를 쓴다** (`NEXT_PUBLIC_MOCK` 없이, 로컬 서버와 시드)

```ts
test("평점을 넣으면 확인이 필요해요가 지원할 수 있어요로 바뀐다")
test("넣은 평점을 지우면 다시 확인이 필요해요가 된다")
test("로그인하지 않으면 조건은 보이고 판정은 보이지 않는다")
test("신청이 끝난 공지는 신청이 끝났어요로 나오고 추천에 없다")
test("고르지 않은 분야를 관심 분야에 넣으면 새로 고쳐도 남아 있다")
test("온보딩에서 적은 평점이 내 정보에 보인다")
test("복수전공을 저장하고 새로 고쳐도 남아 있다")
test("내 활동의 저장 수가 홈의 저장 수와 같다")
```

- [ ] **Step 2: 실패를 확인한다**
- [ ] **Step 3: 구현한다**
- [ ] **Step 4: 통과를 확인한다** — Run: `scripts/check.sh` / Expected: 마지막 줄 `ALL CHECKS PASSED`. 고정 응답으로 도는 기존 E2E도 그대로 통과해야 한다.
- [ ] **Step 5: 바뀐 파일을 확인한다**

### Task 8: 측정

**Files:**
- Create: `ai/app/eval/eligibility.py`, `ai/eval/gold/eligibility.jsonl`
- Modify: `ai/app/eval/__main__.py`, `docs/measurements/2026-12-23-first.md`
- Test: `ai/tests/eval/test_eligibility.py`

**Interfaces:**
- `python -m app.eval eligibility [--live]`. `--live` 없이는 저장된 조건을 읽고(모델 비용 없음), `--live`는 정답 세트의 공지를 지금 지시문으로 다시 뽑아 견준다(DB에 쓰지 않는다. 돌리기 전에 예상 금액을 찍고 `--yes`가 있어야 부른다).
- 정답 모양: `{"document_id": "…", "split": "dev" | "holdout", "programs": [{"name": null, "conditions": [{"field": "GRADE", "values": ["3","4","5"], "negate": false}]}]}`. 30건, 이 가운데 10건이 `holdout`이다.
- 찍는 것: 맞게 뽑은 조건, 잘못 뽑은 조건, 놓친 조건, `OTHER`로 간 조건의 수(`dev`와 `holdout` 따로), 수집한 공지 전체에서 `OTHER`가 아닌 조건의 비율, 자격이 적힌 공지의 비율, 모델 이름·`effort`·지시문 해시.

- [ ] **Step 1: 테스트를 쓴다**

```python
def test_counts_right_wrong_missing_other():     # 정답 4개: 맞음 1, 값 틀림 1, 빠짐 1, OTHER 1
def test_value_order_does_not_matter():          # ["4","3"] == ["3","4"]
def test_zero_conditions_ratio_is_none():        # 0으로 나누지 않음
def test_live_without_yes_does_not_call_model(): # fake.calls == 0. --yes를 주면 표본 수만큼 부름
def test_live_does_not_write(db):                # entities 줄 수 그대로
```

- [ ] **Step 2: 실패를 확인한다**
- [ ] **Step 3: 구현한다**
- [ ] **Step 4: 통과를 확인한다** — Run: `pytest tests/eval`
- [ ] **Step 5: 첫 수집 뒤에 정답 30건을 만들고 돌린다.** 의뢰자가 정답을 훑어보고 확정한다. 결과를 `docs/measurements/2026-12-23-first.md`에 옮긴다. `OTHER`의 비율이 높으면 판정 대부분이 "확인이 필요해요"라는 뜻이므로, 어떤 조건이 많은지 함께 적는다.
- [ ] **Step 6: 바뀐 파일을 확인한다**

추천의 미리 재기(가짜 학생 5명)와 쓰면서 재기(`RECO_SHOWN` 뒤 7일)는 이 계획에 넣지 않았다. 미리 재기는 첫 수집 뒤, 쓰면서 재기는 학생이 쓰기 시작한 뒤에 해야 뜻이 있다.

## 사람이 직접 할 일

- 동의 항목 다섯 개의 글 확인(Task 2).
- 포털이 주는 학과·학년·재학 상태의 실제 글을 본인 계정으로 확인하고 표 채우기(Task 3).
- 정답 30건 확정과 `--live` 비용 승인(Task 8).

## 이 계획이 정한 값 (설계 문서에 없던 것)

| 값 | 정한 내용 | 이유 |
|---|---|---|
| 학년의 범위 | 1~5 | 5년제인 건축학과의 5학년이 "3학년 이상"에서 빠지지 않게 |
| 어학 시험 이름 | `토익`, `토플`, `텝스` | 화면이 이 이름으로 보낸다. 코드 이름을 따로 두면 옮기는 표가 하나 더 생긴다 |
| 단과대 조건 | 학과 목록의 단과대로 펼침 | 69개 학과에 단과대가 적혀 있어 따로 자료가 필요 없다 |
| 학과 id | `d001`부터 | 이름과 단과대가 바뀌어도 그대로다 |
| 만점이 다른 평점 | `OTHER` | 4.3 만점과 4.5 만점을 바꿔 계산하면 틀릴 수 있다 |
| 여는 API의 제한 | 주소 1분 600번, 사용자 1분 120번 | 교내 와이파이. 재지 않은 값이다 |

## 확인하지 못한 것

- 포털이 주는 값의 꼴. 다르면 많은 조건이 모름이 된다.
- 누리집의 학과 이름과 포털의 학과 이름이 같은지.
- 자격이 적힌 공지의 비율과 구조로 뽑히는 비율. Task 8에서 잰다.
