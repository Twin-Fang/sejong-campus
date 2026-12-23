import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/app_motion.dart';
import 'solid_scenes.dart';

/// 저절로 되풀이해 움직이는 입체 그림. 웹(web/components/state)의 그림과 모양, 움직임이 같다.
/// 누르는 반응은 없고, 동작 줄이기를 켜면 첫 모습에서 멈춘다.
class SolidArt extends StatefulWidget {
  const SolidArt(this.scene, {super.key, this.height = 160});

  final SolidScene scene;
  final double height;

  @override
  State<SolidArt> createState() => _SolidArtState();
}

class _SolidArtState extends State<SolidArt> with SingleTickerProviderStateMixin {
  final _seconds = ValueNotifier(0.0);
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;

  void _tick(Duration elapsed) {
    // 다른 화면에 갔다 오면 간격이 벌어져 그림이 튀므로 잘라 낸다
    final step = elapsed - _last;
    _last = elapsed;
    _seconds.value += (step < AppMotion.frameMost ? step : AppMotion.frameMost).inMicroseconds / 1e6;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still && _ticker.isActive) {
      _ticker.stop();
    } else if (!still && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size(widget.height * solidSize.aspectRatio, widget.height),
        painter: SolidPainter(widget.scene, _seconds, SolidColors.of(Theme.of(context).brightness)),
      ),
    ),
  );
}
