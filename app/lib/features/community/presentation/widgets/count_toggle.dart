import 'package:flutter/material.dart';

import '../../../../core/theme/app_haptics.dart';
import '../community_labels.dart';

/// 지금 보일 값. [toggle]이 null이면 누를 수 없다.
typedef Toggled = ({bool on, int total, VoidCallback? toggle});

/// "좋아요 3". 0이면 수를 숨긴다.
String countLabel(String name, int total) => total == 0 ? name : '$name $total';

/// 좋아요와 스크랩. 누르면 바로 바꾸고 요청이 실패하면 되돌린다. 단추와 수가 떨어져 있는 댓글도 있어 모양은 [builder]가 그린다.
class CountToggle extends StatefulWidget {
  /// 다시 받아 값이 바뀌면 화면에서 바꿔 둔 것을 버리게 받은 값을 key로 쓴다. [target]은 무엇의 값인지다.
  CountToggle({
    required Object target,
    required this.on,
    required this.count,
    required this.send,
    required this.builder,
    this.enabled = true,
  }) : super(key: ValueKey((target, on, count)));

  final bool on;
  final int count;
  final bool enabled;
  final Future<void> Function(bool on) send;
  final Widget Function(BuildContext context, Toggled value) builder;

  @override
  State<CountToggle> createState() => _CountToggleState();
}

class _CountToggleState extends State<CountToggle> {
  late bool _on = widget.on;
  bool _busy = false;

  Future<void> _toggle() async {
    if (_busy) return;
    _busy = true;
    AppHaptics.light();
    final next = !_on;
    setState(() => _on = next);
    final done = await attempt(context, () => widget.send(next));
    _busy = false;
    if (!done && mounted) setState(() => _on = !next);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, (
    on: _on,
    total: widget.count + (_on ? 1 : 0) - (widget.on ? 1 : 0),
    toggle: widget.enabled ? _toggle : null,
  ));
}
