# 바닥 1: 모노레포와 학생 인증 구현 계획

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

- 작성일: 2026-12-23 (수)

**Goal:** `docker compose up` 한 줄로 뜨는 모노레포에서, 세종대 포털 계정으로 들어와 동의하고 관심 분야를 고르면 계정이 생기고 그 학기 동안 로그인이 유지된다.

**Architecture:** `web`(Next.js)은 `server`(Spring Boot)의 API만 부른다. `server`는 인증기 하나를 통해서만 포털 인증을 부르고, 사용자·세션·시도 기록을 PostgreSQL `personal` 스키마에 둔다. `ai`는 이 계획에서 빈 서비스와 DB 계정만 만들고, `personal`에 접근하지 못하는 것을 테스트로 고정한다.

**Tech Stack:** Spring Boot 4.1.x · Java 17 이상 · Gradle · Flyway · PostgreSQL + pgvector · `kr.suhsaechan:sejongpeia` 1.2.109 · Next.js(App Router, TypeScript) · Python(`ai` 자리) · Docker Compose · Testcontainers

**Spec:** `docs/superpowers/specs/2026-12-23-sejong-campus-foundation-design.md` (이 계획은 2~6절과 5.1·5.2절을 구현한다). 화면의 모양과 글은 `docs/superpowers/specs/2026-12-23-account-screens-design.md`(시안 `account-v19.html`)와 `2026-12-23-home-screen-design.md` 1절·3절을 따른다.

## 이 계획의 자리

설계 문서 하나를 계획 넷으로 나눈다. 각 계획은 혼자서 돌아가고 검증된다.

| 계획 | 내용 | 설계 문서 절 |
|---|---|---|
| **1 (이 문서)** | 모노레포, DB 분리, 인증·계정·세션, 디자인 바탕, 로그인·온보딩 화면 | 5.1, 5.2, 6 |
| 2 | 수집, 원본 이력, 파이프라인, 상태 규칙, 측정 | 5.3, 7, 8, 11 |
| 3 | 검색 에이전트, 검색 화면, 비용 상한 | 9 |
| 4 | 관심 지도, 공지 저장 | 10 |

계획 2~4도 같은 폴더에 써 두었다(`…-foundation-2-collect-pipeline.md`, `…-foundation-3-search-agent.md`, `…-foundation-4-interest-map-saves.md`). 실제 페이지 구조와 비용을 재야 정할 수 있는 값은 각 계획에 임시값으로 적고, 재는 단계를 그 계획 안에 두었다.

## Global Constraints

- git을 쓰지 않는다. `git init`, 커밋, 스태시를 하지 않는다. 각 작업의 마지막 단계는 "바뀐 파일 확인"이다.
- 사용자에게 보이는 글(화면, 오류 문구)은 모두 한국어이고 해요체다. 규칙과 정해 둔 문구는 `.claude/skills/ux-writing/SKILL.md`에 있다.
- 문서에 날짜를 적을 때는 2026-12-23 (수)로 적는다.
- 포털 비밀번호는 저장하지 않고 로그에 남기지 않는다. 요청 본문을 통째로 로그에 찍지 않는다.
- 자동 테스트와 로컬 개발은 실제 포털에 닿지 않는다. 가짜 인증기를 쓴다.
- 운영 설정(`prod` 프로필)에서 가짜 인증기나 가짜 CAPTCHA가 켜져 있으면 `server`가 시작을 거부한다.
- 시도 제한을 끄는 스위치를 만들지 않는다. 제한 숫자는 설정값이다.
- 사용자 PK는 UUID다. 토큰·주소·다른 표의 참조에 학번을 쓰지 않는다.
- `ai`의 DB 계정은 `personal` 스키마에 권한이 없다.
- 외부에 여는 포트는 `web`과 `server`뿐이다.
- `sejongpeia` 버전은 `1.2.109`로 고정한다(같은 `1.x` 안에서도 호환이 깨질 수 있다).
- Spring Boot는 `sejongpeia`가 빌드된 4.1.x 계열을 쓴다. Next.js와 Python은 시작 시점의 최신 안정판을 쓰고, 고른 버전을 `README.md`에 적는다.
- 시각 기준은 `Asia/Seoul`이다. 시각을 쓰는 코드는 `java.time.Clock`을 주입받는다.

## Review Focus

1. **포털 장애 중 로그인**: `CONNECTION_FAILED`·`CONNECTION_TIMEOUT`이면 "학교 포털에 연결하지 못했어요" 안내를 보이고, 틀린 횟수로 세지 않는다. → 작업 5
2. **이미 잠긴 계정**: `ACCOUNT_LOCKED`·`ACCOUNT_UNAVAILABLE`이면 포털 비밀번호 재설정 안내를 보이고, 틀린 횟수로 세지 않는다. → 작업 5
3. **모양이 틀린 학번**: 공백, 글자, 빈 값은 포털을 부르기 전에 거른다. 포털 시도 횟수를 헛되이 쓰지 않는다. → 작업 5
4. **접속 주소 위조**: 신뢰하는 프록시가 설정되지 않았으면 `X-Forwarded-For`를 무시하고 실제 연결 주소로 센다. → 작업 4
5. **동의 표의 만료·재사용**: 만료됐거나 이미 쓴 표로는 계정이 생기지 않는다. → 작업 6
6. **같은 학번의 동시 첫 가입**: 두 요청이 겹쳐도 사용자는 한 줄이다. → 작업 6
7. **학기 경계의 세션**: 8월 31일 23:59에 만든 세션은 9월 1일 0시에 끝난다. → 작업 7

## 파일 구조

```
docker-compose.yml
.env.example
README.md
db/init/01-schemas-roles.sh          스키마 둘, DB 계정 둘
ai/Dockerfile, ai/pyproject.toml, ai/app/main.py     /health만 있는 빈 서비스
ai/tests/test_db_boundary.py         ai 계정이 personal을 못 읽는지
server/build.gradle, settings.gradle
server/src/main/resources/application.yml, application-local.yml, application-prod.yml
server/src/main/resources/db/migration/V1__personal.sql
server/src/main/java/kr/sejongcampus/server/
  auth/portal/PortalAuthenticator.java      인증기 (인터페이스)
  auth/portal/PortalProfile.java            인증 결과 (record)
  auth/portal/PortalAuthOutcome.java        성공·실패 종류 (sealed)
  auth/portal/SejongPortalAuthenticator.java  실제
  auth/portal/FakePortalAuthenticator.java    가짜
  auth/portal/FakeGuard.java                운영에서 가짜면 시작 거부
  auth/captcha/CaptchaVerifier.java, TurnstileCaptchaVerifier.java, FakeCaptchaVerifier.java
  auth/limit/AttemptLimiter.java, ClientAddressResolver.java
  auth/LoginService.java, PendingSignupStore.java, SignupService.java
  auth/session/SessionService.java, SemesterClock.java, SessionFilter.java
  auth/AuthController.java, MeController.java, ErrorMessages.java
  user/User.java, UserRepository.java, Interest.java
web/app/tokens.css, web/app/globals.css, web/app/layout.tsx     색·선·글자 토큰, 밝게·어둡게 보기
web/components/Button.tsx, TextField.tsx, Dialog.tsx, StepBar.tsx, ThemeToggle.tsx
web/components/Wordmark.tsx, Icon.tsx, KnowledgeGraph.tsx, AuthShell.tsx
web/app/login/page.tsx, web/app/onboarding/page.tsx, web/app/page.tsx
web/lib/api.ts, web/lib/interests.ts, web/lib/profileItems.ts, web/lib/theme.ts
web/playwright.config.ts, web/next.config.ts
web/e2e/login.spec.ts, web/e2e/theme.spec.ts
scripts/check.sh                     전체 검증 한 줄
```

이름이 대소문자만 다른 파일을 만들지 않는다.

---

### Task 1: 모노레포 뼈대와 DB 분리

**Files:**
- Create: `docker-compose.yml`, `.env.example`, `README.md`, `db/init/01-schemas-roles.sh`
- Create: `ai/Dockerfile`, `ai/pyproject.toml`, `ai/app/main.py`
- Create: `server/build.gradle`, `server/settings.gradle`, `server/src/main/resources/application.yml`, `server/src/main/java/kr/sejongcampus/server/ServerApplication.java`
- Create: `web/` (Next.js 공식 생성기, App Router · TypeScript), `app/.gitkeep`
- Test: `ai/tests/test_db_boundary.py`

