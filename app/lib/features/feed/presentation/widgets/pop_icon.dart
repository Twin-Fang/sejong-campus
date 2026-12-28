import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/widgets/line_icon.dart';

final _pop = TweenSequence([
  TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.2), weight: 25),
  TweenSequenceItem(tween: Tween(begin: 1.2, end: .95), weight: 25),
  TweenSequenceItem(tween: Tween(begin: .95, end: 1.0), weight: 50),
]);

/// 켜고 끄는 아이콘(하트, 저장). 켤 때 채워지며 살짝 커졌다 돌아온다.
class PopIcon extends StatefulWidget {
  const PopIcon(this.path, {super.key, required this.size, required this.color, required this.on});

  final String path;
  final double size;
  final Color color;
  final bool on;

  @override
  State<PopIcon> createState() => _PopIconState();
}

class _PopIconState extends State<PopIcon> with SingleTickerProviderStateMixin {
  late final _at = AnimationController(vsync: this, value: 1);

  @override
  void didUpdateWidget(PopIcon old) {
    super.didUpdateWidget(old);
    if (!widget.on || old.on) return;
    _at
      ..duration = AppMotion.of(context, AppMotion.select)
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: _at.drive(_pop),
    child: LineIcon(widget.path, size: widget.size, color: widget.color, filled: widget.on),
  );
}
