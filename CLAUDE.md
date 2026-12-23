# CLAUDE.md

이 파일은 진입점이며, 상세 규칙은 `.claude/rules/*.md`에 있습니다. 작업 시작 전 아래 파일들을 읽고 진행하세요.

- `.claude/rules/00-project-overview.md`: 목적(해커톤, 최소 코드로 빠른 구현), 작업 원칙, 문서와 결정의 기준
- `.claude/rules/10-architecture-and-boundaries.md`: 저장소 영역 구분(frontend, backend)과 경계
- `.claude/rules/20-team-conventions.md`: 네이밍, 코드 원칙, 프론트엔드 공통 원칙, 환경 변수와 시크릿
- `.claude/rules/30-testing-and-verification.md`: 검증 원칙. 테스트는 도입하지 않음(전역 TDD·80% 규칙을 대체)
- `.claude/rules/40-delivery-and-review.md`: 이슈 단위 작업, 브랜치·커밋·PR, 배포, 사용자 영역, 보고서

## 문서 운영

- 규칙 문서에는 변하지 않는 공통 원칙만 둔다. 스택 버전, 폴더·패키지 상세 구조, 도메인 상세, 포트·호스트 같은 값은 적지 않는다.
- 위 값과 구조는 각 이슈 구현 전 브레인스토밍에서 사용자와 정한다. 원천은 코드이고, 문서와 코드가 어긋나면 코드가 맞다.
- 구조 규칙은 `10-architecture-and-boundaries.md`에 두며, 구조를 정하는 이슈에서 사용자와 합의한 뒤에만 추가하거나 바꾼다.
- 이 프로젝트 규칙이 전역 규칙(`~/.claude`)과 충돌하면 이 프로젝트 규칙이 우선한다.

## 절대 금지

- force 계열 git 명령(`--force`, `git add -f`, `reset --hard`, `branch -D`, `--no-verify` 등). 사용자가 그 순간 그 명령을 명시적으로 지시했을 때만 예외다.
- 사용자 지시 없는 commit, push, PR, 브랜치 생성, 병합. `main`에 들어가는 것은 곧 배포다.
- `git add -A`, `git add .`. 스테이징은 경로를 지정한다.
- 시크릿(키, 토큰, 비밀번호, 인증서)의 커밋과 노출.
- `[skip ci]` 커밋 메시지, `v*` 태그 수동 생성, `gh release create`, `gh workflow run`, 로컬에서 서버로의 직접 배포.
- DB 초기화·drop·truncate·볼륨 삭제. 필요하면 원인과 절차만 안내한다.
- projectops가 관리하는 파일(`.github/scripts/*`, `.github/.projectops/*`, `version.yml`의 버전 값)의 수정. 워크플로우 수정은 사용자 승인 후에만 한다.
- 요청 범위 밖 수정, 불확실한 것의 임의 결정. 불확실하면 묻는다.
