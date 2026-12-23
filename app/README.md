# 세종캠퍼스 앱

iOS와 Android용 Flutter 앱이에요.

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
