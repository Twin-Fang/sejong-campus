import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';

const _logoSize = 96.0; // 휴대폰의 기본 시작 화면에 있는 네모와 같은 크기
const _units = 64.0; // assets/logo.svg의 한 변

/// 앱을 켤 때 로고의 선이 그려지고 점이 차례로 찍힌다. 그동안 뒤에서는 첫 화면이 자료를 받는다.
class SplashOverlay extends StatefulWidget {
  const SplashOverlay({super.key, required this.child});

  final Widget child;

  @override
  State<SplashOverlay> createState() => _SplashOverlayState();
}

class _SplashOverlayState extends State<SplashOverlay> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: AppMotion.splash)
    ..addStatusListener((status) {
      if (status.isCompleted) setState(() {});
    });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_time.isCompleted || _time.isAnimating) return;
    MediaQuery.disableAnimationsOf(context) ? _time.value = 1 : _time.forward();
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (!_time.isCompleted)
          Positioned.fill(
            child: ExcludeSemantics(
              child: FadeTransition(
                opacity: _time.drive(Tween(begin: 1.0, end: 0.0).chain(CurveTween(curve: const Interval(.82, 1)))),
                child: ColoredBox(
                  color: context.colors.bgDefault,
                  child: Center(
                    child: CustomPaint(size: const Size.square(_logoSize), painter: _LogoPainter(_time)),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// assets/logo.svg와 같은 그림을 시간에 따라 그린다.
class _LogoPainter extends CustomPainter {
  _LogoPainter(this.time) : super(repaint: time);

  final Animation<double> time;

  static final _arc = Path()
    ..moveTo(44.7, 19.3)
    ..arcToPoint(const Offset(44.7, 44.7), radius: const Radius.circular(18), largeArc: true, clockwise: false);
  static const _dots = [Offset(44.7, 19.3), Offset(25.8, 15.1), Offset(14, 32), Offset(25.8, 48.9), Offset(44.7, 44.7)];

  double _part(double begin, double end, Curve curve) => Interval(begin, end, curve: curve).transform(time.value);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _units);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, _units, _units), const Radius.circular(15)),
      Paint()..color = AppColors.light.fgBrand,
    );
    final PathMetric line = _arc.computeMetrics().single;
    canvas.drawPath(
      line.extractPath(0, line.length * _part(.05, .6, AppMotion.standard)),
      Paint()
        ..color = AppColors.onSolid
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );
    // 선이 지나간 자리마다 점이 찍힌다
    for (final (index, dot) in _dots.indexed) {
      final start = .05 + index * .115;
      canvas.drawCircle(dot, 5.5 * _part(start, start + .2, AppMotion.bounce), Paint()..color = AppColors.onSolid);
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) => false;
}
