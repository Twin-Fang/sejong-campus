import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';

/// 답을 기다리는 동안 차례로 튀는 점 세 개.
class WaitingDots extends StatefulWidget {
  const WaitingDots({super.key, required this.label});

  final String label;

  @override
  State<WaitingDots> createState() => _WaitingDotsState();
}

class _WaitingDotsState extends State<WaitingDots> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: AppMotion.loop);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 움직임 줄이기를 켠 기기에서는 점을 세워 둔다
    MediaQuery.disableAnimationsOf(context) ? _time.stop() : _time.repeat();
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      liveRegion: true,
      child: Row(
        spacing: AppSpace.s6,
        children: [
          for (var i = 0; i < 3; i++)
            AnimatedBuilder(
              animation: _time,
              builder: (_, child) => Transform.translate(
                offset: Offset(0, -6 * max(0.0, sin((_time.value - i * 0.15) * 2 * pi))),
                child: child,
              ),
              child: CircleAvatar(radius: 4, backgroundColor: colors.fgBrand),
            ),
          const SizedBox(width: AppSpace.s2),
          Text(widget.label, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: colors.fgMuted)),
        ],
      ),
    );
  }
}
