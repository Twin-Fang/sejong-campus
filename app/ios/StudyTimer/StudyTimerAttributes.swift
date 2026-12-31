import ActivityKit
import Foundation

/// 앱과 위젯 확장이 함께 쓰는 잠금화면의 공부 시간. 때는 모두 기기 시각이다.
struct StudyTimerAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {
    let startedAt: Date
    let limitAt: Date
    /// 지금 앱 아이콘과 같은 캐릭터의 그림 이름. 이 값이 없던 버전이 띄운 것은 비어 있다.
    let logo: String?
  }
}
