# CLAUDE.md

작업 전에 `.claude/rules/*.md`를 읽고 따른다.

- `00-project-overview.md`: 목적, 작업 원칙
- `20-team-conventions.md`: 코드 원칙, 시크릿
- `40-delivery-and-review.md`: 이슈, 브랜치, 커밋, PR, 배포

## 절대 금지

- force 계열 git 명령(`--force`, `git add -f`, `reset --hard`, `branch -D`, `--no-verify` 등). 사용자가 그 순간 명시했을 때만 예외다.
- 사용자 지시 없는 commit, push, PR, 브랜치 생성, 병합. `main`에 들어가는 것은 곧 배포다.
- `git add -A`, `git add .`. 스테이징은 경로를 지정한다.
- 시크릿(키, 토큰, 비밀번호)의 커밋과 노출.
- 수동 태그, `gh release create`, `gh workflow run`, 로컬에서 서버로의 직접 배포.
- projectops 관리 파일(`.github/scripts/*`, `.github/.projectops/*`, `version.yml` 버전 값) 수정. 워크플로우는 사용자 승인 후에만 수정한다.
- 요청 범위 밖 수정, 불확실한 것의 임의 결정. 불확실하면 묻는다.

이 프로젝트 규칙이 전역 규칙(`~/.claude`)과 충돌하면 이 프로젝트 규칙이 우선한다.
