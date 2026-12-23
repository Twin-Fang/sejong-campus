# Delivery And Review

- 모든 작업은 예외 없이 이슈 단위로 한다. 이슈 헬퍼가 댓글로 제안하는 브랜치 이름(`YYYYMMDD_#N_제목`)과 커밋 메시지를 그대로 쓴다. `#`가 있으므로 셸에서는 따옴표로 감싼다.
- 구현 중간중간 이슈 코멘트에 증거(스크린샷, 실행 로그, 실행한 명령과 PASS/FAIL, CI 링크)를 남긴다. 확인하지 못한 것도 적는다.
- 이슈가 끝날 때마다 `/pro-report`로 보고서를 작성해 이슈 코멘트로 올린 뒤 이슈를 닫는다. 증거와 보고서가 없는 이슈는 닫지 않는다.
- 이슈 작업은 브랜치를 체크아웃하지 않고 워크트리에서 한다. 위치는 저장소 옆 `sejong-campus-worktrees/issue-N`이고 `origin/develop`에서 만든다. gitignore된 설정 파일은 필요한 것만 복사한다.
- 이슈, PR, 커밋 설명은 한국어로 쓴다.
- commit, push, PR, 브랜치 생성은 사용자가 지시할 때만 한다. 스테이징은 `git add <경로>`다. `.gitignore`로 제외된 파일은 제외된 상태를 존중한다.
- 커밋 메시지는 `이슈제목 : 타입 : 변경 설명 이슈URL` 형식이다. 타입은 `feat`, `fix`, `refactor`, `docs`, `chore`, `perf`, `ci`, `design` 중에서 고른다. 타입이 릴리스 버전을 정한다(`feat`는 minor, 그 외는 patch).
- 브랜치 흐름은 `develop`(작업) → `main`(배포)이다. 이슈 브랜치는 `develop`에서 만들고 PR 대상도 `develop`이다. 릴리스 PR은 `/pro-changelog-deploy`로 만든다.
- `main`에 들어가는 것은 곧 배포이고 릴리스다. 사용자가 그 순간 명시했을 때만 push하거나 병합한다.
- 배포가 실패하면 revert PR로 되돌린다.
