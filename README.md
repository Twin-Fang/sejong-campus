# 세종캠퍼스

<!-- AUTO-VERSION-SECTION: DO NOT EDIT MANUALLY -->
## 최신 버전 : v0.84.0 (2026-12-29)

[![세캠: 흩어진 세종대 소식을 한곳에](https://twin-fang.github.io/sejong-campus/assets/og.jpg)](https://twin-fang.github.io/sejong-campus/)

세종대 생활에 필요한 모든 것, 세종캠퍼스 하나로. 공지부터 수업, 동아리, 장터까지 한곳에 모았어요. 나에게 맞는 공지를 추천하고, 궁금한 것을 물어보면 학교 공지를 근거로 답해요.

**[소개 페이지 보기](https://twin-fang.github.io/sejong-campus/)** | **[웹으로 쓰기](https://www.sejong-campus.chuseok22.com/)** | **[App Store에서 받기](https://apps.apple.com/kr/app/id6851184927)**

iPhone 앱은 App Store에서 받을 수 있어요. Android 앱은 출시를 준비하고 있어요.

## 주요 기능

- **수업**: 내 과목의 과제와 영상 마감, 시간표, 수강신청 연습, 강의평, 족보, 빈 강의실 예약과 열람실
- **커뮤니티**: 게시판, 피드, 채팅, 친구, 약속, 같이 하기, 동아리, 장터, 행사
- **캠퍼스**: 3D 지도, 학교 주변, 교내 식당, 학생 소식
- **대학원**: 모집 일정, 연구실 찾기, 연구생 모집 글
- **AI 질문과 내 정보**: 공지를 근거로 답하고, 지원할 수 있는 공지를 알려 주고, 저장한 공지를 이어서 보여 줘요.

전체 기능은 [소개 페이지](https://twin-fang.github.io/sejong-campus/)에서 볼 수 있어요.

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
