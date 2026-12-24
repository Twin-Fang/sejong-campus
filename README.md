# 세종캠퍼스

<!-- AUTO-VERSION-SECTION: DO NOT EDIT MANUALLY -->
## 최신 버전 : v0.50.1 (2026-12-23)

[![세캠: 흩어진 세종대 소식을 한곳에](https://twin-fang.github.io/sejong-campus/assets/og.jpg)](https://twin-fang.github.io/sejong-campus/)

세종대학교의 흩어진 공지와 프로그램을 모아 취향에 맞게 추천해 주는 서비스예요. 궁금한 것을 물어보면 학교 공지를 근거로 답해요.

**[소개 페이지 보기](https://twin-fang.github.io/sejong-campus/)** | **[웹으로 쓰기](https://www.sejong-campus.chuseok22.com/)**

iOS와 Android 앱은 출시를 준비하고 있어요.

## 주요 기능

- **AI 질문**: 공지와 마감일, 장학금을 물어보면 원문 링크와 함께 답해요.
- **맞춤 추천**: 학과와 관심 분야에 맞는 학교 공지, 공모전, 대외활동을 골라 줘요.
- **지원 자격 확인**: 공지의 지원 조건을 내 정보와 견줘 줘요.
- **관심 지도**: 건물별 행사와 걸어가는 길을 3D 캠퍼스 지도에서 보여 줘요.
- **내 지식**: 저장하거나 열어 본 공지를 관심 분야별로 이어서 보여 줘요.
- **성적과 졸업 요건**: 시간표와 성적, 남은 졸업 요건을 정리해 줘요.

| 관심 지도 | 내 지식 |
|---|---|
| ![건물별 행사와 가는 길을 보여 주는 3D 캠퍼스 지도](https://twin-fang.github.io/sejong-campus/assets/map.jpg) | ![저장한 공지가 관심 분야별로 이어진 화면](https://twin-fang.github.io/sejong-campus/assets/knowledge.jpg) |

## 구성

| 폴더 | 역할 | 기술 |
|---|---|---|
| `web/` | 웹 화면 | Next.js, React, Mantine |
| `app/` | iOS, Android 앱 | Flutter, Riverpod |
| `server/` | API, 로그인, 데이터 저장 | Spring Boot, Java 21, PostgreSQL |
| `worker/` | 공지 수집과 가공, AI 답변 | Python, FastAPI, Claude API |

웹과 앱은 `server`의 API만 호출하고, 데이터베이스도 `server`만 접근해요.

## 안내

- [개인정보처리방침](https://twin-fang.github.io/sejong-campus/privacy/)
- [이용약관](https://twin-fang.github.io/sejong-campus/terms/)

세종캠퍼스는 세종대학교 공식 서비스가 아니에요. 지도 자료는 © OpenStreetMap contributors예요.
