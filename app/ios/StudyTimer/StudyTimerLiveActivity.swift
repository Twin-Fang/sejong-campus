import SwiftUI
import WidgetKit

@main
struct StudyTimerWidgets: WidgetBundle {
  var body: some Widget { StudyTimerLiveActivity() }
}

struct StudyTimerLiveActivity: Widget {
  private let timerScreen = URL(string: "sejongcampus://open/study-timer")

  var body: some WidgetConfiguration {
    ActivityConfiguration(for: StudyTimerAttributes.self) { context in
      StudyTimeView(state: context.state, isEnded: context.isStale)
        .padding(EdgeInsets(top: 14, leading: 18, bottom: 18, trailing: 18))
        .widgetURL(timerScreen)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.bottom) {
          StudyTimeView(state: context.state, isEnded: context.isStale)
            .padding(.horizontal, 10)
            .padding(.bottom, 6)
        }
      } compactLeading: {
        Logo(size: 22)
      } compactTrailing: {
        // 흐르는 시간은 자리를 끝까지 차지해서, 가장 긴 시간만큼만 준다
        Text(context.state.limitAt.timeIntervalSince(context.state.startedAt) < 36000 ? "0:00:00" : "00:00:00")
          .hidden()
          .overlay { RunningTime(state: context.state).multilineTextAlignment(.trailing) }
          .font(.system(size: 15, weight: .semibold).monospacedDigit())
      } minimal: {
        Logo(size: 22)
      }
      .widgetURL(timerScreen)
    }
  }
}

/// 잠금화면과 길게 누른 다이내믹 아일랜드의 내용. 앱이 꺼진 채 한도가 지나면 [isEnded]다.
private struct StudyTimeView: View {
  let state: StudyTimerAttributes.ContentState
  let isEnded: Bool

  @Environment(\.isLuminanceReduced) private var isDimmed

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(spacing: 8) {
        Logo(size: 24)
        Text(isEnded ? "\(endedAt)에 끝났어요" : "공부 중").font(.subheadline.weight(.semibold))
      }
      // 높이가 160을 넘으면 잘린다
      .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
      RunningTime(state: state)
        .font(.system(size: 44, weight: .bold).monospacedDigit())
      ProgressView(timerInterval: state.startedAt...state.limitAt, countsDown: false) {
      } currentValueLabel: {
      }
      // 어두워진 화면에서 크림슨은 잘 보이지 않는다
      .tint(isDimmed ? Color.primary : Color(red: 195 / 255, green: 0, blue: 47 / 255))
      .accessibilityHidden(true)
    }
  }

  private var endedAt: String {
    state.limitAt.formatted(.dateTime.hour().minute().locale(Locale(identifier: "ko_KR")))
  }
}

/// 시스템이 흐르게 하고 한도에서 멈춘다.
private struct RunningTime: View {
  let state: StudyTimerAttributes.ContentState

  var body: some View {
    Text(timerInterval: state.startedAt...state.limitAt, countsDown: false)
  }
}

private struct Logo: View {
  let size: CGFloat

  var body: some View {
    Image("Logo").resizable().frame(width: size, height: size).accessibilityHidden(true)
  }
}
