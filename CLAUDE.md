# CLAUDE.md

작업 전에 `.claude/rules/*.md`를 읽고 따른다.

- `00-project-overview.md`: 목적, 작업 원칙
- `20-team-conventions.md`: 코드 원칙, 시크릿
- `40-delivery-and-review.md`: 이슈, 브랜치, 커밋, PR, 배포

## 절대 금지

- force 계열 git 명령(`--force`, `git add -f`, `reset --hard`, `branch -D`, `--no-verify` 등). 사용자가 그 순간 명시했을 때만 예외다.
- CI가 통과하지 않은 PR의 병합, 다른 사람이 만든 PR의 병합, `main`으로 직접 push. `main`에는 릴리스 PR로만 들어간다.
- 사용자가 요청하지 않은 `main` 릴리스 PR의 생성과 병합. `main` 병합은 곧 배포다.
- `git add -A`, `git add .`. 스테이징은 경로를 지정한다.
- 시크릿(키, 토큰, 비밀번호)의 커밋과 노출.
- 수동 태그, `gh release create`, `gh workflow run`, 로컬에서 서버로의 직접 배포.
- projectops 관리 파일(`.github/scripts/*`, `.github/.projectops/*`, `version.yml` 버전 값) 수정. 워크플로우는 사용자 승인 후에만 수정한다.
- 늘 쓰는 Docker 컨테이너(`postgres`, `mongodb`, `redis`)와 그 이미지, 자료의 삭제나 중지, `docker ... prune`. 직접 만든 것만 이름을 지정해 지운다.
- 요청 범위 밖 수정, 불확실한 것의 임의 결정. 불확실하면 묻는다.

## 이슈 기록 (예외 없음)

- 모든 작업은 이슈 단위로 한다. 구현, 시안, 확인이 하나 끝날 때마다 사용자에게 보고하기 전에 이슈 댓글로 증거를 남긴다. 에이전트에게 맡긴 일도 직접 확인한 뒤 남긴다.
- 시안은 이 컴퓨터에서만 열리는 주소 대신 캡처를 이슈 본문에 넣는다.
- 이슈가 끝나면 `/pro-report` 보고서를 올린 뒤 닫는다.
- `develop`에 병합한 뒤에는 그 작업에서 쓴 워크트리, 브랜치, 켜 둔 프로그램, Docker 컨테이너와 볼륨과 이미지, 캐시, 임시 파일을 요청이 없어도 정리한다. 방법은 `40-delivery-and-review.md`를 따른다.

## 확인 없이 진행

- 이슈 작업의 브랜치 생성, commit, push, `develop` PR과 병합은 단계마다 묻지 않고 이어서 한다. `develop` 병합에서 멈추고, `main` 배포는 사용자가 요청할 때만 한다. 조건은 `40-delivery-and-review.md`를 따른다.

이 프로젝트 규칙이 전역 규칙(`~/.claude`)과 충돌하면 이 프로젝트 규칙이 우선한다.