**Interfaces:**
- Produces: DB 계정 `server_rw`(스키마 `personal` 소유, `campus` 읽기), `ai_rw`(스키마 `campus` 소유, `personal` 권한 없음). 환경 변수 `SERVER_DB_PASSWORD`, `AI_DB_PASSWORD`, `POSTGRES_PASSWORD`. 서비스 주소 `server:8080`, `ai:8000`(내부), `web:3000`.
- Produces: `GET server:8080/actuator/health`, `GET ai:8000/health` 가 200.
- Produces: 실행 설정의 이름은 `.env`의 `APP_ENV=local|prod` 하나다. compose가 `server`에는 `SPRING_PROFILES_ACTIVE`로, `ai`에는 `APP_ENV`로 넘긴다. `web`에는 실행 설정이 따로 없고 `SERVER_URL=http://server:8080`과 `NEXT_PUBLIC_TURNSTILE_SITE_KEY`만 읽는다.

- [ ] **Step 1: 경계 테스트를 먼저 쓴다** (`ai/tests/test_db_boundary.py`)

```python
def test_ai_role_cannot_read_personal(ai_conn):
    with pytest.raises(psycopg.errors.InsufficientPrivilege):
        ai_conn.execute("SELECT 1 FROM personal.boundary_probe")

def test_ai_role_can_write_campus(ai_conn):          # 양성 대조
    ai_conn.execute("CREATE TABLE campus.boundary_probe_ai (id int)")
    ai_conn.execute("DROP TABLE campus.boundary_probe_ai")

def test_server_role_can_read_personal(server_conn):  # 양성 대조: 표는 실제로 있다
    assert server_conn.execute("SELECT count(*) FROM personal.boundary_probe").fetchone()[0] == 0
```

`personal.boundary_probe`는 `01-schemas-roles.sh`가 만든다(빈 표, 이 테스트 전용).

- [ ] **Step 2: 실패를 확인한다**

Run: `docker compose up -d db && cd ai && uv run pytest tests/test_db_boundary.py -v`
Expected: 스키마가 없어 3개 모두 FAIL

- [ ] **Step 3: `db/init/01-schemas-roles.sh`를 쓴다**

`pgvector/pgvector` 이미지를 쓴다. 스크립트는 `CREATE EXTENSION vector`, 스키마 `campus`·`personal`, 계정 둘과 권한, `personal.boundary_probe`를 만든다. `ai_rw`에는 `personal`에 대한 `USAGE`도 주지 않는다. `server_rw`에는 `campus`의 `USAGE`와 앞으로 생길 표에 대한 `SELECT` 기본 권한을 준다.

- [ ] **Step 4: `server`, `ai`, `web` 빈 서비스와 `docker-compose.yml`을 쓴다**

`ports`는 `web`(3000)과 `server`(8080)에만 둔다. `db`와 `ai`에는 두지 않는다. 테스트는 compose 네트워크 안에서 돌리거나 `docker compose exec`로 돌린다.

- [ ] **Step 5: 통과를 확인한다**

Run: `docker compose up -d --build && docker compose exec ai uv run pytest tests/test_db_boundary.py -v`
Expected: 3 passed

Run: `docker compose ps --format '{{.Service}} {{.Ports}}'`
Expected: `ai`와 `db` 줄에 호스트 포트(`0.0.0.0:`)가 없다. `web`과 `server` 줄에는 있다.

- [ ] **Step 6: 바뀐 파일을 확인한다**

Run: `find . -newer docker-compose.yml -type f -not -path '*/node_modules/*' -not -path '*/build/*' | sort`
이 작업의 Files 목록과 비교한다. 목록에 없는 파일이 있으면 이유를 적는다.

---

### Task 2: `personal` 스키마

**Files:**
- Create: `server/src/main/resources/db/migration/V1__personal.sql`
- Create: `server/src/main/java/kr/sejongcampus/server/user/User.java`, `UserRepository.java`, `Interest.java`
- Test: `server/src/test/java/kr/sejongcampus/server/user/UserRepositoryTest.java`

**Interfaces:**
- Produces 표 (`personal` 스키마):
  - `users(id uuid pk, student_id text unique null, role text not null, name, major, grade, enrollment_status, email, phone_number, portal_profile jsonb, career_goal text, verified_at timestamptz, created_at timestamptz)`
  - `user_interests(user_id uuid fk on delete cascade, interest text, pk(user_id, interest))`
  - `consents(user_id uuid fk on delete cascade, version text, items jsonb, agreed_at timestamptz)`
  - `sessions(token_hash text pk, user_id uuid fk on delete cascade, expires_at timestamptz, created_at timestamptz)`
  - `auth_attempts(day date, client_address text, student_id_hash text, failures int, pk(day, client_address, student_id_hash))`
- Produces: `enum Interest` 11개 값. 코드와 표시 이름(이 순서): `ACADEMIC` 학사, `SCHOLARSHIP` 장학금, `CONTEST` 공모전·해커톤, `EXTRACURRICULAR` 비교과 프로그램, `EXCHANGE` 해외연수·교환학생, `INTERNSHIP` 현장실습·인턴십, `RESEARCH` 교내 연구, `CLUB` 동아리·스터디, `STARTUP` 창업 지원, `EDUCATION` 교육·자격증, `GENERAL` 일반.
- Produces: `role` 값은 `STUDENT`, `OPERATOR`.
- Produces: `UserRepository.findByStudentId(String): Optional<User>`, `insertIfAbsent(User): User`(학번이 이미 있으면 기존 줄을 돌려줌), `deleteById(UUID)`.

`portal_profile`에는 `SejongAuthResult`의 값 가운데 `rawHtml`·`rawJson`을 뺀 전부를 넣는다(`extra` 맵 포함).
`auth_attempts.student_id_hash`는 학번의 SHA-256이다. 시도 기록에 학번을 그대로 두지 않는다.

- [ ] **Step 1: 테스트를 쓴다** (Testcontainers PostgreSQL)

```java
@Test void 학번이_같으면_사용자는_한_줄이다() {
    User a = repo.insertIfAbsent(newStudent("21011234"));
    User b = repo.insertIfAbsent(newStudent("21011234"));
    assertThat(b.id()).isEqualTo(a.id());
    assertThat(countUsers()).isEqualTo(1);
}
@Test void 운영자는_학번_없이_둘_이상_만들_수_있다() {
    repo.insertIfAbsent(newOperator()); repo.insertIfAbsent(newOperator());
    assertThat(countUsers()).isEqualTo(2);
}
@Test void 탈퇴하면_딸린_줄이_모두_지워진다() {
    User u = repo.insertIfAbsent(newStudent("21011234"));
    insertInterest(u.id(), Interest.SCHOLARSHIP); insertConsent(u.id()); insertSession(u.id());
    repo.deleteById(u.id());
    assertThat(countRowsFor(u.id())).isEqualTo(0);   // users, user_interests, consents, sessions 합
}
@Test void 관심_분야는_11개다() { assertThat(Interest.values()).hasSize(11); }
```

- [ ] **Step 2: 실패를 확인한다** — Run: `cd server && ./gradlew test --tests '*UserRepositoryTest'` / Expected: 컴파일 실패

- [ ] **Step 3: `V1__personal.sql`, `User`(record), `Interest`, `UserRepository`를 쓴다**

`insertIfAbsent`는 `INSERT ... ON CONFLICT (student_id) DO NOTHING` 뒤 조회로 만든다. Flyway는 `server_rw` 계정으로, 기본 스키마 `personal`로 돈다.

- [ ] **Step 4: 통과를 확인한다** — Expected: 4 passed

- [ ] **Step 5: 바뀐 파일을 확인한다** (Task 1 Step 6과 같은 방식)

---

### Task 3: 인증기 (실제와 가짜)

