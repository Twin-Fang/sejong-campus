import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import 'intro_art.dart';

/// 첫 소개의 정문이 있던 자리. 넣고 홈으로 가면 홈이 그 정문에서 멀어지며 나타난다.
final gateZoom = ValueNotifier<Rect?>(null);

/// 홈 머리줄의 로고. 정문이 내려앉는 자리다.
final homeLogoKey = GlobalKey();

/// 크게 보이던 정문이 알고 보니 홈 왼쪽 위의 로고였던 것처럼, 홈 전체를 로고에 맞춰 크게 놓고 멀어진다.
/// 정문 그림은 멀어지는 동안 홈의 로고와 늘 같은 자리에 있다.
class GateZoom extends StatefulWidget {
  const GateZoom({super.key, required this.child});

  final Widget child;

  @override
  State<GateZoom> createState() => _GateZoomState();
}

class _GateZoomState extends State<GateZoom> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: AppMotion.gateZoom);
  Rect? _from;
  Rect? _logo;

  @override
  void initState() {
    super.initState();
    gateZoom.addListener(_start);
  }

  @override
  void dispose() {
    gateZoom.removeListener(_start);
    _time.dispose();
    super.dispose();
  }

  void _start() {
    final from = gateZoom.value;
    if (from == null) return;
    setState(() => _from = from);
    _measure(3);
  }

  // 홈이 그려진 뒤에야 로고의 자리를 알 수 있다. 몇 장을 기다려도 없으면 움직이지 않고 끝낸다
  void _measure(int left) {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final box = homeLogoKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) {
        left > 0 ? _measure(left - 1) : _end();
        return;
      }
      setState(() => _logo = box.localToGlobal(Offset.zero) & box.size);
      await _time.forward(from: 0);
      if (mounted) _end();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void _end() {
    gateZoom.value = null;
    setState(() => _from = _logo = null);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _time,
    child: widget.child,
    builder: (context, child) {
      final from = _from;
      final logo = _logo;
      var scale = 1.0;
      var shift = Offset.zero;
      var opacity = from == null ? 1.0 : 0.0;
      var art = from;
      if (from != null && logo != null) {
        final u = Curves.easeInOutCubic.transform(_time.value);
        final first = from.width / logo.width;
        scale = pow(first, 1 - u).toDouble();
        // 확대의 중심이 하나라 로고와 정문이 어긋나지 않는다
        final center = (from.topLeft - logo.topLeft * first) / (1 - first);
        shift = center * (1 - scale);
        art = (shift + logo.topLeft * scale) & logo.size * scale;
        opacity = clampDouble((u - .05) / .5, 0, 1);
      }
      // 움직이지 않을 때도 같은 모양의 나무를 둬야 화면의 상태가 남는다
      return ColoredBox(
        color: context.colors.bgDefault,
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              ignoring: from != null,
              child: Transform.translate(
                offset: shift,
                child: Transform.scale(
                  scale: scale,
                  alignment: Alignment.topLeft,
                  child: Opacity(opacity: opacity, child: child),
                ),
              ),
            ),
            if (art != null)
              Positioned.fromRect(
                rect: art,
                child: const IgnorePointer(child: GateArt()),
              ),
          ],
        ),
      );
    },
  );
}
