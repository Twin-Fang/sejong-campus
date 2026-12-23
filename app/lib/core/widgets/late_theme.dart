import 'package:flutter/material.dart';

/// 가려진 화면은 앞서 쓰던 테마를 그대로 두고, 다시 보일 때 새 테마로 그린다.
/// 하단 탭은 가려져도 살아 있어서, 함께 바꾸면 보이지 않는 화면까지 한 번에 그리느라 멈칫한다.
class LateTheme extends StatefulWidget {
  const LateTheme({super.key, required this.child});

  final Widget child;

  @override
  State<LateTheme> createState() => _LateThemeState();
}

class _LateThemeState extends State<LateTheme> {
  Widget? _shown;

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // 보이는 동안에는 테마가 바뀌면 바로 따라간다
    // 다른 탭이나 위에 덮인 화면에 가려지면 TickerMode가 꺼진다
    final hidden = !TickerMode.valuesOf(context).enabled;
    // 위젯을 통째로 다시 써야 한다. 테마는 값이 같아도 새로 만들면 아래를 모두 다시 그리게 한다
    if (hidden && _shown != null) return _shown!;
    return _shown = InheritedTheme.captureAll(context, widget.child);
  }
}