**Files:**
- Create: `auth/portal/PortalAuthenticator.java`, `PortalProfile.java`, `PortalAuthOutcome.java`, `SejongPortalAuthenticator.java`, `FakePortalAuthenticator.java`, `FakeGuard.java`
- Modify: `application.yml`, `application-local.yml`, `application-prod.yml`
- Test: `auth/portal/SejongPortalAuthenticatorTest.java`, `FakePortalAuthenticatorTest.java`, `FakeGuardTest.java`

**Interfaces:**
- Consumes: `kr.suhsaechan.sejongpeia.auth.service.SuhSejongAuthEngine#authenticate(String studentId, String password): SejongAuthResult`, 실패 시 `SejongAuthException#getErrorCode(): SejongAuthErrorCode`.
- Produces:

```java
public interface PortalAuthenticator { PortalAuthOutcome authenticate(String studentId, String password); }

public sealed interface PortalAuthOutcome {
    record Success(PortalProfile profile) implements PortalAuthOutcome {}
    record WrongCredentials() implements PortalAuthOutcome {}
    record AccountLocked() implements PortalAuthOutcome {}        // ACCOUNT_LOCKED, ACCOUNT_UNAVAILABLE
    record PortalUnavailable() implements PortalAuthOutcome {}    // 그 밖의 모든 오류 코드
}

public record PortalProfile(String studentId, String name, String major, String grade,
                            String enrollmentStatus, String email, String phoneNumber,
                            Map<String, Object> all) {}
```

- 오류 코드 대응: `AUTHENTICATION_FAILED`·`INVALID_CREDENTIALS` → `WrongCredentials`. `ACCOUNT_LOCKED`·`ACCOUNT_UNAVAILABLE` → `AccountLocked`. 나머지(`CONNECTION_FAILED`, `CONNECTION_TIMEOUT`, `SESSION_ERROR`, `DATA_FETCH_FAILED`, `PARSE_ERROR`, `SSL_CONFIGURATION_ERROR`, `INVALID_INPUT`) → `PortalUnavailable`.
- 설정: `sejongcampus.auth.portal=real|fake`. `local`과 테스트는 `fake`, `prod`는 `real`.
- 가짜의 대본(학번 → 결과): `20000001` 성공(이름 "테스트학생1", 3학년 재학, 소프트웨어학과), `20000002` 성공(이름 "테스트학생2", 휴학), `20000003` 계정 잠김, `20000004` 포털 장애, 그 밖의 학번은 비밀번호가 `correct-password`일 때만 성공(이름 "테스트학생").
- `sejongpeia.max-retry`는 `1`로 둔다. 포털을 거듭 부르지 않는다.

- [ ] **Step 1: 테스트를 쓴다**

```java
// SejongPortalAuthenticatorTest: 엔진을 Mockito로 대신한다 (실제 포털에 닿지 않는다)
@ParameterizedTest @CsvSource({
  "AUTHENTICATION_FAILED,WrongCredentials", "INVALID_CREDENTIALS,WrongCredentials",
  "ACCOUNT_LOCKED,AccountLocked", "ACCOUNT_UNAVAILABLE,AccountLocked",
  "CONNECTION_FAILED,PortalUnavailable", "CONNECTION_TIMEOUT,PortalUnavailable",
  "SESSION_ERROR,PortalUnavailable", "DATA_FETCH_FAILED,PortalUnavailable",
  "PARSE_ERROR,PortalUnavailable", "SSL_CONFIGURATION_ERROR,PortalUnavailable",
  "INVALID_INPUT,PortalUnavailable"})
void 오류_코드를_결과로_바꾼다(SejongAuthErrorCode code, String expected) { ... }

@Test void 오류_코드_열거값을_빠짐없이_다룬다() {   // 라이브러리가 코드를 더하면 이 테스트가 깨진다
    assertThat(SejongAuthErrorCode.values()).hasSize(11);
}
@Test void 성공하면_모든_항목을_옮기고_raw는_뺀다() {
    // 엔진이 major="소프트웨어학과", grade="3", status="재학", email="a@b.c", rawHtml="<html>" 을 돌려줄 때
    assertThat(profile.major()).isEqualTo("소프트웨어학과");
    assertThat(profile.grade()).isEqualTo("3");
    assertThat(profile.enrollmentStatus()).isEqualTo("재학");
    assertThat(profile.all()).containsKeys("email", "departmentCode", "classicReading")
                             .doesNotContainKeys("rawHtml", "rawJson");
}
@Test void 비밀번호는_로그에_남지_않는다(CapturedOutput out) {
    authenticator.authenticate("21011234", "s3cret-PW-marker");
    assertThat(out).contains("portal auth");            // 양성 대조: 로그는 실제로 찍힌다
    assertThat(out).doesNotContain("s3cret-PW-marker");
}

// FakeGuardTest
@Test void 운영_프로필에서_가짜_인증기면_시작을_거부한다() {   // prod + portal=fake → 컨텍스트 로드 실패
@Test void 운영_프로필에서_실제_인증기면_시작한다() {           // 양성 대조
```

- [ ] **Step 2: 실패를 확인한다** — Run: `./gradlew test --tests '*auth.portal*'`

- [ ] **Step 3: 구현한다.** `FakeGuard`는 시작할 때 활성 프로필에 `prod`가 있고 `PortalAuthenticator` 빈이 `FakePortalAuthenticator`면 `IllegalStateException`을 던진다.

- [ ] **Step 4: 통과를 확인한다** — Expected: 모두 통과

- [ ] **Step 5: 바뀐 파일을 확인한다**

---

### Task 4: 시도 제한과 CAPTCHA

**Files:**
- Create: `auth/limit/AttemptLimiter.java`, `ClientAddressResolver.java`
- Create: `auth/captcha/CaptchaVerifier.java`, `TurnstileCaptchaVerifier.java`, `FakeCaptchaVerifier.java`
- Modify: `auth/portal/FakeGuard.java` (가짜 CAPTCHA도 운영에서 거부)
- Test: `auth/limit/AttemptLimiterTest.java`, `ClientAddressResolverTest.java`

**Interfaces:**
- Produces:

```java
public class AttemptLimiter {
    public Decision check(String clientAddress, String studentId);   // 포털을 부르기 전에
    public void recordFailure(String clientAddress, String studentId);
    public enum Decision { ALLOWED, CAPTCHA_REQUIRED, BLOCKED_PAIR, BLOCKED_ADDRESS }
}
public interface CaptchaVerifier { boolean verify(String token, String clientAddress); }
public class ClientAddressResolver { public String resolve(HttpServletRequest request); }
```

- 설정값(설계 6.3절):
  - `sejongcampus.auth.limit.pair-failures-per-day=3` — 같은 접속 주소 + 같은 학번
  - `sejongcampus.auth.limit.address-failures-per-day=20` — 접속 주소 하나의 하루 총량 (이 계획이 정한 값)
  - `sejongcampus.auth.limit.captcha-after-failures=1`
  - `sejongcampus.auth.trusted-proxies=` (비어 있으면 `X-Forwarded-For`를 무시)
- 날짜는 `Clock`의 `Asia/Seoul` 날짜로 바뀐다.
- CAPTCHA 제공자는 Cloudflare Turnstile이다. 키는 `TURNSTILE_SITE_KEY`, `TURNSTILE_SECRET_KEY`. 가짜는 토큰이 `ok`일 때만 참이다.

- [ ] **Step 1: 테스트를 쓴다** (시계는 `Clock.fixed`, 값은 설정 기본값)

