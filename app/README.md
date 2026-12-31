# 세종캠퍼스 앱

iOS와 Android용 Flutter 앱이에요. iOS 26, Android 13부터 설치할 수 있어요.

```bash
flutter pub get
flutter run
# 로컬 서버를 볼 때
flutter run --dart-define=API_BASE_URL=http://localhost:8080
```

## 구조

기능별로 폴더를 나누고, 그 안을 세 계층으로 나눠요.

```
lib/
  core/       여러 기능이 함께 쓰는 테마, 통신, 오류, 위젯
  router/     주소와 하단 탭
  features/<기능>/
    domain/         엔티티와 저장소 인터페이스
    data/           서버 응답 모델, 데이터 소스, 저장소 구현
    presentation/   화면, 위젯, 상태
    <기능>_providers.dart   인터페이스와 구현을 잇는 곳
```

- `domain`은 `data`, `presentation`, Flutter, 통신 패키지를 import하지 않아요.
- `presentation`은 `data`를 import하지 않고 `<기능>_providers.dart`로 저장소를 받아요.

새 기능은 `features/notice`를 본보기로 만들어요.

## 로그인과 주소

- 서버가 주는 `cg_session` 쿠키 값만 `flutter_secure_storage`에 넣고, API 서버에만 보내요. 로그아웃, 탈퇴, 보호된 주소의 401에서 지워요.
- 로그에는 요청의 메서드, 경로, 상태만 남겨요. 본문과 쿠키는 찍지 않아요.
- 홈(`/`), 지도(`/map`), 전체 메뉴(`/menu`), 공지 상세(`/notices/:id`)는 로그인 없이 열어요. `/search`, `/knowledge`, `/saved`, `/me`는 로그인 화면을 거쳐요. `/community`와 그 아래 주소는 로그인하고 이용에 동의해야 글이 보여요.
- 새 화면의 주소는 `router/app_router.dart`에 이미 있어요. 각 기능의 페이지 파일만 채우면 돼요.

## 실패를 알리는 법

| 상황 | 쓰는 것 |
|---|---|
| 화면 전체를 못 불러옴 | `MessageView.error(error, title: '글을 불러오지 못했어요', onRetry: ...)` |
| 화면의 한 구역만 못 불러옴 | 구역을 통째로 받으면 `Loadable`, 직접 그리면 `SectionFailed('글을 불러오지 못했어요. ${errorMessageOf(error)}', onRetry: ...)`. 빈 목록이나 받은 것만 센 수로 보이지 않아요 |
| 누른 일이 실패함(저장, 보내기) | `attempt()`나 `showErrorNotice()`. 적던 내용은 그대로 둬요 |
| 로그인이 풀림(401) | 화면에서 다루지 않아요. `SessionInterceptor`가 쿠키를 지우고 `GuestView`가 바로 로그인을 열어요. 마치면 보던 화면으로 돌아와요 |

- `MessageView`와 `SectionFailed`는 `core/widgets`에 있어요.
- 길게 적는 화면은 `BackScaffold`의 내용을 `LeaveGuard`(`core/widgets/leave_guard.dart`)로 감싸요. 적은 것이 있을 때만 나가기 전에 물어요.
- 글을 적는 화면은 `KeepsDraft`(`features/auth/presentation/keeps_draft.dart`)를 붙여요. 적는 중에 로그인이 풀려도 다시 로그인하면 적던 것이 돌아와요.

## 로그인 화면 확인하기

실제 학교 계정은 넣지 않아요. 서버와 같은 응답을 주는 가짜 서버를 띄우고 주소를 넘겨요. Android 에뮬레이터에서 내 컴퓨터는 `10.0.2.2`예요.

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:<포트>
```

가짜 학번 `20260001`은 바로 로그인하고, `20260002`는 첫 설정부터 해요. 비밀번호는 아무 글이나 넣어요.

## 약관과 방침

이용약관, 개인정보처리방침, 계정 삭제 안내, 지원은 `gh-pages` 브랜치에 게시한 글의 `<article>`을 그대로 `assets/documents/`에 담아 보여 줘요. 게시한 글을 고치면 이 파일도 함께 고쳐요.

## 앱 아이콘과 시작 화면

앱 아이콘과 iPhone 잠금화면의 로고는 캐릭터 그림, 알림 아이콘과 대표색은 스크립트의 `NOTIFICATION_PATH`와 `BRAND_COLOR`로 만들어요. 바뀌면 다시 만들어요(macOS, Pillow 필요).

```bash
python3 tool/generate_app_icons.py
```
