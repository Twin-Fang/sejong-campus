# Delivery And Review

## Issue-based work

- 모든 변경은 이슈에서 시작한다. 이슈는 `.github/ISSUE_TEMPLATE`의 템플릿으로 만든다.
- 이슈를 만들면 이슈 헬퍼가 댓글로 브랜치 이름(`YYYYMMDD_#N_제목`)과 커밋 메시지를 제안한다. 이 제안을 그대로 쓴다. `#`가 있으므로 셸에서는 따옴표로 감싼다.
- 브랜치는 이슈 하나에 하나다. 작업이 이슈 범위를 넘으면 새 이슈를 만든다.
- 이슈, PR, 커밋 설명, 보고서는 한국어로 쓴다. 템플릿과 봇 문구의 언어도 한국어(`version.yml`의 `language: ko`)다. 식별자는 영어다(`20-team-conventions.md`).

## Git

- commit, push, PR, 브랜치 생성은 사용자가 지시할 때만 한다(스킬이 시켜도 마찬가지다). force 계열 금지는 `CLAUDE.md`의 절대 금지를 따른다.
- 스테이징은 `git add <경로>`다. `.gitignore`로 제외된 파일은 제외된 상태를 존중하고, 추적이 필요해 보이면 사용자에게 먼저 묻는다.
- 커밋 메시지는 projectops 형식을 따른다: `이슈제목 : 타입 : 변경 설명 이슈URL`. 이슈 헬퍼가 제안한 문장을 쓰고 설명 부분을 채운다.
- 타입은 `feat`, `fix`, `refactor`, `docs`, `test`, `chore`, `perf`, `ci`, `design` 중에서 고른다. 타입이 릴리스 버전 증가를 결정한다(`feat`는 minor, `!` 표기는 major, 그 외는 patch).

## Branches and pull request

- 브랜치 흐름은 `develop`(작업) → `main`(배포)이다. 이슈 브랜치는 `develop`에서 만들고 PR 대상도 `develop`이다.
- `develop` → `main` 릴리스 PR은 `/pro-changelog-deploy`로 만든다.
- PR 본문은 `.github/PULL_REQUEST_TEMPLATE.md`를 따르고, 연결된 이슈 링크를 포함한다. 화면 변경은 스크린샷을 첨부한다.
- PR 전에 변경 범위, 시크릿 노출 여부, 요구사항 충족을 확인한다. 시크릿 노출이나 요청 범위 밖 수정이 있으면 병합하지 않는다.

## Deploy and release

- `main`에 들어가는 것은 곧 배포이고 릴리스다. 버전, 태그, 체인지로그가 자동으로 만들어진다. 문서만 바꿔도 마찬가지다.
- 그래서 `main`에는 사용자가 그 순간 명시적으로 지시할 때만 push하거나 병합한다.
- `main` 반영 후 자동 버전 커밋이 생긴다. 추가 작업 전에 `git fetch`로 가져온다.
- 배포 직후 기동이나 헬스체크가 실패하면 이전 커밋을 되돌리는 revert PR로 롤백한다.
- 배포 경로를 우회하지 않는다(로컬에서 서버로의 직접 배포, 수동 태그, 수동 릴리스 금지).

## Responsibilities outside the code

- Secret 등록, 도메인, TLS 인증서, 서버 설정, DB 생성, SSH 키는 사용자가 처리한다.
- Claude는 해당 작업이 필요해지는 시점에 무엇이 필요한지만 알린다.
- projectops 설치와 재실행은 사용자가 한다.

## Report and issue completion

- 이슈 작업이 끝나면 아래 순서로 마무리한다.
  1. `/pro-report`로 보고서를 만들어 이슈에 올린다.
  2. `/pro-github`의 `finish-issue`로 `status: done`으로 바꾸고 이슈를 닫는다.
- 보고서까지 끝난 이슈만 닫는다. 작업이 남았으면 닫지 않고 `status: in progress`를 유지한다.
- 보고서에 포함할 내용: 변경 목적, 변경 파일, 위험 요소, 검증 결과(명령과 PASS/FAIL), 남은 이슈. 작성자와 작성일 필드는 넣지 않는다. 민감 정보는 `{TOKEN}`, `{API_KEY}`, `{PASSWORD}`로 가린다.