```java
@Test void 같은_주소_같은_학번은_세_번_틀리면_막힌다() {
    fail("1.1.1.1", "A", 3);
    assertThat(limiter.check("1.1.1.1", "A")).isEqualTo(BLOCKED_PAIR);
}
@Test void 두_번_틀린_것은_아직_막히지_않는다() {            // 경계 바로 앞
    fail("1.1.1.1", "A", 2);
    assertThat(limiter.check("1.1.1.1", "A")).isEqualTo(CAPTCHA_REQUIRED);
}
@Test void 남이_다른_주소에서_틀려도_본인은_막히지_않는다() {  // 설계의 핵심 조건
    fail("9.9.9.9", "A", 3);
    assertThat(limiter.check("1.1.1.1", "A")).isEqualTo(ALLOWED);
}
@Test void 한_번_틀리면_사람_확인을_요구한다() {
    fail("1.1.1.1", "A", 1);
    assertThat(limiter.check("1.1.1.1", "A")).isEqualTo(CAPTCHA_REQUIRED);
}
@Test void 한_주소가_학번을_바꿔가며_스무_번_틀리면_주소가_막힌다() {
    for (int i = 0; i < 20; i++) fail("1.1.1.1", "S" + i, 1);
    assertThat(limiter.check("1.1.1.1", "NEW")).isEqualTo(BLOCKED_ADDRESS);
}
@Test void 다음_날에는_풀린다() {
    fail("1.1.1.1", "A", 3); clock.plusDays(1);
    assertThat(limiter.check("1.1.1.1", "A")).isEqualTo(ALLOWED);
}
@Test void 시도_기록에는_학번이_그대로_남지_않는다() {
    fail("1.1.1.1", "21011234", 1);
    assertThat(allStudentIdHashes()).hasSize(1).noneMatch(h -> h.contains("21011234"));
}

// ClientAddressResolverTest
@Test void 신뢰_프록시가_없으면_전달_헤더를_무시한다() {
    // remoteAddr=5.5.5.5, X-Forwarded-For=1.2.3.4, trusted-proxies 비어 있음
    assertThat(resolver.resolve(req)).isEqualTo("5.5.5.5");
}
@Test void 신뢰_프록시에서_온_요청은_전달_헤더의_주소를_쓴다() {
    // remoteAddr=10.0.0.1 (trusted), X-Forwarded-For=1.2.3.4
    assertThat(resolver.resolve(req)).isEqualTo("1.2.3.4");
}
```

- [ ] **Step 2: 실패를 확인한다**
- [ ] **Step 3: 구현한다.** 횟수는 `auth_attempts`에 `INSERT ... ON CONFLICT DO UPDATE SET failures = failures + 1`로 쌓는다. 주소 총량은 그날 그 주소의 `failures` 합이다.
- [ ] **Step 4: 통과를 확인한다** — Run: `./gradlew test --tests '*auth.limit*'`
- [ ] **Step 5: 바뀐 파일을 확인한다**

---

### Task 5: 로그인 판정

**Files:**
- Create: `auth/LoginService.java`, `auth/ErrorMessages.java`
- Test: `auth/LoginServiceTest.java`

**Interfaces:**
- Consumes: Task 3 `PortalAuthenticator`, Task 4 `AttemptLimiter`·`CaptchaVerifier`, Task 2 `UserRepository`.
- Produces:

```java
public class LoginService {
    public LoginResult login(String studentId, String password, String captchaToken, String clientAddress);
}
public sealed interface LoginResult {
    record LoggedIn(UUID userId) implements LoginResult {}                 // 이미 가입한 학생
    record ConsentRequired(PortalProfile profile) implements LoginResult {} // 처음 온 학생
    record Rejected(Reason reason) implements LoginResult {}
    enum Reason { INVALID_STUDENT_ID, WRONG_CREDENTIALS, CAPTCHA_REQUIRED, CAPTCHA_FAILED,
                  TOO_MANY_ATTEMPTS, TOO_MANY_FROM_ADDRESS, ACCOUNT_LOCKED, PORTAL_UNAVAILABLE }
}
```

- 순서: 학번 모양 검사 → `limiter.check` → (필요하면) CAPTCHA 검증 → 포털 인증 → 결과 처리.
- 학번 모양: 앞뒤 공백을 떼고 숫자만 6~10자리. 정확한 자릿수는 확인하지 못해 넓게 잡았다.
- `limiter.check`의 `BLOCKED_PAIR`는 `TOO_MANY_ATTEMPTS`, `BLOCKED_ADDRESS`는 `TOO_MANY_FROM_ADDRESS`로 거절한다.
- `recordFailure`는 `WrongCredentials`일 때만 부른다.
- 이미 가입한 학생이 로그인하면 `users`의 이름·학과·학년·재학 상태·연락처·`portal_profile`·`verified_at`을 새 값으로 갱신한다(학기마다 갱신, 설계 6.1).
- `ErrorMessages`의 문구(화면에 그대로 나간다):

| Reason | 문구 |
|---|---|
| `INVALID_STUDENT_ID` | 학번 8자리를 확인해 주세요. |
| `WRONG_CREDENTIALS` | 학번이나 비밀번호가 달라요. 여러 번 틀리면 학교 포털 계정이 잠길 수 있어요. |
| `CAPTCHA_REQUIRED` | 사람인지 먼저 확인해 주세요. |
| `CAPTCHA_FAILED` | 사람인지 확인하지 못했어요. 다시 시도해 주세요. |
| `TOO_MANY_ATTEMPTS` | 내일 다시 로그인할 수 있어요. 오늘 쓸 수 있는 3번을 모두 썼어요. |
| `TOO_MANY_FROM_ADDRESS` | 이 네트워크에서 로그인 시도가 많았어요. 내일 다시 시도해 주세요. |
| `ACCOUNT_LOCKED` | 학교 포털 계정이 잠겨 있어요. 포털에서 비밀번호를 다시 설정하면 로그인할 수 있어요. |
| `PORTAL_UNAVAILABLE` | 학교 포털에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요. |

- [ ] **Step 1: 테스트를 쓴다** (가짜 인증기, 가짜 CAPTCHA)

```java
@Test void 모양이_틀린_학번은_포털을_부르지_않는다() {
    for (String bad : List.of("", "   ", "2101abcd", "12345", "12345678901")) {
        assertThat(login(bad, "x")).isEqualTo(new Rejected(INVALID_STUDENT_ID));
    }
    verifyNoInteractions(portal);
}
@Test void 학번_앞뒤_공백은_떼고_인증한다() {
    login(" 20000001 ", "pw"); verify(portal).authenticate("20000001", "pw");
}
@Test void 틀린_비밀번호만_횟수에_센다() {
    login("21011234", "wrong");   assertThat(failures("21011234")).isEqualTo(1);
    login("20000003", "pw");      assertThat(failures("20000003")).isEqualTo(0);   // 계정 잠김
    login("20000004", "pw");      assertThat(failures("20000004")).isEqualTo(0);   // 포털 장애
}
@Test void 포털_장애와_잠긴_계정은_각자의_사유로_거절한다() {
    assertThat(login("20000003", "pw")).isEqualTo(new Rejected(ACCOUNT_LOCKED));
    assertThat(login("20000004", "pw")).isEqualTo(new Rejected(PORTAL_UNAVAILABLE));
}
@Test void 한_번_틀린_뒤에는_사람_확인_없이_포털을_부르지_않는다() {
    login("21011234", "wrong"); clearInvocations(portal);
    assertThat(login("21011234", "correct-password", null)).isEqualTo(new Rejected(CAPTCHA_REQUIRED));
    verifyNoInteractions(portal);
    assertThat(login("21011234", "correct-password", "ok")).isInstanceOf(ConsentRequired.class);
}
@Test void 막힌_뒤에는_맞는_비밀번호도_포털을_부르지_않는다() {
    for (int i = 0; i < 3; i++) login("21011234", "wrong", "ok");
    clearInvocations(portal);
    assertThat(login("21011234", "correct-password", "ok")).isEqualTo(new Rejected(TOO_MANY_ATTEMPTS));
    verifyNoInteractions(portal);
}
@Test void 한_주소의_총량에_막히면_다른_사유로_거절한다() {
    for (int i = 0; i < 20; i++) login("2101%04d".formatted(i), "wrong", "ok");   // 서로 다른 학번 20개
    clearInvocations(portal);
    assertThat(login("21019999", "correct-password", "ok")).isEqualTo(new Rejected(TOO_MANY_FROM_ADDRESS));
    verifyNoInteractions(portal);
}
@Test void 처음_온_학생은_동의가_필요하고_아직_저장되지_않는다() {
    assertThat(login("20000001", "pw")).isInstanceOf(ConsentRequired.class);
    assertThat(users.findByStudentId("20000001")).isEmpty();
}
@Test void 가입한_학생이_다시_로그인하면_학년이_갱신된다() {
    givenUser("20000001", grade("2"));
    assertThat(login("20000001", "pw")).isInstanceOf(LoggedIn.class);
    assertThat(users.findByStudentId("20000001").get().grade()).isEqualTo("3");
}
```

