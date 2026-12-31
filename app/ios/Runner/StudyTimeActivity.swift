import ActivityKit
import Foundation

/// 잠금화면과 다이내믹 아일랜드에 흐르는 공부 시간을 하나만 보인다.
@MainActor
enum StudyTimeActivity {
  // 바꾸기와 지우기가 겹치지 않게 하나씩 한다
  private static var work: Task<Void, Never>?

  static func show(startedAt: Date, limitAt: Date) async {
    await enqueue {
      let content = ActivityContent(
        state: StudyTimerAttributes.ContentState(startedAt: startedAt, limitAt: limitAt), staleDate: limitAt)
      let all = Activity<StudyTimerAttributes>.activities
      let shown = all.first { $0.activityState == .active || $0.activityState == .stale }
      for activity in all where activity.id != shown?.id { await activity.end(nil, dismissalPolicy: .immediate) }
      if let shown { return await shown.update(content) }
      guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
      do {
        _ = try Activity.request(attributes: StudyTimerAttributes(), content: content)
      } catch {
        // 앱이 뒤에 있거나 다른 앱이 자리를 다 썼다. 타이머는 그대로 되고 다음에 앱을 열 때 다시 만든다
        NSLog("잠금화면의 공부 시간을 만들지 못함: \(error)")
      }
    }
  }

  static func hide() async {
    await enqueue {
      for activity in Activity<StudyTimerAttributes>.activities {
        await activity.end(nil, dismissalPolicy: .immediate)
      }
    }
  }

  private static func enqueue(_ job: @escaping @MainActor () async -> Void) async {
    let before = work
    let task = Task {
      await before?.value
      await job()
    }
    work = task
    await task.value
  }
}
