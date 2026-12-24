import 'package:flutter/material.dart';

/// iOS의 기본 스와이프가 듣지 않는 화면(단계가 나뉜 화면, 검색)에서 왼쪽 가장자리를 밀면 뒤로 간다.
/// 기기의 뒤로 가기와 같은 길이라 PopScope가 받는다.
class EdgeSwipeBack extends StatelessWidget {
  const EdgeSwipeBack({super.key, this.enabled = true, required this.child});

  // iOS 기본 스와이프가 시작되는 너비, 뒤로 간다고 보는 거리와 속도
  static const _edge = 20.0;
  static const _distance = 80.0;
  static const _velocity = 300.0;

  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final active = enabled && Theme.of(context).platform == TargetPlatform.iOS;
    // 켜고 끌 때 child가 새로 만들어지지 않게 Stack은 늘 둔다
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        if (active)
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: MediaQuery.paddingOf(context).left + _edge,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              excludeFromSemantics: true,
              onHorizontalDragEnd: (details) {
                final velocity = details.primaryVelocity ?? 0;
                final far = details.localPosition.dx > _distance && velocity >= 0;
                if (far || velocity > _velocity) Navigator.maybePop(context);
              },
            ),
          ),
      ],
    );
  }
}