- [ ] **Step 2: 실패를 확인한다**
- [ ] **Step 3: 구현한다**
- [ ] **Step 4: 통과를 확인한다** — Run: `./gradlew test --tests '*LoginServiceTest'`
- [ ] **Step 5: 바뀐 파일을 확인한다**

---

### Task 6: 동의와 가입, 탈퇴

**Files:**
- Create: `auth/PendingSignupStore.java`, `auth/SignupService.java`
- Test: `auth/SignupServiceTest.java`

**Interfaces:**
- Consumes: Task 5 `ConsentRequired(PortalProfile)`, Task 2 표.
- Produces:

```java
public class PendingSignupStore {            // 메모리에만 둔다. 디스크에 쓰지 않는다
    public String put(PortalProfile profile);            // 표(ticket)를 돌려준다. 30분 뒤 만료
    public Optional<PortalProfile> take(String ticket);  // 한 번만 꺼낼 수 있다
}
public class SignupService {
    public UUID completeSignup(String ticket, boolean agreed, Set<Interest> interests, String careerGoal);
    public void withdraw(UUID userId);
    public static final String CONSENT_VERSION = "2026-12-23";
}
```

- `agreed`가 거짓이면 표를 버리고 `ConsentDeclinedException`. 사용자도 다른 줄도 생기지 않는다.
- 표가 없거나 만료됐으면 `SignupTicketExpiredException`.
- `consents.items`에는 저장하는 항목의 이름 목록을 넣는다(`PortalProfile.all`의 키). 동의 화면은 이 목록을 그대로 보여 준다.
- 관심 분야는 1개 이상, 진로 목표는 0~100자.
- `PendingSignupStore`는 `server` 한 대의 메모리에 있다. `server`를 여러 대로 늘리면 공유 저장소로 옮겨야 한다. 코드에 `// ponytail:` 주석으로 이 한계를 적는다.

- [ ] **Step 1: 테스트를 쓴다**

```java
@Test void 동의하면_계정과_관심_분야와_동의_기록이_생긴다() {
    UUID id = signup.completeSignup(ticketFor("20000001"), true, Set.of(SCHOLARSHIP, CONTEST), "백엔드 개발자");
    assertThat(users.findByStudentId("20000001").get().id()).isEqualTo(id);
    assertThat(interestsOf(id)).containsExactlyInAnyOrder(SCHOLARSHIP, CONTEST);
    assertThat(consentOf(id).version()).isEqualTo(SignupService.CONSENT_VERSION);
    assertThat(consentOf(id).items()).contains("email", "phoneNumber", "classicReading");
}
@Test void 동의하지_않으면_아무것도_저장되지_않는다() {
    String t = ticketFor("20000001");
    assertThatThrownBy(() -> signup.completeSignup(t, false, Set.of(SCHOLARSHIP), "")).isInstanceOf(ConsentDeclinedException.class);
    assertThat(countAllPersonalRows()).isEqualTo(0);
    assertThat(pending.take(t)).isEmpty();
}
@Test void 표는_한_번만_쓸_수_있다() {
    String t = ticketFor("20000001");
    signup.completeSignup(t, true, Set.of(SCHOLARSHIP), "");
    assertThatThrownBy(() -> signup.completeSignup(t, true, Set.of(SCHOLARSHIP), "")).isInstanceOf(SignupTicketExpiredException.class);
    assertThat(countUsers()).isEqualTo(1);
}
@Test void 삼십_분이_지난_표는_쓸_수_없다() {
    String t = ticketFor("20000001"); clock.plus(Duration.ofMinutes(30).plusSeconds(1));
    assertThatThrownBy(() -> signup.completeSignup(t, true, Set.of(SCHOLARSHIP), "")).isInstanceOf(SignupTicketExpiredException.class);
}
@Test void 이십구_분_오십구_초의_표는_쓸_수_있다() { ... }   // 경계 바로 앞
@Test void 같은_학번의_표_둘로_동시에_가입해도_사용자는_한_줄이다() {
    String t1 = ticketFor("20000001"), t2 = ticketFor("20000001");
    runConcurrently(() -> signup.completeSignup(t1, true, Set.of(SCHOLARSHIP), ""),
                    () -> signup.completeSignup(t2, true, Set.of(CONTEST), ""));
    assertThat(countUsers()).isEqualTo(1);
}
@Test void 관심_분야가_비면_거절한다() { ... }
@Test void 탈퇴하면_그_사용자의_줄이_모두_지워지고_남의_줄은_남는다() {
    UUID a = signedUp("20000001"), b = signedUp("20000002");
    signup.withdraw(a);
    assertThat(countRowsFor(a)).isEqualTo(0);
    assertThat(countRowsFor(b)).isGreaterThan(0);     // 양성 대조
}
```

- [ ] **Step 2: 실패를 확인한다**
- [ ] **Step 3: 구현한다**
- [ ] **Step 4: 통과를 확인한다** — Run: `./gradlew test --tests '*SignupServiceTest'`
- [ ] **Step 5: 바뀐 파일을 확인한다**

---

### Task 7: 세션과 API

**Files:**
- Create: `auth/session/SemesterClock.java`, `SessionService.java`, `SessionFilter.java`
- Create: `auth/AuthController.java`, `auth/MeController.java`
- Test: `auth/session/SemesterClockTest.java`, `auth/AuthApiTest.java`

**Interfaces:**
- Consumes: Task 5 `LoginService`, Task 6 `SignupService`·`PendingSignupStore`, Task 4 `ClientAddressResolver`.
- Produces:

```java
public class SemesterClock { public Instant currentSemesterEnd(); }   // 다음 3월 1일 또는 9월 1일 00:00 Asia/Seoul
public class SessionService {
    public String create(UUID userId);                   // 쿠키에 넣을 무작위 토큰. DB에는 SHA-256만
    public Optional<UUID> resolve(String token);         // 만료된 것은 비어 있음
    public void revoke(String token);
}
```

- `GET /api/me`의 `sessionExpiresAt`은 그 세션의 만료 시각(`currentSemesterEnd()`)이다. `AuthApiTest`에서 고정 시계 2026-12-23으로 로그인한 뒤 `2027-03-01T00:00+09:00`인지 본다.
- 쿠키: 이름 `cg_session`, `HttpOnly`, `SameSite=Lax`, `Path=/`, `Secure`는 `prod`에서 켬, 만료는 `currentSemesterEnd()`.
- API (모두 JSON, 오류는 `{ "reason": "...", "message": "한국어 문구" }`):

| 메서드·경로 | 요청 | 응답 |
|---|---|---|
| `POST /api/auth/login` | `{studentId, password, captchaToken?}` | 200 `{status:"LOGGED_IN"}` + 쿠키 / 200 `{status:"CONSENT_REQUIRED", ticket, items:[...]}` / 401·423·429·503 오류 |
| `POST /api/auth/signup` | `{ticket, agreed, interests:[...], careerGoal}` | 200 + 쿠키 / 204(`agreed: false`. 쿠키 없음) / 400·410 오류 |
| `POST /api/auth/logout` | — | 204, 쿠키 삭제 |
| `GET /api/me` | — | 200 `{id, name, major, grade, enrollmentStatus, role, interests: [{code, label}], careerGoal, sessionExpiresAt}` / 401 |
| `DELETE /api/me` | — | 204, 탈퇴 후 쿠키 삭제 |
| `GET /api/interests` | — | 200 `[{code, label}]` 11개 |

- 상태 코드: `WRONG_CREDENTIALS`·`INVALID_STUDENT_ID`·`CAPTCHA_*` 401, `TOO_MANY_ATTEMPTS`·`TOO_MANY_FROM_ADDRESS` 429, `ACCOUNT_LOCKED` 423, `PORTAL_UNAVAILABLE` 503, 만료된 표 410.
- `/api/me`의 응답에 학번을 넣지 않는다.
- 상태를 바꾸는 요청은 `Origin`이 설정된 `web` 주소와 같을 때만 받는다(`sejongcampus.web-origin`).

- [ ] **Step 1: 테스트를 쓴다**

