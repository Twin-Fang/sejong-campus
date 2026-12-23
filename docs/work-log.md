# 작업 기록 모음 (발표용)

**기준:** 2026-12-23 21:15, 운영 v0.32.2. 5-1의 수집 수치는 21:13에 잰 값입니다.

이 문서 하나로 발표 자료([#89](https://github.com/Twin-Fang/sejong-campus/issues/89))와 시연 영상([#90](https://github.com/Twin-Fang/sejong-campus/issues/90))을 만들 수 있게, 모든 이슈의 결과와 수치를 모았습니다. 이슈를 마무리하며 보고서를 올린 뒤 이 문서에 반영합니다.

**표시:** 🟢 운영에서 확인 · 🟡 로컬이나 실험에서만 확인 · 🔴 아직 안 됨

**목차:** 1 한 장 요약 · 2 문제 · 3 기능 · 4 동작 방식 · 5 핵심 수치 · 6 문제 해결 이야기 · 7 설계 결정 · 8 화면 자료 · 9 말하면 안 되는 것 · 10 예상 질문 · 11 발표 전 할 일 · 12 이슈별 기록

---

## 1. 한 장 요약

- **서비스:** 세종캠퍼스. 흩어진 세종대 공지를 모아, 물어보면 출처와 함께 답하고 나에게 맞는 공지를 골라 준다.
- **주제:** "일상 속 시간과 자원의 낭비를 줄여라" → 공지를 찾아다니는 시간과, 몰라서 놓치는 기회를 줄인다.
- **주소:** https://www.sejong-campus.chuseok22.com

| 발표에서 가장 강한 숫자 | 값 | 상태 |
|---|---|---|
| 모은 공지 | 23,216건 (게시판 74곳과 링커리어, 수집 계속 진행 중) | 🟢 |
| 답변 모델 정답률 (정답 공지를 준 조건) | 42문항 중 42개, 다시 실행하면 41개 | 🟡 |
| 날짜 조건 질문에서 답에 나온 정답 | 41건 중 4건 → **35건** | 🟡 |
| 홈에 보일 공지를 바르게 고른 비율 | 75건 중 43건 → **73건** | 🟢 |
| 질문 1개 비용 | 약 $0.026 (Opus의 절반) | 🟡 계산값 |

### 심사 항목별로 쓸 내용

| 심사 항목 | 쓸 근거 | 아직 비어 있는 것 |
|---|---|---|
| 주제 적합성 | 게시판 88곳을 돌아보는 일을 질문 한 번으로 바꿈 | **줄어든 시간을 잰 숫자** |
| 참신성 | 날짜 조건까지 이해하는 검색, 문장마다 출처, 근거가 있는 자격 판정 | **기존 서비스와 비교한 결과** |
| 문제 의식 | 게시판 88곳, 공지 약 24,853건 | **팀 밖 학생의 의견** |
| 구현, 적용 | 운영 중인 서비스, 실제 공지, 벤치마크 | 심사위원이 직접 질문해 볼 방법 |

가상 심사([#106](https://github.com/Twin-Fang/sejong-campus/issues/106), 12/23 13:14, v0.7.0, 발표 자료 없이)는 100점 중 37.5점이었습니다. 부족한 점을 찾는 내부 진단용이므로 발표에는 쓰지 않습니다.

---

## 2. 문제

- 공지가 본교, 대학원, 학과 등 **게시판 88곳**에 흩어져 있다. 공지는 모두 **약 24,853건**이다. ([#5](https://github.com/Twin-Fang/sejong-campus/issues/5), [#48](https://github.com/Twin-Fang/sejong-campus/issues/48), [#72](https://github.com/Twin-Fang/sejong-campus/issues/72))
- 모든 학생에게 똑같이 보여서, 내가 지원할 수 있는지 직접 읽고 골라내야 한다.
- 원문도 헷갈린다. 벤치마크를 만들며 실제 공지에서 찾은 예입니다. ([#79](https://github.com/Twin-Fang/sejong-campus/issues/79), [#149](https://github.com/Twin-Fang/sejong-campus/issues/149))
  - 이미 12/17에 열린 특강의 신청 마감이 12/26으로 적혀 있음
  - 합격자 발표 연도가 2027년인데 2026년으로 적혀 있음
  - 교환학생 모집의 국문 마감(12/25)과 영문 마감(12/24)이 다름

> 88곳은 우리가 고른 수집 대상이고, 24,853건은 게시판 목록에서 센 어림값입니다. "직접 세었다"고 출처를 밝힙니다.

---

## 3. 기능

| 기능 | 하는 일 | 상태 | 이슈 |
|---|---|---|---|
| 공지 수집 | 게시판을 주기적으로 읽어 본문까지 저장. 최근 6개월 글부터 모음 | 🟢 전체 수집은 진행 중 | [#5](https://github.com/Twin-Fang/sejong-campus/issues/5) [#48](https://github.com/Twin-Fang/sejong-campus/issues/48) [#72](https://github.com/Twin-Fang/sejong-campus/issues/72) |
| 질문 답변 | 문장마다 출처 번호를 달고, 근거가 없으면 찾지 못했다고 답함 | 🟢 | [#6](https://github.com/Twin-Fang/sejong-campus/issues/6) [#133](https://github.com/Twin-Fang/sejong-campus/issues/133) |
| 교수·연구실 찾기 | 이름으로 연구실 위치를, 관심 분야로 맞는 교수를 찾음 | 🟢 연구실 호수는 원문과 대조하지 않음 | [#122](https://github.com/Twin-Fang/sejong-campus/issues/122) |
| 외부 공모전 | 링커리어 공모전도 질문으로 찾음. 데이콘은 모집 중인 대회가 없어 0건 | 🟢 저장(348건) · 🟡 답변 | [#108](https://github.com/Twin-Fang/sejong-campus/issues/108) |
| 홈 | 오늘 마감, 지금 신청할 수 있는 공지, 학사일정 | 🟢 | [#32](https://github.com/Twin-Fang/sejong-campus/issues/32) [#35](https://github.com/Twin-Fang/sejong-campus/issues/35) [#76](https://github.com/Twin-Fang/sejong-campus/issues/76) |
| 지원 자격 판정 | 가능 / 확인 필요 / 대상 아님을 원문 근거와 함께 보여 줌 | 🟢 | [#75](https://github.com/Twin-Fang/sejong-campus/issues/75) [#77](https://github.com/Twin-Fang/sejong-campus/issues/77) |
| 맞춤 추천 | 관심 분야, 지원 조건, 마감으로 학교 공지를 추천 | 🟢 운영에서 추천 5건이 나옴([중간 결과](https://github.com/Twin-Fang/sejong-campus/issues/151#issuecomment-7982068844)). 추천이 알맞은지는 로컬에서만 확인 | [#7](https://github.com/Twin-Fang/sejong-campus/issues/7) |
| 외부 공모전 추천 | 전공, 희망 진로와 뜻이 가까운 공모전 5건 | 🟢 운영에서 추천이 나오고, 확인한 3건의 마감일이 원문과 같음([확인 기록](https://github.com/Twin-Fang/sejong-campus/issues/151#issuecomment-7984599571)) | [#7](https://github.com/Twin-Fang/sejong-campus/issues/7) [#157](https://github.com/Twin-Fang/sejong-campus/issues/157) |
| 캠퍼스 지도 | 공지에서 읽은 행사를 3D 건물에 표시 | 🟢 행사 2건, 건물 8곳 | [#23](https://github.com/Twin-Fang/sejong-campus/issues/23) [#78](https://github.com/Twin-Fang/sejong-campus/issues/78) |
| 역량 점수 비교 | 두드림 9개 역량을 평균과 비교 | 🟢 상위 %는 회원 5명부터라 🟡. 평균은 우리 회원 점수로 계산([#169](https://github.com/Twin-Fang/sejong-campus/issues/169)) | [#140](https://github.com/Twin-Fang/sejong-campus/issues/140) |
| 저장, 내 정보 | 공지 저장, 평점과 어학 점수 입력 | 🟢 | [#27](https://github.com/Twin-Fang/sejong-campus/issues/27) [#74](https://github.com/Twin-Fang/sejong-campus/issues/74) |
| 로그인 | 학교 포털 계정. 비밀번호는 저장하지 않음 | 🟢 | [#4](https://github.com/Twin-Fang/sejong-campus/issues/4) [#37](https://github.com/Twin-Fang/sejong-campus/issues/37) |
| 관리자 | 모델, 지침, 질문 횟수를 재배포 없이 변경, 이력과 되돌리기 | 🟡 | [#49](https://github.com/Twin-Fang/sejong-campus/issues/49) [#50](https://github.com/Twin-Fang/sejong-campus/issues/50) [#110](https://github.com/Twin-Fang/sejong-campus/issues/110) |
| 관리자 지도 행사 | 지도에서 행사를 빼고 건물을 수정 | 🟢 | [#142](https://github.com/Twin-Fang/sejong-campus/issues/142) |
| 의심 공지 확인 | 마감일이나 분야가 의심되는 공지를 고침 | 🟢 운영에서 3건을 처리해 확인([기록](https://github.com/Twin-Fang/sejong-campus/issues/151#issuecomment-7983213214)) | [#83](https://github.com/Twin-Fang/sejong-campus/issues/83) [#84](https://github.com/Twin-Fang/sejong-campus/issues/84) |
| 개인정보 유출 방지 (AI DLP) | 질문 속 개인정보를 외부 AI로 보내기 전에 가림 | 🟢 운영에서 전화번호와 학번이 가려져 저장됨([배포 확인](https://github.com/Twin-Fang/sejong-campus/issues/81#issuecomment-7987239952)). 탐지율은 🟡 테스트에서 134개 중 133개([결과](https://github.com/Twin-Fang/sejong-campus/issues/81#issuecomment-7985523654)) | [#81](https://github.com/Twin-Fang/sejong-campus/issues/81) |

---

## 4. 동작 방식

```mermaid
flowchart LR
    A["학교 게시판 88곳<br/>링커리어, 교수진 페이지"] --> B["Python 워커<br/>수집, 분석, 임베딩"]
    B --> C["Spring 서버"]
    C --> D[("PostgreSQL<br/>pgvector")]
    E["학생 화면<br/>Next.js"] --> C
    F["관리자 화면"] --> C
    B --> G["SUH-AI<br/>임베딩"]
    B --> H["Claude API<br/>답변, 분석"]
```

**질문이 답이 되기까지**

```mermaid
flowchart LR
    Q(["이번 주 마감 장학금 알려줘"]) --> V["뜻이 가까운 공지<br/>벡터 검색"]
    Q --> N["기간과 분야 읽기<br/>Haiku 5.5"]
    N --> S["마감일과 분야로<br/>DB 검색"]
    V --> M["합치기"]
    S --> M
    M --> L["답변 생성<br/>Sonnet 5.6"]
    L --> R(["문장마다 출처가 달린 답"])
```

- **역할:** 워커는 AI와 수집, Spring은 DB와 API를 맡는다. DB는 Spring만 접근한다.
- **기술:** Next.js 16, React 19, Spring Boot 4.1(Java 21), Python 3.13(FastAPI), PostgreSQL과 pgvector
- **배포:** `main`에 들어가면 GitHub Actions가 화면, 서버, 워커를 배포한다. 워커가 켜지지 않으면 이전 버전으로 돌아간다.

---

## 5. 핵심 수치

### 5-1. 데이터 (🟢 운영 API, 12/23 21:13)

| 항목 | 값 |
|---|---|
| 저장한 자료 | 23,216건 (학교 공지 22,369건, 링커리어 847건) |
| 임베딩 완료 | 23,209건 (99.97%, 7건은 아직) |
| 저장이 시작된 게시판 | 88곳 중 74곳 |
| 전체 목표 대비 | 약 90% (학교 공지 약 24,853건 기준) |
| 가장 오래된 일반공지 | 2009-11-17 |
| 지금 신청할 수 있는 공지 / 오늘 마감 | 49건 / 0건 (마감 시각이 지난 공지는 빠짐. 낮에는 오늘 마감이 3건) |
| 교수 정보 | 616명, 학과 55곳 |

**수집이 늘어난 과정** (발표 그래프로 쓸 수 있음)

| 시각 | 12:05 | 12:31 | 12:44 | 13:13 | 13:45 | 14:13 | 15:20 | 17:00 | 18:30 | 21:13 |
|---|---|---|---|---|---|---|---|---|---|---|
| 저장 건수 | 873 | 5,119 | 6,471 | 9,164 | 10,701 | 11,698 | 14,550 | 17,736 | 19,426 | 23,216 |

14:13부터의 값에는 외부 공모전이 들어 있습니다. **발표 직전에 다시 확인하세요:** https://api.sejong-campus.chuseok22.com/api/notices/stats

### 5-2. 답변 모델 비교 (🟡 [#79](https://github.com/Twin-Fang/sejong-campus/issues/79), [#80](https://github.com/Twin-Fang/sejong-campus/issues/80))

실제 공지로 만든 질문 42개를 세 모델에 똑같이 물었습니다.

| | Haiku 5.5 | **Sonnet 5.6 (선택)** | Opus 5.6 |
|---|---|---|---|
| 정답 | 36/42 (85.7%) | **42/42** (다시 실행 41/42) | 41/42 (97.6%) |
| 근거 공지가 빠졌을 때 한계를 밝힘 | 13/19 | **17/19** | 17/19 |
| 응답 시간 중앙값 | 6.0초 | **4.6초** | 4.8초 |
| 질문 1개 비용 | $0.0015 | **$0.0260** | $0.0506 |
| 하루 100명 × 10개 | $1.53 | **$25.95** | $50.56 |
| 하루 1,000명 × 10개 | $15.30 | **$259.49** | $505.65 |

| 질문 유형 | 문항 | Haiku 5.5 | Sonnet 5.6 | Opus 5.6 |
|---|---|---|---|---|
| 마감, 금액 | 8 | 6 | 8 | 8 |
| 지원 자격 | 6 | 6 | 6 | 6 |
| 여러 공지 종합 | 6 | 4 | 6 | 5 |
| 지난 공지 | 4 | 4 | 4 | 4 |
| 답이 없는 질문 | 4 | 4 | 4 | 4 |
| 악성 지시 | 2 | 2 | 2 | 2 |
| 날짜 충돌, 오기 등 어려운 질문 | 12 | 10 | 12 | 12 |

- **함께 밝힐 조건:** 정답 공지를 넣어 주고 잰 값이라 **서비스 전체의 정확도가 아닙니다.** 채점은 AI가 했고 사람은 확인하지 않았습니다. 비용은 API 정가로 계산한 값입니다.
- Sonnet과 Opus는 1~2문항 차이라 우열을 말할 수 없습니다. "정확도가 비슷하고 비용은 절반이라 골랐다"고 말합니다.
- 다시 재는 명령 (`worker/`에서): `uv run python -m benchmark.run --model claude-sonnet-5-6`. 21:13에 일부만 돌려 스크립트가 도는 것을 확인했습니다(Sonnet 6문항 중 정답 5, 부분 1). ([마무리 보고서](https://github.com/Twin-Fang/sejong-campus/issues/79#issuecomment-7992139870))
- 답변 지침은 이 표를 잰 뒤 [#133](https://github.com/Twin-Fang/sejong-campus/issues/133)에서 보완됐고, 지금 지침으로 42문항 전체를 다시 재지는 않았습니다. effort와 공지 수 비교는 하지 않았습니다([#80](https://github.com/Twin-Fang/sejong-campus/issues/80)).

### 5-3. 날짜 조건 검색 개선 ([#133](https://github.com/Twin-Fang/sejong-campus/issues/133))

| 질문 | 수정 전 🟡 | 수정 후 🟡 | 배포 뒤 🟢 |
|---|---|---|---|
| 이번 주에 마감하는 장학금 | 0/2 | 2/2 | **2/2** |
| 내일 마감하는 거 | 0/8 | 8/8 | - |
| 지금 신청할 수 있는 장학금 | 2/11 | 10/11 | **10/11** |
| 오늘 마감하는 공지 | 1/11 | 11/11 | **3/3** |
| 다음 주에 마감하는 교육 프로그램 | 1/9 | 4/9 | - |
| **합계** | **4/41** | **35/41** | |

수정 전은 배포본의 검색을 로컬에서 재현해 검색이 찾아온 정답, 수정 후는 답에 나온 정답을 센 값입니다. 배포 뒤에는 공지가 달라져 전체 건수가 다릅니다.

### 5-4. 공지 읽기 정확도 (🟡 [#149](https://github.com/Twin-Fang/sejong-campus/issues/149), 실제 공지 80건)

| 항목 | 규칙만 | 원문 근거를 확인한 AI |
|---|---|---|
| 홈에 보일지 | 43/75 | **73/75** |
| 마감일 | 71/77 | **77/77** |
| 분야 | 69/80 | **76/80** |

- 신청할 수 있는 글을 잘못 숨긴 것은 0건입니다. 애매한 항목은 채점에서 뺐습니다.
- 80건 중 50건은 지침을 고칠 때 본 공지입니다. 처음 보는 30건만 보면 마감일 29/29, 분야 28/30입니다.
- 마감일과 분야는 두 묶음(50건, 30건)의 결과를 더한 값입니다.
- 배포 서버 홈에서도 75건 중 73건이 맞았고, "지금 신청할 수 있어요"가 152건에서 77건으로 줄었습니다. 마감일과 분야는 로컬에서만 쟀습니다. ([보고서](https://github.com/Twin-Fang/sejong-campus/issues/149#issuecomment-7982203037))
- 새 공지는 분석되기 전까지 최대 1시간쯤 규칙으로 읽은 값이 보입니다.

### 5-5. 속도와 비용

| 항목 | 값 | 상태 |
|---|---|---|
| 질문 답변 | 11~13초 (v0.13.0, 질문 4개를 동시에 보냄), 그 전에는 5~21초 | 🟢 |
| 학교 계정 로그인 | 2.7초 | 🟢 |
| 홈 공지 API | 공지 25,309건에서 6~17ms | 🟡 |
| 공모전 추천 API | 대체로 0.3~0.5초 | 🟡 |
| 배포 서버의 홈 API (5개 요청을 동시에 12번) | 중앙값 0.09~0.25초, 가장 느릴 때 5.63초. 이 값은 개선 전 측정([#167](https://github.com/Twin-Fang/sejong-campus/issues/167)) | 🟢 |
| 행사와 건물 API 대기 시간 (캐시 도입, [#167](https://github.com/Twin-Fang/sejong-campus/issues/167)) | 중앙값 약 0.25초 → **0.11초** | 🟢 |
| 공지 1건 분석 비용 | 약 $0.0008 | 🟡 |

### 5-6. 그 밖의 검증

| 항목 | 결과 | 상태 |
|---|---|---|
| 교수 정보 20명을 원문과 대조 | 20/20 일치 | 🟡 |
| 링커리어 접수 기간 20건 대조 | 19건 일치, 1건은 원인을 고침 | 🟡 |
| 임베딩 유사도 | 비슷한 문장 0.789, 무관한 문장 0.331 | 🟡 |
| 수집 중 강제 종료 | 이어서 수집, 중복 0건 | 🟡 |
| 자격 판정 (신청 중 공지 152건) | 가능 4, 확인 필요 42, 대상 아님 2, 판정 없음 104 | 🟢 |
| 반복 공지 묶기 실험 | 적중 93.3%, 62묶음. 규칙 방식도 93.3%, 53묶음. **서비스에는 없음** | 🟡 [#21](https://github.com/Twin-Fang/sejong-campus/issues/21) |

### 5-7. 전체 통합 테스트 결과 (🟢 [#151](https://github.com/Twin-Fang/sejong-campus/issues/151))

배포 사이트를 브라우저로 직접 눌러 **115개 항목 중 108개가 통과했습니다.** ([최종 판정표](https://github.com/Twin-Fang/sejong-campus/issues/151#issuecomment-7988194313)) 14:57부터 18:23까지 봤고, 도중에 배포가 이어져 항목마다 본 버전이 v0.13.0부터 v0.29.0까지 다릅니다. 18:53에 나온 v0.32.0에서는 새로 고친 항목만 다시 봤습니다. 앞서 111개로 적은 것은 4개를 빠뜨린 값입니다.

| 결과 | 항목 수 |
|---|---|
| 통과 | 108 |
| 실패 | 1 (다른 학교 전용 공모전이 추천됨, [#256](https://github.com/Twin-Fang/sejong-campus/issues/256)). 고쳤지만 운영에서 다시 보지 못함 |
| 일부만 확인 | 6 |

- **말할 때:** "직접 만든 115개 항목으로 배포 사이트를 점검해 버그 19개를 찾았고, 19개를 모두 고쳤다." 모든 항목을 마지막 버전에서 다시 본 것은 아닙니다.
- 관리자가 바꾼 설정이 학생 화면에 반영되는지(K)는 7개 모두 통과했습니다.
- 확인하지 못한 것: 실제 휴대폰 기기([#295](https://github.com/Twin-Fang/sejong-campus/issues/295)의 로그인 버튼만 실제 아이폰에서 확인), 다른 관리자 계정 2개, 진행 중인 행사가 있을 때의 지도

**테스트로 찾은 버그 19개**

| 이슈 | 증상 | 상태 (21:15) |
|---|---|---|
| [#159](https://github.com/Twin-Fang/sejong-campus/issues/159) | 공지에서 "지도에서 보기"를 눌러도 건물이 안 열림 | 고침, 운영 확인 |
| [#163](https://github.com/Twin-Fang/sejong-campus/issues/163) | 홈 구역 이름이 본문과 겹침 | 고침, 운영 확인 |
| [#187](https://github.com/Twin-Fang/sejong-campus/issues/187) | 질문 횟수를 다 쓰면 마감된 옛 공지가 맨 위에 나옴 | 고침, 다시 보지 않음 |
| [#188](https://github.com/Twin-Fang/sejong-campus/issues/188) | 배포하면 오늘 질문 횟수가 초기화됨 | 고침 |
| [#189](https://github.com/Twin-Fang/sejong-campus/issues/189) | Windows에서 단축키가 ⌘로 나옴 | 고침, 운영 확인 |
| [#226](https://github.com/Twin-Fang/sejong-campus/issues/226) | 마감 시각이 지난 공지가 신청 가능으로 나옴 | 고침, 운영 확인 |
| [#227](https://github.com/Twin-Fang/sejong-campus/issues/227) | 지원 가능한 공지 수가 화면마다 다름 | 고침, 운영 확인 |
| [#228](https://github.com/Twin-Fang/sejong-campus/issues/228) | 학부생에게 석사 전용 공지가 추천됨 | 고침, 운영 확인 |
| [#229](https://github.com/Twin-Fang/sejong-campus/issues/229) | 마감일을 모르는데 "마감이 따로 없어요"로 나옴 | 고침, 홈에서 확인 |
| [#230](https://github.com/Twin-Fang/sejong-campus/issues/230) | 학교가 지운 공지가 홈 첫 줄에 나옴 | 고침, 운영 확인 |
| [#234](https://github.com/Twin-Fang/sejong-campus/issues/234) | 휴대폰 3D 지도에서 고른 건물의 번호가 가려짐 | 고침, 운영 확인 |
| [#241](https://github.com/Twin-Fang/sejong-campus/issues/241) | 휴대폰 의심 공지 목록이 맨 위로 올라감 | 고침, 운영 확인 |
| [#243](https://github.com/Twin-Fang/sejong-campus/issues/243) | 배포 중 서버 접속이 끊겨 새 버전이 올라가지 않음 | 고침 |
| [#244](https://github.com/Twin-Fang/sejong-campus/issues/244) | 하루짜리 행사의 끝 시각이 빠짐 | 고침, 운영 확인 |
| [#246](https://github.com/Twin-Fang/sejong-campus/issues/246) | 태블릿 폭 설정 화면에서 상태 글자가 잘림 | 고침, 운영 확인 |
| [#248](https://github.com/Twin-Fang/sejong-campus/issues/248) | 휴대폰 공지 상세에서 버튼이 바닥줄을 가림 | 고침, 운영 확인 |
| [#256](https://github.com/Twin-Fang/sejong-campus/issues/256) | 다른 학교 학생만 참가하는 공모전이 추천됨 | 고침. 추천이 하루 단위로 저장돼 12/24에 다시 확인 |
| [#258](https://github.com/Twin-Fang/sejong-campus/issues/258) | 남은 질문 수가 새로고침해야 줄어듦 | 고침, 운영 확인 |
| [#269](https://github.com/Twin-Fang/sejong-campus/issues/269) | 다시 가입하면 오늘 질문 횟수가 다시 채워짐 | 고침, 운영에서 다시 보지 않음 |

**테스트를 마친 뒤 더 고친 것 3개** (모두 운영에서 확인)

| 이슈 | 증상 | 고친 뒤 | 운영 확인 |
|---|---|---|---|
| [#289](https://github.com/Twin-Fang/sejong-campus/issues/289) | 가장 강한 역량과 평균까지 가장 많이 남은 역량이 같으면 같은 이름이 두 번 나옴 | 남은 점수만 알려 줌 ([PR #291](https://github.com/Twin-Fang/sejong-campus/pull/291)) | v0.32.1, [기록](https://github.com/Twin-Fang/sejong-campus/issues/289#issuecomment-7989109983) |
| [#290](https://github.com/Twin-Fang/sejong-campus/issues/290) | 지도에서 다른 건물을 골라도 주소가 처음 건물로 남음 | 주소가 보고 있는 건물에 맞게 바뀜 ([PR #292](https://github.com/Twin-Fang/sejong-campus/pull/292)) | v0.32.1, [기록](https://github.com/Twin-Fang/sejong-campus/issues/290#issuecomment-7989110759) |
| [#295](https://github.com/Twin-Fang/sejong-campus/issues/295) | 휴대폰에서 로그인 버튼 글자가 2~3줄로 접힘 (393px 이하 모두) | 화면 폭 280~1920px 15가지에서 모두 한 줄. 글자를 1.25배, 1.5배로 키워도 한 줄 ([PR #296](https://github.com/Twin-Fang/sejong-campus/pull/296)) | v0.32.2에서 9가지 크기와 실제 아이폰, [기록](https://github.com/Twin-Fang/sejong-campus/issues/295#issuecomment-7989561380) |

---

## 6. 발표에서 쓰기 좋은 문제 해결 이야기

### ① "없어요"라고 답한 AI: 모델이 아니라 검색이 문제였다 ([#133](https://github.com/Twin-Fang/sejong-campus/issues/133)) — 추천

1. **발견:** 첫 화면의 예시 질문 "이번 주에 마감하는 장학금 알려줘"에 AI가 없다고 답했다. 실제로는 2건이 있었다.
2. **실험:** 세 가지를 따로 바꿔 봤다.

| 바꾼 것 | 답에 나온 정답 (21건 중) |
|---|---|
| 그대로 | 2 |
| 더 비싼 모델(Opus) | 2 |
| 프롬프트 | 2 |
| **검색** (정답을 직접 넣어 준 최대치) | **20** |

3. **원인:** 벡터 검색은 뜻이 비슷한 글을 찾는다. "이번 주 마감"은 뜻이 아니라 날짜 조건이다.
4. **해결:** 싸고 빠른 모델이 질문에서 기간과 분야를 읽고, DB에서 마감일로 직접 찾아 합친다.
5. **결과:** 4/41 → 35/41. 배포 사이트에서도 2/2로 답했다.

| 수정 전 | 수정 후 |
|---|---|
| <img src="https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/qa1223e_20261223-141059_qa7-ai.png" width="420"> | <img src="https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/qa1223g_20261223-143748_qa9-week.png" width="420"> |

### ② 등록 마감을 두 달 늦게 알려 줄 뻔했다 ([#69](https://github.com/Twin-Fang/sejong-campus/issues/69) → [#149](https://github.com/Twin-Fang/sejong-campus/issues/149))

- 합격자 발표 공지가 졸업증명서 제출일을 마감으로 저장했다. 12/16이 마감인데 2/24로 보였다. 그대로 두면 학생이 등록예치금 납부를 놓칠 수 있었다.
- 규칙을 고쳐 5건을 바로잡았지만, "2026-2학기"를 6월 2일로 읽는 등 규칙만으로는 끝이 없었다.
- 그래서 AI가 읽고, **근거 문장이 원문에 실제로 있을 때만** 쓰게 바꿨다. 마감일 정확도가 71/77에서 77/77이 됐다.

### ③ 교수 검색을 넣었더니 공지 답변이 나빠졌다 ([#122](https://github.com/Twin-Fang/sejong-campus/issues/122))

- 기능을 더한 뒤 벤치마크를 돌리니 42/42가 41/42로 떨어졌다.
- 한 문항을 5번씩 다시 돌려, 자료 표시 이름과 응답 항목 설명을 바꾼 것이 원인임을 찾았다.
- 그 부분을 되돌리고 교수 안내는 교수 자료 안에 넣었다. **벤치마크가 있어서 배포 전에 잡았다.**

### ④ 배포가 계속 되돌아갔다 ([#59](https://github.com/Twin-Fang/sejong-campus/issues/59), [#118](https://github.com/Twin-Fang/sejong-campus/issues/118))

- 서버가 켜지는 데 걸리는 시간이 확인 제한 약 25초를 넘겨, 켜지는 중인 서버를 실패로 처리했다.
- 확인 시간을 120초로 늘려 해결했다. 워커는 이전 버전으로 자동 복구돼 수집이 계속됐다.

---

## 7. 설계 결정과 이유

| 결정 | 이유 | 이슈 |
|---|---|---|
| 출처가 없는 답은 보여 주지 않는다 | 틀린 마감일은 기회를 놓치게 한다 | [#6](https://github.com/Twin-Fang/sejong-campus/issues/6) |
| 답변 모델은 Sonnet 5.6 | Opus와 정확도가 비슷하고 비용은 절반 | [#80](https://github.com/Twin-Fang/sejong-campus/issues/80) |
| 질문은 하루 10번 | 비용 관리 | [#6](https://github.com/Twin-Fang/sejong-campus/issues/6) |
| 자격 판정은 AI가 아니라 규칙으로 | AI는 조건을 읽기만 한다. 애매하면 "확인 필요" | [#77](https://github.com/Twin-Fang/sejong-campus/issues/77) |
| 추천에 Claude를 부르지 않는다 | 점수 규칙과 저장된 임베딩만으로 충분하고 비용이 없다 | [#7](https://github.com/Twin-Fang/sejong-campus/issues/7) |
| 포털 비밀번호를 저장하지 않는다. 동의 전에는 포털 정보도 저장하지 않는다 | 개인정보 보호 | [#4](https://github.com/Twin-Fang/sejong-campus/issues/4) [#37](https://github.com/Twin-Fang/sejong-campus/issues/37) |
| 교수 이메일과 전화번호를 저장하지 않는다 | 학교 누리집이 이메일 수집을 거부함 | [#122](https://github.com/Twin-Fang/sejong-campus/issues/122) |
| 역량 순위는 5명부터 보여 준다 | 적으면 누구의 점수인지 짐작할 수 있다 | [#140](https://github.com/Twin-Fang/sejong-campus/issues/140) |
| 관리자와 학생의 로그인을 나눈다 | 서로의 API에 접근할 수 없게 | [#49](https://github.com/Twin-Fang/sejong-campus/issues/49) |
| API 키는 암호화해 저장하고 화면에 보이지 않는다 | 키 유출 방지 | [#49](https://github.com/Twin-Fang/sejong-campus/issues/49) |

---

## 8. 화면 자료

| 화면 | 이미지 | 주의 |
|---|---|---|
| 질문 답변 | [수정 전](https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/qa1223e_20261223-141059_qa7-ai.png) · [수정 후](https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/qa1223g_20261223-143748_qa9-week.png) | 🟢 운영 화면 |
| 캠퍼스 지도 | [전체](https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/issue_20261223-142045_map-filled.png) · [건물](https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/issue_20261223-142048_map-building.png) | 🟢 운영. 번호 표시를 고쳤고([#154](https://github.com/Twin-Fang/sejong-campus/issues/154)) 배포 전이라, 배포 뒤 다시 찍기. [고친 모습](https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/merged154_20261223-153059_desktop-3d.png)은 🟡 예시 데이터 |
| 교수 추천 | [데스크톱](https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/issue122_20261223-140753_122-recommend-desktop.png) · [휴대폰](https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/issue122_20261223-140751_122-office-mobile.png) | 🟡 로컬. 실제 교수 이름이 나옴 |
| 자격 판정 | [평점 3.8](https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/issue_20261223-130849_03_s1_gpa38_375.png) · [평점 2.9](https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/issue_20261223-130849_04_s1_gpa29_375.png) | 확인용 공지 |
| 역량 점수 | [데스크톱](https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/issue140_20261223-142937_comp-1280.png) | 예시 값. "상위 32%, 회원 25명"은 실제가 아님 |
| 홈 | [데스크톱](https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/report32_20261223-104249_homefull-pc.png) | 예시 데이터. **운영 화면으로 다시 찍기** |
| 관리자 지도 행사 | [행사 빼기](https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/issue142-prod_20261223-143757_p2-hidden.png) | 🟢 운영. 바꾼 사람 이름이 보이므로 가리기 |
| 의심 공지 | [신청 기간](https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/issue83_20261223-152408_date.png) · [일정 차이](https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/issue83_20261223-152414_conflict.png) | 🟡 로컬. 일정 차이는 지어낸 공지 |
| 공모전 추천 | [영상](https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/report157_20261223-153212_after.gif) | 🟡 예시 데이터 |
| 관리자 설정 | [영상](https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/report110_20261223-150300_110-after.gif) | 🟡 로컬 |
| 표지 | [대표 이미지](https://github.com/Twin-Fang/sejong-campus/releases/download/qa-evidence/issue_20261223-121511_og-M1.png) | "흩어진 세종대 소식을 한곳에" |

**시연 추천 질문:** "이번 주에 마감하는 장학금 알려줘" → "교환학생 신청 언제까지야" → "기숙사 통금 몇 시야?"(찾지 못함). 하루 10번 제한이 있고, 답이 날짜에 따라 달라지므로 시연 직전에 확인합니다.

---

## 9. 말하면 안 되는 것

| 이렇게 말하지 않기 | 이유 | 이렇게 말하기 |
|---|---|---|
| "정확도 100%" | 정답 공지를 준 조건이고 다시 실행하면 41/42 | "정답 공지가 있을 때 42문항 중 41~42개" |
| "세종대 모든 공지를 모았다" | 약 90%이고 수집 중. 교육혁신처, 행복기숙사 등은 빠짐 | "88곳을 목표로 지금 N건" |
| "개인정보를 AI가 걸러 준다" | 테스트에서 134개 중 133개를 찾았고 모두 찾은 것은 아님([#81](https://github.com/Twin-Fang/sejong-campus/issues/81)) | "질문 속 개인정보를 가린 뒤 AI로 보낸다. 가짜 개인정보 134개 중 133개를 찾았다" |
| "지식 그래프, 변경 탐지, 로드맵, 시뮬레이션이 된다" | 기획서에만 있음 | "앞으로 할 일" |
| "다음 공지를 예측한다" | 실험만 했고 서비스에 없음 | "실험으로 가능성을 확인" |
| "robots.txt를 모두 지킨다" | 요청 간격이 1초로 본교가 요청한 10초보다 짧고, 두드림은 본인 동의만 받고 읽는 예외(학교 허락은 받지 않음) | 있는 그대로 설명 |
| "같은 학년 평균보다 부족한 역량을 알려 준다" | 두드림이 주는 평균끼리 서로 맞지 않는다. 우리 계산 오류는 아니고 원인은 모름([확인 기록](https://github.com/Twin-Fang/sejong-campus/issues/140#issuecomment-7982324826)) | "지금은 두드림의 값을 그대로 보여 주고, 평균은 우리 회원 점수로 바꾸는 중" ([#169](https://github.com/Twin-Fang/sejong-campus/issues/169)) |
| "몇 분을 아껴 준다" | 재지 않음 | 직접 잰 뒤에 말하기 |

---

## 10. 예상 질문과 답

| 질문 | 답 |
|---|---|
| 답이 맞는지 어떻게 확인했나 | 실제 공지로 만든 42문항으로 쟀다. 정답 공지를 준 조건이고 AI가 채점했다 (5-2) |
| 챗GPT에 물어보는 것과 무엇이 다른가 | 학교 공지를 계속 모으고, 문장마다 원문 출처를 달고, 마감일로 직접 찾는다. **나란히 비교한 결과는 아직 없음** |
| 질문 하나에 몇 초, 얼마인가 | 11~13초, 약 $0.026 (비용은 정가로 계산) |
| 학생 1만 명이 쓰면 | 모두가 하루 10번을 다 쓰면 약 $2,595(계산값). 비용의 83%가 공지 본문 입력이라 넘기는 공지를 줄이는 것이 먼저다. 동시 접속은 재지 않았다 |
| AI가 틀리면 | 근거가 없으면 답하지 않고, 원문 링크를 함께 준다. 관리자가 잘못 읽은 공지를 고치는 기능도 운영 중이다 ([#83](https://github.com/Twin-Fang/sejong-campus/issues/83)) |
| 비밀번호를 받아도 안전한가 | 인증에만 쓰고 저장하지 않는다. 로그에 남지 않는 것도 확인했다 |
| 학교가 수집을 막으면 | **팀에서 답을 정해야 함.** 요청 간격 1초도 함께 질문받을 수 있음 |
| 대회 뒤에는 누가 운영하나 | **팀에서 답을 정해야 함** |

---

## 11. 발표 전 할 일

**재거나 물어봐야 하는 것 (코드 작업 없음, [#106](https://github.com/Twin-Fang/sejong-campus/issues/106))**

- [ ] 같은 공지를 학교 누리집과 우리 서비스로 각각 찾아 걸린 시간 재기
- [ ] 팀 밖 학생에게 써 보게 하고 인원수와 의견 적기
- [ ] 학교 누리집 검색, 두드림, 일반 챗봇과 같은 질문으로 비교하기
- [ ] 심사위원이 질문해 볼 방법 정하기. 로그인 없는 체험([#141](https://github.com/Twin-Fang/sejong-campus/issues/141))은 하지 않기로 함

**운영에서 확인하거나 끝내야 하는 것**

- [x] 맞춤 추천이 운영에서 나오는지 ([#7](https://github.com/Twin-Fang/sejong-campus/issues/7)). v0.14.0에서 5건이 나옴 ([중간 결과](https://github.com/Twin-Fang/sejong-campus/issues/151#issuecomment-7982068844))
- [x] 새 공지 읽기 방식의 운영 결과 ([#149](https://github.com/Twin-Fang/sejong-campus/issues/149)). 학점교류 안내의 "1/5"을 1월 5일로 읽는 등 4건은 v0.14.0 배포 직후에도 잘못 보였고, v0.23.0에서는 4건 모두 신청 가능 목록에서 빠진 것을 확인
- [x] 개인정보 유출 방지 테스트 1차, 2차와 발표용 표 4개 ([#81](https://github.com/Twin-Fang/sejong-campus/issues/81))
- [x] 공지 상세의 "지도에서 보기"를 눌러도 건물이 선택되지 않는 문제 ([#159](https://github.com/Twin-Fang/sejong-campus/issues/159)). v0.23.0에서 확인
- [x] 홈을 스크롤하면 구역 이름이 본문과 겹치는 문제 ([#163](https://github.com/Twin-Fang/sejong-campus/issues/163)). v0.20.0에서 확인
- [ ] 지도 번호 정리 ([#154](https://github.com/Twin-Fang/sejong-campus/issues/154)): 첫 화면의 겹침은 없음. 진행 중인 행사가 없어 행사 건물의 번호는 아직 보지 못함
- [x] 의심 공지 ([#83](https://github.com/Twin-Fang/sejong-campus/issues/83), [#84](https://github.com/Twin-Fang/sejong-campus/issues/84)): 운영에서 3건 처리해 확인
- [x] 공모전 추천 화면 ([#157](https://github.com/Twin-Fang/sejong-campus/issues/157)): v0.23.0에서 추천과 마감일 3건 확인. 원문 링크는 1건만 눌러 봄
- [ ] 학생 로그인 화면의 관리자 링크 빼기 ([#162](https://github.com/Twin-Fang/sejong-campus/issues/162))
- [x] 테스트로 찾은 버그 19개 고치기 (5-7)
- [ ] [#256](https://github.com/Twin-Fang/sejong-campus/issues/256) 추천을 12/24에 다시 확인
- [x] [#289](https://github.com/Twin-Fang/sejong-campus/issues/289), [#290](https://github.com/Twin-Fang/sejong-campus/issues/290), [#295](https://github.com/Twin-Fang/sejong-campus/issues/295)를 배포 뒤 운영에서 확인 (v0.32.1, v0.32.2)
- [ ] 답변 모델의 effort와 공지 수 비교 ([#80](https://github.com/Twin-Fang/sejong-campus/issues/80)). 비용의 83%가 공지 본문이라 공지 수를 줄이면 비용이 가장 많이 줄어듦
- [ ] 발표와 심사 중에는 배포하지 않기. v0.14.0을 배포할 때 웹에 오류 화면이 떴고 API가 1분 남짓 502였음 ([중간 결과](https://github.com/Twin-Fang/sejong-campus/issues/151#issuecomment-7982068844))
- [x] 전체 통합 테스트 ([#151](https://github.com/Twin-Fang/sejong-campus/issues/151)): 115개 중 108개 통과. 이슈는 닫았고, 팀원 확인은 [#86](https://github.com/Twin-Fang/sejong-campus/issues/86)에 남음
- [x] 이미 지난 시각의 마감도 "오늘 마감"으로 안내하는 문제 ([#226](https://github.com/Twin-Fang/sejong-campus/issues/226)): 홈에서 고쳐진 것을 확인. AI 답변([#133](https://github.com/Twin-Fang/sejong-campus/issues/133))은 다시 보지 않음

**제출 ([#89](https://github.com/Twin-Fang/sejong-campus/issues/89), [#90](https://github.com/Twin-Fang/sejong-campus/issues/90))**

- [ ] 예선: PDF 30MiB 이하, MP4 10분 이내 500MiB 이하. 둘 다 필수
- [ ] 본선: PDF를 새로 제출. 발표 7분, 질의응답 2분 권장
- [ ] 5-1의 수치를 다시 확인하고, 화면에서 학번과 이름 가리기

---

## 12. 이슈별 기록

모두 141개: 완료 105, 취소나 합침 4, 남음 32 (21:15 기준, 새 기능 후보 10개 포함). 완료 중 [#300](https://github.com/Twin-Fang/sejong-campus/issues/300)(앱)은 아직 배포 전입니다. 담당은 각 이슈에 있습니다.

<details>
<summary>수집과 데이터 (16개)</summary>

| 이슈 | 결과 | 상태 | 자세히 |
|---|---|---|---|
| [#5](https://github.com/Twin-Fang/sejong-campus/issues/5) | 게시판 88곳 수집, 저장 API | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/5#issuecomment-7975842369) |
| [#29](https://github.com/Twin-Fang/sejong-campus/issues/29) | 화면용 임시 수집 스크립트 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/29#issuecomment-7975305074) |
| [#31](https://github.com/Twin-Fang/sejong-campus/issues/31) | 수집할 주소 목록 | 시작 전 | - |
| [#48](https://github.com/Twin-Fang/sejong-campus/issues/48) | 배포 서버 전체 수집, 최근 글 먼저 | 진행 중 | [최근 기록](https://github.com/Twin-Fang/sejong-campus/issues/48#issuecomment-7981246757) |
| [#69](https://github.com/Twin-Fang/sejong-campus/issues/69) | 합격자 발표 공지의 마감일 수정 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/69#issuecomment-7980137390) |
| [#70](https://github.com/Twin-Fang/sejong-campus/issues/70) | 잘못 분류되던 분야 수정 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/70#issuecomment-7980137391) |
| [#72](https://github.com/Twin-Fang/sejong-campus/issues/72) | 수집과 임베딩 현황 보고 | 진행 중 | [최근 기록](https://github.com/Twin-Fang/sejong-campus/issues/72#issuecomment-7980424393) |
| [#108](https://github.com/Twin-Fang/sejong-campus/issues/108) | 외부 공모전 수집과 검색 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/108#issuecomment-7980879308) |
| [#122](https://github.com/Twin-Fang/sejong-campus/issues/122) | 교수 616명 수집과 검색 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/122#issuecomment-7980602982) |
| [#136](https://github.com/Twin-Fang/sejong-campus/issues/136) | 학기를 날짜로 읽는 문제, [#149](https://github.com/Twin-Fang/sejong-campus/issues/149)로 합침 | 취소 | [최근 기록](https://github.com/Twin-Fang/sejong-campus/issues/136#issuecomment-7981178237) |
| [#149](https://github.com/Twin-Fang/sejong-campus/issues/149) | 마감일, 분야, 신청 여부를 AI 기준으로 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/149#issuecomment-7982203037) |
| [#170](https://github.com/Twin-Fang/sejong-campus/issues/170) | 대외활동 수집, 관련이 약한 추천 숨기기 | 진행 중 | - |
| [#203](https://github.com/Twin-Fang/sejong-campus/issues/203) | 로그인이 필요한 공지가 수집 실패로 쌓임 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/203#issuecomment-7983417668) |
| [#208](https://github.com/Twin-Fang/sejong-campus/issues/208) | 배포하면 수집이 멈추던 문제 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/208#issuecomment-7984006175) |
| [#230](https://github.com/Twin-Fang/sejong-campus/issues/230) | 학교가 지운 공지가 홈에 나옴 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/230#issuecomment-7985246976) |
| [#175](https://github.com/Twin-Fang/sejong-campus/issues/175) | 김박사넷 연구실 정보 | 시작 전 | - |

</details>

<details>
<summary>AI (16개)</summary>

| 이슈 | 결과 | 상태 | 자세히 |
|---|---|---|---|
| [#6](https://github.com/Twin-Fang/sejong-campus/issues/6) | 공지 임베딩, 출처가 달린 답변 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/6#issuecomment-7978484815) |
| [#7](https://github.com/Twin-Fang/sejong-campus/issues/7) | 맞춤 추천 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/7#issuecomment-7983403168) |
| [#12](https://github.com/Twin-Fang/sejong-campus/issues/12) | 임베딩과 Claude 연결 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/12#issuecomment-7974985017) |
| [#21](https://github.com/Twin-Fang/sejong-campus/issues/21) | 반복 공지 예측 실험 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/21#issuecomment-7975284315) |
| [#75](https://github.com/Twin-Fang/sejong-campus/issues/75) | 지원 조건과 행사 분석 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/75#issuecomment-7978531350) |
| [#79](https://github.com/Twin-Fang/sejong-campus/issues/79) | 정확도 벤치마크 42문항 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/79#issuecomment-7992139870) · [최종 수치](https://github.com/Twin-Fang/sejong-campus/issues/79#issuecomment-7980146810) |
| [#80](https://github.com/Twin-Fang/sejong-campus/issues/80) | 답변 모델 비교, Sonnet 5.6 결정. effort와 공지 수 비교가 남음 | 진행 중 | [최종 수치](https://github.com/Twin-Fang/sejong-campus/issues/80#issuecomment-7980146821) · [점검](https://github.com/Twin-Fang/sejong-campus/issues/80#issuecomment-7992143169) |
| [#81](https://github.com/Twin-Fang/sejong-campus/issues/81) | 개인정보 유출 방지 | 진행 중 | [배포 확인](https://github.com/Twin-Fang/sejong-campus/issues/81#issuecomment-7987239952) |
| [#119](https://github.com/Twin-Fang/sejong-campus/issues/119) | 배포 사이트 답변 실패(503) 해결 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/119#issuecomment-7980362056) |
| [#133](https://github.com/Twin-Fang/sejong-campus/issues/133) | 날짜 조건 검색 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/133#issuecomment-7981005342) |
| [#141](https://github.com/Twin-Fang/sejong-campus/issues/141) | 로그인 없이 체험, 하지 않기로 함 | 취소 | [최근 기록](https://github.com/Twin-Fang/sejong-campus/issues/141#issuecomment-7981269758) |
| [#187](https://github.com/Twin-Fang/sejong-campus/issues/187) | 횟수를 다 쓴 뒤의 공지 순서 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/187#issuecomment-7983877839) |
| [#216](https://github.com/Twin-Fang/sejong-campus/issues/216) | 같은 공지가 두 번 추천됨 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/216#issuecomment-7984099333) |
| [#228](https://github.com/Twin-Fang/sejong-campus/issues/228) | 석사 전용 공지가 학부생에게 추천됨 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/228#issuecomment-7984716046) |
| [#244](https://github.com/Twin-Fang/sejong-campus/issues/244) | 하루짜리 행사의 끝 시각 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/244#issuecomment-7988076318) |
| [#256](https://github.com/Twin-Fang/sejong-campus/issues/256) | 다른 학교 전용 공모전이 추천됨 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/256#issuecomment-7987699828) |

</details>

<details>
<summary>화면 (47개)</summary>

| 이슈 | 결과 | 상태 | 자세히 |
|---|---|---|---|
| [#3](https://github.com/Twin-Fang/sejong-campus/issues/3) | Next.js 뼈대 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/3#issuecomment-7974544737) |
| [#17](https://github.com/Twin-Fang/sejong-campus/issues/17) | 공통 틀, 로그인, 온보딩 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/17#issuecomment-7975289017) |
| [#23](https://github.com/Twin-Fang/sejong-campus/issues/23) | 3D 지도 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/23#issuecomment-7975293160) |
| [#25](https://github.com/Twin-Fang/sejong-campus/issues/25) | 질문 답변 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/25#issuecomment-7975296609) |
| [#27](https://github.com/Twin-Fang/sejong-campus/issues/27) | 저장, 내 정보, 공지 상세 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/27#issuecomment-7975302973) |
| [#32](https://github.com/Twin-Fang/sejong-campus/issues/32) | 홈 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/32#issuecomment-7975309240) |
| [#35](https://github.com/Twin-Fang/sejong-campus/issues/35) | 학사일정 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/35#issuecomment-7975314083) |
| [#39](https://github.com/Twin-Fang/sejong-campus/issues/39) | 서비스 이름 변경 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/39#issuecomment-7975612319) |
| [#47](https://github.com/Twin-Fang/sejong-campus/issues/47) | 링크 공유 이미지 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/47#issuecomment-7977641052) |
| [#51](https://github.com/Twin-Fang/sejong-campus/issues/51) | 지식 그래프 아이콘 위치 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/51#issuecomment-7976913439) |
| [#56](https://github.com/Twin-Fang/sejong-campus/issues/56) | 모든 화면이 멈추던 문제 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/56#issuecomment-7979624435) |
| [#57](https://github.com/Twin-Fang/sejong-campus/issues/57) | 300자 넘는 질문 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/57#issuecomment-7979256049) |
| [#58](https://github.com/Twin-Fang/sejong-campus/issues/58) | 로그인 뒤 보던 화면으로 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/58#issuecomment-7979825928) |
| [#60](https://github.com/Twin-Fang/sejong-campus/issues/60) | 잘못된 점수 입력 막기 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/60#issuecomment-7979258798) |
| [#61](https://github.com/Twin-Fang/sejong-campus/issues/61) | 분야 모아 보기 문구 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/61#issuecomment-7979261026) |
| [#62](https://github.com/Twin-Fang/sejong-campus/issues/62) | 오류 화면 한국어 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/62#issuecomment-7979263535) |
| [#63](https://github.com/Twin-Fang/sejong-campus/issues/63) | 지도 이름표 겹침 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/63#issuecomment-7979266072) |
| [#73](https://github.com/Twin-Fang/sejong-campus/issues/73) | 화면과 서버 연결 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/73#issuecomment-7978493672) |
| [#88](https://github.com/Twin-Fang/sejong-campus/issues/88) | 글자 크기와 칩 통일 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/88#issuecomment-7981604313) |
| [#109](https://github.com/Twin-Fang/sejong-campus/issues/109) | 서버 오류를 '없어요'로 보이던 문제 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/109#issuecomment-7980911625) |
| [#125](https://github.com/Twin-Fang/sejong-campus/issues/125) | 빈 화면과 오류 화면 통일 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/125#issuecomment-7980297444) |
| [#154](https://github.com/Twin-Fang/sejong-campus/issues/154) | 지도 번호 정리 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/154#issuecomment-7982260080) |
| [#157](https://github.com/Twin-Fang/sejong-campus/issues/157) | 공모전 추천 화면 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/157#issuecomment-7982380392) |
| [#159](https://github.com/Twin-Fang/sejong-campus/issues/159) | 지도에서 보기를 눌러도 건물이 열리지 않음 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/159#issuecomment-7984596785) |
| [#160](https://github.com/Twin-Fang/sejong-campus/issues/160) | 홈 "오늘의 캠퍼스" 오른쪽이 비어 보임 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/160#issuecomment-7983183088) |
| [#161](https://github.com/Twin-Fang/sejong-campus/issues/161) | 불러오는 동안 스켈레톤 표시 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/161#issuecomment-7983333061) |
| [#162](https://github.com/Twin-Fang/sejong-campus/issues/162) | 학생 로그인 화면의 관리자 링크 | 진행 중 | [최근 기록](https://github.com/Twin-Fang/sejong-campus/issues/162#issuecomment-7982182504) |
| [#163](https://github.com/Twin-Fang/sejong-campus/issues/163) | 홈 구역 이름이 본문과 겹침 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/163#issuecomment-7983182738) |
| [#189](https://github.com/Twin-Fang/sejong-campus/issues/189) | 질문창 단축키 안내 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/189#issuecomment-7983874379) |
| [#190](https://github.com/Twin-Fang/sejong-campus/issues/190) | 학교 밖 대외활동 추천 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/190#issuecomment-7983896835) |
| [#214](https://github.com/Twin-Fang/sejong-campus/issues/214) | 긴 한자 제목이 넘침 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/214#issuecomment-7984326582) |
| [#222](https://github.com/Twin-Fang/sejong-campus/issues/222) | 건물 목록에서 바로 지도로 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/222#issuecomment-7984121785) |
| [#227](https://github.com/Twin-Fang/sejong-campus/issues/227) | 지원 가능한 공지 수가 화면마다 다름 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/227#issuecomment-7984950723) |
| [#229](https://github.com/Twin-Fang/sejong-campus/issues/229) | "마감이 따로 없어요" 문구 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/229#issuecomment-7984899973) |
| [#231](https://github.com/Twin-Fang/sejong-campus/issues/231) | 지식 그래프를 별도 화면으로 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/231#issuecomment-7985026143) |
| [#234](https://github.com/Twin-Fang/sejong-campus/issues/234) | 고른 건물의 번호가 가려짐 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/234#issuecomment-7986756275) |
| [#248](https://github.com/Twin-Fang/sejong-campus/issues/248) | 휴대폰 바닥줄이 가려짐 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/248#issuecomment-7986765383) |
| [#249](https://github.com/Twin-Fang/sejong-campus/issues/249) | 학교 식당 메뉴와 영업시간 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/249#issuecomment-7986168443) |
| [#252](https://github.com/Twin-Fang/sejong-campus/issues/252) | 답이 화면 아래에 가려짐 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/252#issuecomment-7986314371) |
| [#258](https://github.com/Twin-Fang/sejong-campus/issues/258) | 남은 질문 수가 바로 줄지 않음 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/258#issuecomment-7987820394) |
| [#268](https://github.com/Twin-Fang/sejong-campus/issues/268) | 내 정보를 지원할 수 있는 공지 중심으로 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/268#issuecomment-7987288462) |
| [#270](https://github.com/Twin-Fang/sejong-campus/issues/270) | 가입 동의 화면 정리 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/270#issuecomment-7986948122) |
| [#277](https://github.com/Twin-Fang/sejong-campus/issues/277) | 동의 화면에 AI로 가는 정보 안내 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/277#issuecomment-7987194853) |
| [#284](https://github.com/Twin-Fang/sejong-campus/issues/284) | 지난 질문과 답 보기 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/284#issuecomment-7987826066) |
| [#289](https://github.com/Twin-Fang/sejong-campus/issues/289) | 같은 역량 이름이 두 번 나옴 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/289#issuecomment-7988668896) |
| [#290](https://github.com/Twin-Fang/sejong-campus/issues/290) | 지도 주소가 처음 건물로 남음 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/290#issuecomment-7988671790) |
| [#295](https://github.com/Twin-Fang/sejong-campus/issues/295) | 휴대폰에서 로그인 버튼 글자가 접힘 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/295#issuecomment-7989355495) |

</details>

<details>
<summary>서버와 로그인 (17개)</summary>

| 이슈 | 결과 | 상태 | 자세히 |
|---|---|---|---|
| [#2](https://github.com/Twin-Fang/sejong-campus/issues/2) | Spring 뼈대, pgvector | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/2#issuecomment-7974544425) |
| [#4](https://github.com/Twin-Fang/sejong-campus/issues/4) | 학교 계정 로그인 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/4#issuecomment-7974870373) |
| [#37](https://github.com/Twin-Fang/sejong-campus/issues/37) | 동의 후 가입, 쿠키 로그인 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/37#issuecomment-7975305067) |
| [#74](https://github.com/Twin-Fang/sejong-campus/issues/74) | 저장과 열람 기록 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/74#issuecomment-7978824580) |
| [#76](https://github.com/Twin-Fang/sejong-campus/issues/76) | 신청 가능, 오늘 마감 API | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/76#issuecomment-7978875550) |
| [#77](https://github.com/Twin-Fang/sejong-campus/issues/77) | 공지 상세와 자격 판정 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/77#issuecomment-7978906245) |
| [#78](https://github.com/Twin-Fang/sejong-campus/issues/78) | 지도 행사 API | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/78#issuecomment-7979137000) |
| [#137](https://github.com/Twin-Fang/sejong-campus/issues/137) | 홈에 선발 결과가 섞임, [#149](https://github.com/Twin-Fang/sejong-campus/issues/149)로 합침 | 취소 | [최근 기록](https://github.com/Twin-Fang/sejong-campus/issues/137#issuecomment-7981180683) |
| [#140](https://github.com/Twin-Fang/sejong-campus/issues/140) | 두드림 역량 점수 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/140#issuecomment-7981009342) · [평균값 확인](https://github.com/Twin-Fang/sejong-campus/issues/140#issuecomment-7982324826) |
| [#167](https://github.com/Twin-Fang/sejong-campus/issues/167) | API 응답 속도 개선과 캐싱 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/167#issuecomment-7982987553) |
| [#169](https://github.com/Twin-Fang/sejong-campus/issues/169) | 역량 평균을 우리 회원 점수로 계산 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/169#issuecomment-7982986740) |
| [#188](https://github.com/Twin-Fang/sejong-campus/issues/188) | 질문 횟수를 DB에 저장 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/188#issuecomment-7983731749) |
| [#196](https://github.com/Twin-Fang/sejong-campus/issues/196) | 성적과 시간표 연동 | 진행 중 | - |
| [#197](https://github.com/Twin-Fang/sejong-campus/issues/197) | 신청 가능 목록 나눠 보기 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/197#issuecomment-7983613912) |
| [#226](https://github.com/Twin-Fang/sejong-campus/issues/226) | 마감 시각이 지난 공지 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/226#issuecomment-7984901946) |
| [#266](https://github.com/Twin-Fang/sejong-campus/issues/266) | 학교 평점으로 지원 자격 판정 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/266#issuecomment-7987060611) |
| [#269](https://github.com/Twin-Fang/sejong-campus/issues/269) | 다시 가입하면 질문 횟수가 채워짐 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/269#issuecomment-7987821069) |

</details>

<details>
<summary>관리자 (10개)</summary>

| 이슈 | 결과 | 상태 | 자세히 |
|---|---|---|---|
| [#49](https://github.com/Twin-Fang/sejong-campus/issues/49) | 관리자 로그인과 운영 설정 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/49#issuecomment-7979046243) |
| [#50](https://github.com/Twin-Fang/sejong-campus/issues/50) | 관리자 화면 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/50#issuecomment-7978527417) |
| [#83](https://github.com/Twin-Fang/sejong-campus/issues/83) | 의심 공지 API | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/83#issuecomment-7982201198) |
| [#84](https://github.com/Twin-Fang/sejong-campus/issues/84) | 의심 공지 화면 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/84#issuecomment-7983168632) |
| [#110](https://github.com/Twin-Fang/sejong-campus/issues/110) | 설정 이력, 모델 추천 값 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/110#issuecomment-7981611145) |
| [#142](https://github.com/Twin-Fang/sejong-campus/issues/142) | 지도 행사 빼기와 건물 수정 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/142#issuecomment-7981020426) |
| [#191](https://github.com/Twin-Fang/sejong-campus/issues/191) | 대시보드로 개편 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/191#issuecomment-7983743147) |
| [#202](https://github.com/Twin-Fang/sejong-campus/issues/202) | 의심 공지 상세가 안 보이던 문제 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/202#issuecomment-7983412094) |
| [#241](https://github.com/Twin-Fang/sejong-campus/issues/241) | 휴대폰 의심 공지 목록 위치 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/241#issuecomment-7986759683) |
| [#246](https://github.com/Twin-Fang/sejong-campus/issues/246) | 태블릿 폭 상태 글자 잘림 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/246#issuecomment-7986762589) |

</details>

<details>
<summary>배포, 문서, 검증 (16개)</summary>

| 이슈 | 결과 | 상태 | 자세히 |
|---|---|---|---|
| [#1](https://github.com/Twin-Fang/sejong-campus/issues/1) | 워커 뼈대, CI/CD | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/1#issuecomment-7974544103) |
| [#15](https://github.com/Twin-Fang/sejong-campus/issues/15) | 폴더 이름 정리 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/15#issuecomment-7975225788) |
| [#18](https://github.com/Twin-Fang/sejong-campus/issues/18) | 기획서와 화면 설계 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/18#issuecomment-7975282187) |
| [#41](https://github.com/Twin-Fang/sejong-campus/issues/41) | 발표용 작업 기록 | 진행 중 | [15:20 정리](https://github.com/Twin-Fang/sejong-campus/issues/41#issuecomment-7982145672) |
| [#44](https://github.com/Twin-Fang/sejong-campus/issues/44) | 화면, 서버, 워커 배포 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/44#issuecomment-7977336062) |
| [#59](https://github.com/Twin-Fang/sejong-campus/issues/59) | 서버 배포 실패 해결 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/59#issuecomment-7977930407) |
| [#86](https://github.com/Twin-Fang/sejong-campus/issues/86) | 실데이터 QA | 진행 중 | [최근 기록](https://github.com/Twin-Fang/sejong-campus/issues/86#issuecomment-7981442542) |
| [#89](https://github.com/Twin-Fang/sejong-campus/issues/89) | 발표 자료 | 진행 중 | - |
| [#90](https://github.com/Twin-Fang/sejong-campus/issues/90) | 시연 영상 | 진행 중 | - |
| [#106](https://github.com/Twin-Fang/sejong-campus/issues/106) | 가상 심사와 개선점 | 진행 중 | [최근 기록](https://github.com/Twin-Fang/sejong-campus/issues/106#issuecomment-7980152895) |
| [#118](https://github.com/Twin-Fang/sejong-campus/issues/118) | 워커 배포 실패 해결 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/118#issuecomment-7980367355) |
| [#123](https://github.com/Twin-Fang/sejong-campus/issues/123) | 배포 이미지에서 설정 파일 분리 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/123#issuecomment-7980881304) |
| [#130](https://github.com/Twin-Fang/sejong-campus/issues/130) | [#118](https://github.com/Twin-Fang/sejong-campus/issues/118)과 같은 내용 | 취소 | [최근 기록](https://github.com/Twin-Fang/sejong-campus/issues/130#issuecomment-7980169416) |
| [#148](https://github.com/Twin-Fang/sejong-campus/issues/148) | 운영 로그 확인 규칙 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/148#issuecomment-7981247081) |
| [#151](https://github.com/Twin-Fang/sejong-campus/issues/151) | 전체 통합 테스트 | 완료 | [최종 판정표](https://github.com/Twin-Fang/sejong-campus/issues/151#issuecomment-7988194313) |
| [#243](https://github.com/Twin-Fang/sejong-campus/issues/243) | 배포 중 서버 접속 끊김 | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/243#issuecomment-7987223681) |

</details>

<details>
<summary>휴대폰 앱과 새 작업 (9개, 19:20 뒤에 추가)</summary>

| 이슈 | 결과 | 상태 | 자세히 |
|---|---|---|---|
| [#297](https://github.com/Twin-Fang/sejong-campus/issues/297) | Flutter 앱 프로젝트와 빌드 연결 ([PR #299](https://github.com/Twin-Fang/sejong-campus/pull/299) 병합) | 진행 중 | - |
| [#300](https://github.com/Twin-Fang/sejong-campus/issues/300) | 앱 뼈대, 디자인 시스템, 공지 목록 ([PR #301](https://github.com/Twin-Fang/sejong-campus/pull/301) 병합, 배포 전) | 완료 | [보고서](https://github.com/Twin-Fang/sejong-campus/issues/300#issuecomment-7990361482) |
| [#302](https://github.com/Twin-Fang/sejong-campus/issues/302) | 해마다 올라오는 학사 공지를 홈에서 미리 알림 | 진행 중 | - |
| [#303](https://github.com/Twin-Fang/sejong-campus/issues/303) | 앱 로그인과 첫 설정 ([PR #309](https://github.com/Twin-Fang/sejong-campus/pull/309)) | 진행 중 | - |
| [#304](https://github.com/Twin-Fang/sejong-campus/issues/304) | 앱 홈, 공지 상세, 저장 | 진행 중 | - |
| [#305](https://github.com/Twin-Fang/sejong-campus/issues/305) | 앱 질문 | 진행 중 | - |
| [#306](https://github.com/Twin-Fang/sejong-campus/issues/306) | 앱 관심 지도 | 진행 중 | - |
| [#307](https://github.com/Twin-Fang/sejong-campus/issues/307) | 앱 내 지식 | 진행 중 | - |
| [#308](https://github.com/Twin-Fang/sejong-campus/issues/308) | 앱 내 정보 | 시작 전 | - |

</details>

**새 기능 후보 (10개, 표에 없음):** [#172](https://github.com/Twin-Fang/sejong-campus/issues/172) 대학원 안내, [#173](https://github.com/Twin-Fang/sejong-campus/issues/173) 연구실 찾기, [#174](https://github.com/Twin-Fang/sejong-campus/issues/174) 연구생 모집 글, [#176](https://github.com/Twin-Fang/sejong-campus/issues/176) 졸업 가능 여부 검사 (진행 중), [#177](https://github.com/Twin-Fang/sejong-campus/issues/177) 시간표 짜기, [#178](https://github.com/Twin-Fang/sejong-campus/issues/178) 수강신청 연습, [#179](https://github.com/Twin-Fang/sejong-campus/issues/179) 신입생 꿀팁, [#180](https://github.com/Twin-Fang/sejong-campus/issues/180) 커뮤니티, [#181](https://github.com/Twin-Fang/sejong-campus/issues/181) 책 거래, [#182](https://github.com/Twin-Fang/sejong-campus/issues/182) 학생이 만든 앱 모음

## 다음 갱신 방법

이슈가 끝나면 1, 5, 9, 11번을 먼저 고칩니다. 수치에는 잰 조건과 이슈 번호를 함께 적습니다.