```java
// SemesterClockTest (Asia/Seoul 고정 시계)
@ParameterizedTest @CsvSource({
  "2026-12-23T10:00, 2027-03-01T00:00",
  "2027-02-28T23:59, 2027-03-01T00:00",
  "2027-03-01T00:00, 2027-09-01T00:00",
  "2027-08-31T23:59, 2027-09-01T00:00",
  "2027-09-01T00:00, 2028-03-01T00:00"})
void 학기_끝을_계산한다(String now, String expected) { ... }

// AuthApiTest (@SpringBootTest, 가짜 인증기, Testcontainers)
@Test void 처음_온_학생은_로그인_동의_가입을_거쳐_내_정보를_본다() {
    var login = post("/api/auth/login", body("20000001", "pw"));
    assertThat(login.status()).isEqualTo(200);
    assertThat(login.json("status")).isEqualTo("CONSENT_REQUIRED");
    assertThat(login.cookie("cg_session")).isNull();
    var signup = post("/api/auth/signup", signupBody(login.json("ticket"), true, List.of("SCHOLARSHIP"), "개발자"));
    var me = get("/api/me", signup.cookie("cg_session"));
    assertThat(me.json("name")).isEqualTo("테스트학생1");
    assertThat(me.json("grade")).isEqualTo("3");
    assertThat(me.body()).doesNotContain("20000001");
}
@Test void 쿠키는_HttpOnly이고_학기_끝에_만료된다() { ... }
@Test void 쿠키_없이_내_정보를_부르면_401이다() { ... }
@Test void 남의_세션으로는_내_정보가_보이지_않는다() {
    String a = signedUpCookie("20000001"), b = signedUpCookie("20000002");
    assertThat(get("/api/me", a).json("name")).isEqualTo("테스트학생1");
    assertThat(get("/api/me", b).json("name")).isEqualTo("테스트학생2");
}
@Test void 학기가_끝난_세션은_401이다() { String c = signedUpCookie("20000001"); clock.setTo("2027-03-01T00:00"); assertThat(get("/api/me", c).status()).isEqualTo(401); }
@Test void 학기_끝_일_분_전의_세션은_살아_있다() { ... }      // 경계 바로 앞
@Test void 로그아웃한_세션은_401이다() { ... }
@Test void 탈퇴하면_세션도_끝나고_다시_로그인하면_동의부터다() { ... }
@Test void 동의하지_않으면_204이고_쿠키와_사용자가_없다() { ... }   // 같은 표로 agreed: true를 보내면 200인 것도 본다
@Test void 다른_Origin의_로그인_요청은_403이다() { ... }
@Test void 세_번_틀리면_429와_한국어_문구가_온다() {
    assertThat(r.json("message")).isEqualTo("내일 다시 로그인할 수 있어요. 오늘 쓸 수 있는 3번을 모두 썼어요.");
}
@Test void 요청_로그에_비밀번호가_남지_않는다(CapturedOutput out) {
    post("/api/auth/login", body("21011234", "s3cret-PW-marker"));
    assertThat(out).contains("/api/auth/login");          // 양성 대조
    assertThat(out).doesNotContain("s3cret-PW-marker");
}
```

- [ ] **Step 2: 실패를 확인한다**
- [ ] **Step 3: 구현한다.** 세션 토큰은 `SecureRandom` 32바이트를 URL-safe Base64로 만든다.
- [ ] **Step 4: 통과를 확인한다** — Run: `./gradlew test` / Expected: 전체 통과
- [ ] **Step 5: 바뀐 파일을 확인한다**

---

### Task 8: 디자인 바탕

로그인·온보딩 화면이 쓰는 토큰과 공용 컴포넌트다. 다른 화면만 쓰는 것(탭, 저장 버튼, 3D 지도, 접는 묶음)은 그 화면을 만드는 계획에서 더한다. 모양의 기준은 시안 `account-v19.html`이다.

**Files:**
- Create: `web/app/tokens.css`, `web/app/globals.css`, `web/lib/theme.ts`
- Create: `web/components/Button.tsx`, `TextField.tsx`, `Dialog.tsx`, `StepBar.tsx`, `ThemeToggle.tsx`, `Wordmark.tsx`, `Icon.tsx`, `KnowledgeGraph.tsx`
- Modify: `web/app/layout.tsx` (토큰, 글꼴, 파비콘, 보기 설정)
- Test: 이 작업에는 컴포넌트를 놓을 화면이 아직 없다. 보기 전환과 지식 그래프의 검사(`web/e2e/theme.spec.ts`)는 로그인 화면이 생기는 Task 9에서 쓰고 돌린다.

**Interfaces:**
- 토큰은 CSS 변수다. 이름은 시안이 쓰는 SEED 토큰 이름(`--seed-color-fg-brand` 등)을 그대로 쓰고, 대표색만 세종대 크림슨(#c3002f)으로 바꾼다. 컴포넌트는 토큰만 쓰고 색 값을 직접 적지 않는다.
- 밝게·어둡게 보기: `<html data-seed-color-mode="light-only|dark-only">`. 처음에는 기기 설정을 따르고, 바꾼 값은 `localStorage`의 `cg_theme`에 둔다. 첫 화면이 깜박이지 않게 `<head>`의 작은 스크립트로 먼저 붙인다.
- 구분선은 굵은 선(8px, 옅은 회색)과 얇은 선(1px) 둘이다. 카드, 그림자, 그라데이션 덮개는 만들지 않는다.

| 컴포넌트 | 내용 |
|---|---|
| `Button` | `variant`: `primary`(크림슨 채움), `secondary`(옅은 회색), `text`(글자만). `disabled`. 그림자 없음 |
| `TextField` | `<label>` 안의 입력 한 줄. 안내 글(placeholder), `maxLength` |
| `Dialog` | `<dialog>`. 제목, 본문, 버튼 둘(왼쪽 "닫기"). Esc와 바깥 누르기로 닫힌다 |
| `StepBar` | 칸 `of`개 가운데 `n`번째까지 채운 진행 막대. `role="img"`, 이름 "3단계 중 1단계" |
| `ThemeToggle` | 해·달 버튼. 이름 "밝게 보기" / "어둡게 보기" |
| `Wordmark` | 벡터 글자 SEJONG CAMPUS와 튀는 크림슨 점, 파비콘(점 다섯 개 C). 홈 화면 디자인 결정 3절 |
| `Icon` | 둥글고 굵은 선 아이콘. 탭 4개, 분류 11개, 해, 달, 책갈피. 그림은 시안의 `IC`에서 옮긴다. `aria-hidden` |
| `KnowledgeGraph` | 가운데 "나"에 지식이 붙는 SVG 그림. 누를 수 없고 보조 기술에 읽히지 않는다 |

- 움직임을 줄이도록 설정한 기기에서는 워드마크의 튐과 지식 그래프의 움직임을 끈다.

- [ ] **Step 1: SEED 패키지를 넣는다.** `@seed-design/css`(토큰과 스타일)와 `@seed-design/react`(컴포넌트)를 쓴다(의뢰자 결정, 2026-12-20). `Button`, `TextField`, `Dialog`는 SEED 컴포넌트를 감싸 시안의 모양으로 맞추고, 워드마크·아이콘·지식 그래프·진행 막대는 직접 만든다. 넣기 전에 SEED 문서에서 두 가지를 확인해 `README.md`에 적는다: 대표색을 크림슨으로 덮어쓰는 방법, 색 모드 속성 이름. **[미확인]** 대표색 덮어쓰기는 문서에서 찾지 못했다. 안 되면 대표색을 쓰는 토큰만 `tokens.css`에서 다시 정한다.
- [ ] **Step 2: 구현한다.** `npm run build`가 통과하는지 본다.
- [ ] **Step 3: 바뀐 파일을 확인한다**

---

### Task 9: 로그인·온보딩 화면

**Files:**
- Create: `web/lib/api.ts`, `web/lib/interests.ts`
- Create: `web/lib/profileItems.ts`, `web/playwright.config.ts`, `web/components/AuthShell.tsx`, `web/app/login/page.tsx`, `web/app/onboarding/page.tsx`
- Modify: `web/app/page.tsx` (로그인 안 했으면 `/login`으로, 했으면 이름과 관심 분야, 로그아웃·탈퇴 버튼. 계획 4가 `/me`로 옮긴다)
- Create: `scripts/check.sh`
- Test: `web/e2e/login.spec.ts`, `web/e2e/theme.spec.ts` (Playwright, `local` 프로필의 가짜 인증기에 대고 돈다. `playwright.config.ts`는 `e2e/`의 `*.spec.ts`만 찾게 한다)

**Interfaces:**
- Consumes: Task 7의 API 표 전체, Task 8의 컴포넌트. `NEXT_PUBLIC_TURNSTILE_SITE_KEY`, `SERVER_URL`.
- **`web`이 `server`를 부르는 길**: 브라우저는 `web` 주소의 `/api/…`만 부른다. `web/next.config.ts`의 `rewrites`가 `/api/:path*`를 `${SERVER_URL}/api/:path*`로 넘긴다. 쿠키와 `Origin`은 그대로 넘어가므로(Next.js 문서로 확인) 쿠키는 같은 출처의 것이고 `sejongcampus.web-origin`은 `web` 주소다. CORS 설정은 두지 않는다.
- 이 길에서는 `server`가 보는 연결 주소가 `web` 컨테이너라서 `sejongcampus.auth.trusted-proxies`에 compose 네트워크의 `web`을 넣는다. **[미확인]** `rewrites`가 `X-Forwarded-For`에 브라우저 주소를 붙여 주는지는 확인하지 못했다. Step 5-1에서 본다.
- 모양, 글, 움직임, 화면 폭에 따른 배치는 계정 화면 디자인 결정 4~7절 그대로다. 아래는 구현에 필요한 것만 적는다.
- **틀** (`AuthShell`): 900px 이상은 왼쪽 그림, 오른쪽 폼(반반). 899px 이하는 그림이 위쪽 띠이고 폼이 그 위로 겹친다. 탭은 없다. 로고 줄(파비콘 + 워드마크)의 오른쪽에 `ThemeToggle`을 둔다. 왼쪽 그림은 이 계획에서 지식 그래프 한 장과 문구("학교 소식, 물어보면 찾아 드려요" / "공지와 행사가 이어진 지식에서 근거와 함께 답해요.")다. 3D 지도 장과 7초마다 바뀌는 것은 계획 4에서 더한다.
- **로그인** `/login`: 제목 "로그인", 설명 "세종대 포털 계정으로 로그인해요.", 입력 "학번"(숫자, 안내 글 "학번 8자리")·"포털 비밀번호", 버튼 "로그인하기", 안내 "비밀번호는 학생 확인에만 쓰고 저장하지 않아요."
  - 오류는 버튼 위 한 군데(`role="alert"`)에 서버의 `message`를 그대로 보인다. 학번이 숫자 8자리가 아니거나 비밀번호가 비었으면 보내지 않고 같은 자리에 "학번 8자리를 확인해 주세요." / "포털 비밀번호를 입력해 주세요."를 보인다.
  - 한 번 틀리면(`WRONG_CREDENTIALS`를 받으면) 바로 사람 확인 위젯을 폼 안에 띄운다. 다음 제출부터 서버가 요구하기 때문이다. `CAPTCHA_REQUIRED`를 받았을 때도 띄운다.
  - 틀린 뒤에는 비밀번호 칸을 비우고 초점을 그 칸에 둔다.
  - `NEXT_PUBLIC_TURNSTILE_SITE_KEY`가 비어 있으면 위젯 자리에 "사람이에요" 버튼을 그리고 누르면 토큰 `ok`를 보낸다(가짜 CAPTCHA용). 운영에서는 `server`가 가짜 CAPTCHA를 거부하므로 이 버튼으로는 로그인할 수 없다.
- **온보딩** `/onboarding`: 주소 하나 안의 세 단계와 끝 화면이다. `ticket`, 고른 분야, 적은 글은 화면 상태에만 둔다(주소와 `localStorage`에 넣지 않는다). 새로 고치면 `/login`으로 간다. 위의 `StepBar`(세 칸)와 아래 버튼 묶음은 단계가 바뀌어도 제자리에 있다.

"관심 분야"와 "하고 싶은 일" 사이에 "더 알려 주기"가 더해졌다(설계 2의 14절, 2026-12-21 결정). 화면은 이미 그렇게 만들었고, 그 값을 저장하는 일과 동의 항목은 계획 5 Task 2에서 한다. 아래 표는 이 계획이 맡는 나머지 단계다.

| 단계 | 제목 / 설명 | 내용 | 버튼 |
|---|---|---|---|
| 1 동의 | "반가워요. 이 정보를 저장해도 될까요?" / "포털에서 받은 정보예요. 소식을 맞춰 보여 드리는 데만 써요." | 서버가 준 `items`(포털 항목의 키)를 `web/lib/profileItems.ts`의 한글 이름으로 바꿔 " · "로 이어 적는다(`name` → "이름", `email` → "이메일", `phoneNumber` → "전화번호", `classicReading` → "고전독서 인증 현황" 등). 표에 없는 키는 빼지 않고 키 그대로 적는다(저장하는 것을 숨기지 않는다) | "동의하고 계속하기", "동의하지 않고 나가기" |
| 2 관심 분야 | "어떤 소식이 궁금해요?" / "하나만 골라도 돼요." | `GET /api/interests`의 11개를 아이콘 타일(`<button aria-pressed>`)로. 여섯 개 먼저, "다른 분야 더 보기"로 나머지 | "이전", "다음"(고르기 전에는 못 누름. 고르면 "2개 골랐어요 · 다음") |
| 3 하고 싶은 일 | "어떤 일을 하고 싶어요?" / "적어 두면 맞는 소식을 먼저 챙겨 드려요." | 입력 한 줄, 이름 "하고 싶은 일", 100자, 안내 글 "예: 백엔드 개발자" | "이전", "다음", "건너뛰기" |
| 끝 | "준비됐어요" / "(먼저 고른 분야) 소식부터 챙겨 드릴게요." | 폼 칸이 걷히고 그림이 화면 전체로 커진다 | "시작하기"(홈으로) |

  - "동의하지 않고 나가기"는 `POST /api/auth/signup`에 `agreed: false`를 보내고 `/login`으로 간다.
  - 3단계의 "다음"이나 "건너뛰기"에서 `POST /api/auth/signup`에 `{ticket, agreed: true, interests, careerGoal}`을 보낸다. 성공하면 끝 화면을 보인다. 표가 만료됐으면(410) 서버의 `message`를 보이고 `/login`으로 간다.
  - 분류의 순서, 한글 이름, 아이콘은 `web/lib/interests.ts`에 둔다. 서버가 모르는 코드를 주면 그 타일은 그리지 않는다.
- 비밀번호 입력은 `type="password"`, `autocomplete="current-password"`. 입력마다 `<label>`이 있다.
- 서버가 준 글(`items`, `message`, 이름)은 글자로만 넣는다.
- 움직임(폼이 밀려 들어옴 0.6초, 끝 화면에서 그림이 커짐 0.6초)은 계정 화면 디자인 결정 5절의 값이고, 움직임을 줄이도록 설정한 기기에서는 끈다.
- 끝 화면의 밤 글자 규칙(계정 화면 디자인 결정 6절)은 지도 장이 생기는 계획 4에서 넣는다.

- [ ] **Step 1: E2E 테스트를 쓴다**

```ts
test('처음 온 학생이 세 단계와 끝 화면을 거쳐 홈에서 이름을 본다', async ({ page }) => {
  await page.goto('/'); await expect(page).toHaveURL(/\/login$/);
  await page.getByLabel('학번').pressSequentially('20000001');
  await page.getByLabel('포털 비밀번호').pressSequentially('pw');
  await page.getByRole('button', { name: '로그인하기' }).click();
  await expect(page.getByRole('heading', { name: /반가워요/ })).toBeVisible();
  await page.getByRole('button', { name: '동의하고 계속하기' }).click();
  await page.getByRole('button', { name: '장학금' }).click();
  await page.getByRole('button', { name: '1개 골랐어요 · 다음' }).click();
  await page.getByLabel('하고 싶은 일').pressSequentially('백엔드 개발자');
  await page.getByRole('button', { name: '다음', exact: true }).click();
  await expect(page.getByText('장학금 소식부터 챙겨 드릴게요.')).toBeVisible();
  await page.getByRole('button', { name: '시작하기' }).click();
  await expect(page.getByText('테스트학생1')).toBeVisible();
  await page.reload(); await expect(page.getByText('테스트학생1')).toBeVisible();   // 세션이 유지된다
});
test('관심 분야를 고르기 전에는 다음을 누를 수 없다', ...);              // disabled, 고르면 이름이 "1개 골랐어요 · 다음"
test('더 보기를 누르면 분야 타일이 6개에서 11개가 된다', ...);
test('하고 싶은 일을 건너뛰어도 가입된다', ...);                        // "건너뛰기" → 끝 화면
test('동의하지 않고 나가면 로그인 화면으로 돌아가고 다시 오면 또 동의부터다', ...);
test('온보딩에서 새로 고치면 로그인 화면으로 간다', ...);
test('틀린 비밀번호는 안내 문구를 보이고 비밀번호 칸이 비며, 바로 사람 확인이 뜬다', ...);
test('잠긴 계정은 포털 비밀번호 재설정 안내를 본다', ...);              // 학번 20000003
test('포털 장애 때는 연결 실패 안내를 본다', ...);                       // 학번 20000004
test('탈퇴하면 로그인 화면으로 가고, 다시 로그인하면 동의부터다', ...);
test('온보딩의 주소에 표가 들어 있지 않다', async ({ page }) => { ... expect(page.url()).not.toContain('ticket'); });
test('동의 화면의 저장 항목이 한글 이름으로 보인다', ...);                // "이메일", "전화번호"가 보이고 "phoneNumber"는 없음
test('390x844와 360x640에서 로그인하기 버튼이 첫 화면 안에 있다', ...);   // 버튼 아래 끝 y < 화면 높이
// theme.spec.ts (로그인 화면에서)
test('해·달 버튼을 누르면 보기가 바뀌고 새로 고쳐도 남는다')        // html의 data-seed-color-mode, 버튼 이름
test('기기가 어둡게 설정이면 처음부터 어둡게 보인다')              // colorScheme: 'dark'로 열기
test('움직임 줄이기에서는 지식 그래프가 멈춰 있다')                // reducedMotion: 'reduce', 0.5초 사이 점 위치가 같음. 켜지 않으면 움직이는 것도 본다
```

- [ ] **Step 2: 실패를 확인한다** — Run: `docker compose up -d --build && cd web && npx playwright test`
- [ ] **Step 3: 화면을 구현한다**
- [ ] **Step 4: 통과를 확인한다** — Expected: 16 passed (`login.spec.ts` 13, `theme.spec.ts` 3)
- [ ] **Step 5: 시안과 나란히 본다.** 1280px와 390px에서 로그인, 온보딩 세 단계, 끝 화면을 시안 `account-v19.html`과 견주고 다른 곳을 `README.md`의 "완료 확인"에 적는다.
- [ ] **Step 5-1: 접속 주소가 제대로 세어지는지 본다.** `local`에서 브라우저로 한 번 틀리게 로그인한 뒤 `personal.auth_attempts`의 `client_address`가 `web` 컨테이너의 주소가 아니라 브라우저 쪽 주소인지 본다. `web` 컨테이너 주소가 찍히면 모든 학생이 한 주소로 세어져 하루 20번에 다 같이 막히므로, `web/proxy.ts`(또는 Route Handler)에서 `X-Forwarded-For`를 붙여 넘기도록 고치고 다시 본다.
- [ ] **Step 6: `scripts/check.sh`를 쓴다.** 순서대로 돌리고 하나라도 실패하면 멈춘다(`set -euo pipefail`): 로컬 볼륨 비우기(`docker compose down -v`) → compose 올리기 → `ai` 경계 테스트 → `server` 전체 테스트 → `web` E2E. 볼륨을 비우는 까닭: 가짜 학번의 "처음 온 학생", 하루 로그인 시도 횟수, 하루 질문 횟수가 DB에 쌓여서 같은 날 두 번 돌리면 검사가 깨진다. 그래서 E2E는 늘 이 스크립트로 돌리고, `web`만 따로 돌릴 때도 먼저 볼륨을 비운다. 이 스크립트는 `local` 설정에서만 돈다.
- [ ] **Step 7: 전체를 확인한다** — Run: `./scripts/check.sh` / Expected: 마지막 줄 `ALL CHECKS PASSED`, 종료 코드 0
- [ ] **Step 8: `README.md`에 실행 방법, 고른 버전, 가짜 학번 대본, 환경 변수 표를 적는다**
- [ ] **Step 9: 바뀐 파일을 확인한다**

---

## 사람이 직접 할 일

이 계획의 자동 검증은 모두 가짜 인증기로 돈다. 아래는 만드는 쪽이 대신할 수 없다.

1. **Cloudflare Turnstile 키 발급.** 사이트 키와 비밀 키를 `.env`에 넣는다. 키가 없으면 `local`은 가짜 CAPTCHA로 돈다.
2. **실제 포털 확인 한 번.** `sejongcampus.auth.portal=real`로 띄우고 본인 학번과 맞는 비밀번호로 가입까지 해 본다. 틀린 비밀번호는 넣지 않는다. 이때 `portal_profile`에 실제로 무엇이 담기는지 보고, 동의 화면의 항목 목록이 그것과 같은지 확인한다.
3. **PRD 원본을 `docs/PRD.md`에 넣기.**

## 이 계획이 정한 값 (설계 문서에 없던 것)

| 값 | 정한 내용 | 이유 |
|---|---|---|
| 접속 주소당 하루 총량 | 20회 | 설계는 "총량을 둔다"까지만 정함 |
| 학기 경계 | 3월 1일, 9월 1일 0시 (Asia/Seoul) | 설계는 "학기 말까지"만 정함 |
| 동의 표 수명 | 30분 | 인증 결과를 메모리에 오래 두지 않으려고 짧게 둔다. 10분이었는데 온보딩에 "더 알려 주기"가 더해져 늘렸다. **[제안, 2026-12-22]** |
| CAPTCHA 제공자 | Cloudflare Turnstile | 설계는 "사람 확인"까지만 정함 |
| 학번 모양 | 서버는 숫자 6~10자리, 화면은 8자리로 안내 | 정확한 자릿수는 확인하지 못함. 화면 안내는 시안을 따랐다 |
| 온보딩의 단계 | 주소 하나(`/onboarding`) 안의 화면 상태 | 동의 표를 주소에 넣지 않으려고 |
| 주소 총량에 막힌 문구 | 계정 3번과 다른 문구 | 3번을 안 쓴 학생에게 "3번을 모두 썼어요"가 나가지 않게 |
| `web`이 `server`를 부르는 길 | Next.js `rewrites` | 브라우저가 한 주소만 부르면 쿠키와 `Origin` 검사가 단순해진다 |
| 가입 요청을 보내는 때 | 3단계를 마칠 때 한 번 | 서버 API를 바꾸지 않으려고. 동의 표 수명 30분 안에 모든 단계를 마쳐야 한다 |
| 로그인 왼쪽 그림 | 이 계획에서는 지식 그래프 한 장 | 3D 지도는 건물 자료가 생기는 계획 4에서 더한다 |
| `GET /api/me`의 `sessionExpiresAt` | 세션이 끝나는 시각 | 내 정보의 "로그인 ○년 ○월 ○일까지 유지돼요"에 쓴다. 0시에 끝나는 값이라 화면은 하루 앞 날짜를 적는다 |
| 동의 화면의 항목 이름 | 서버는 포털 항목의 키를 주고 화면이 한글 이름으로 바꾼다 | 서버의 동의 기록(`consents.items`)을 바꾸지 않으려고 |
| 사람 확인이 뜨는 때 | 한 번 틀린 응답을 받자마자 | 시안이 그렇다. 서버가 알려 줄 때까지 기다리면 한 번 헛돈다 |
| E2E를 돌리기 전 | 로컬 볼륨을 비운다 | 가입 여부와 하루 횟수가 DB에 남아서 |
| 세션 방식 | 무작위 토큰 + DB의 `sessions` 표 | 탈퇴·로그아웃 때 바로 끊을 수 있음 |
| 저장에서 빼는 것 | `rawHtml`, `rawJson` | 화면 원문이라 항목을 동의 화면에 나열할 수 없음 |
