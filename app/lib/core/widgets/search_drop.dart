import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/drop_motion.dart';

/// 하단 탭 돋보기 단추의 반지름.
const searchDropRadius = 29.0;

/// 다 펴진 질문 칸에서 돋보기의 가운데까지의 거리.
const _iconInset = 31.5;

double _unit(double value) => value.clamp(0.0, 1.0);

double _mix(double a, double b, double t) => a + (b - a) * t;

/// 지나쳤다가 잦아드는 용수철. 물방울의 출렁임이다.
double _spring(double t, double speed, double damping) =>
    t <= 0 ? 0 : 1 - math.exp(-damping * speed * t) * math.cos(speed * math.sqrt(1 - damping * damping) * t);

/// 누르고 있는 방울. 손가락 쪽([pull])으로 늘어나고 [sway]만큼 출렁인다.
Path beadPath(Offset center, Offset pull, double sway) {
  final far = pull.distance, toward = pull.direction;
  return Path()..addPolygon([
    for (var i = 0; i < 72; i++)
      center +
          Offset.fromDirection(
            i * math.pi / 36,
            searchDropRadius -
                far * .1 +
                far * math.pow(math.max(0, math.cos(i * math.pi / 36 - toward)), 3) +
                sway * math.sin(i * math.pi / 12 + far * .2),
          ),
  ], true);
}

/// 가장자리가 출렁이는 원. 여는 움직임의 [seconds]초 때, [delay]초 늦게 퍼지는 겹의 모습이다. [far]까지 퍼진다.
Path pondPath(Offset center, double far, double seconds, double delay) {
  final k = Curves.easeInOutCubic.transform(_unit((seconds - delay) / DropMotion.waveLength));
  if (seconds <= DropMotion.waveStart || k == 0) return Path();
  final radius = far * 1.1 * k, flow = seconds * 7 + delay * 20;
  final height = 20 * math.sin(math.pi * _unit(k * 1.02)) * math.min(1, math.pow(radius / 430, 1.3));
  return Path()..addPolygon([
    for (var i = 0; i < 120; i++)
      center +
          Offset.fromDirection(
            i * math.pi / 60,
            math.max(
              0,
              radius +
                  height * (math.sin(8 * i * math.pi / 60 + flow) + .5 * math.sin(13 * i * math.pi / 60 - flow * 1.4)),
            ),
          ),
  ], true);
}

/// [center]에서 화면의 가장 먼 모서리까지.
double farthest(Offset center, Size size) =>
    Offset(math.max(center.dx, size.width - center.dx), math.max(center.dy, size.height - center.dy)).distance;

void paintSearchIcon(Canvas canvas, Offset center, double size, Color color) {
  final scale = size / 24;
  final paint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 2.6 * scale;
  // assets/icons/search.svg와 같은 그림
  Offset at(double x, double y) => center + Offset(x - 12, y - 12) * scale;
  canvas
    ..drawCircle(at(10.5, 10.5), 6.5 * scale, paint)
    ..drawLine(at(15.5, 15.5), at(20, 20), paint);
}

/// 돋보기 단추([origin])가 질문 칸([field])이 되기까지의 물방울.
///
/// 화면이 다 퍼지기 전에는 칸이 화면 밖으로 나와 있어, 화면 아래([inField]가 false)와 칸의 바탕에 똑같이 겹쳐 그린다.
class SearchDropPainter extends CustomPainter {
  SearchDropPainter({
    required this.route,
    required this.origin,
    required this.field,
    required this.colors,
    required this.inField,
  }) : super(repaint: route);

  final Animation<double> route;
  final Offset origin;
  final GlobalKey field;
  final AppColors colors;
  final bool inField;

  @override
  void paint(Canvas canvas, Size size) {
    final box = field.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final target = box.localToGlobal(Offset.zero) & box.size;
    if (inField) {
      canvas.translate(-target.left, -target.top);
    } else if (route.isCompleted) {
      return;
    }
    final s = DropMotion.seconds(route.value);
    final tone = _unit((s - DropMotion.tone) / DropMotion.toneLength);
    final out = _spring(s - DropMotion.spread, 12, .7), arrived = _unit(out);
    final center = Offset.lerp(origin, target.center, arrived)!;
    final press = math.sin(math.pi * _unit(s / DropMotion.press));
    final radius = _mix(searchDropRadius, target.height / 2, arrived);
    final half = (target.width - target.height) / 2 * out + press * 4;
    final paint = Paint()..color = Color.lerp(colors.fgBrand, colors.bgNeutralWeak, tone)!;
    if (route.isCompleted) {
      canvas.drawRRect(RRect.fromRectAndRadius(target, const Radius.circular(AppRadius.composer)), paint);
    } else {
      canvas.drawPath(_body(center, s, out, press, radius, half), paint);
    }
    // 늘어나는 왼쪽 끝을 따라간다
    paintSearchIcon(
      canvas,
      Offset(_mix(origin.dx, center.dx - half - radius + _iconInset, _unit(out * 3)), center.dy),
      _mix(searchDropRadius, 24, arrived),
      Color.lerp(AppColors.onSolid, colors.fgNeutral, tone)!,
    );
  }

  Path _body(Offset center, double s, double out, double press, double radius, double half) {
    final capHeight = radius - press * 4, capWidth = radius + press * 3;
    final fill = _spring(s - DropMotion.fill, 12.5, .5);
    // 가운데 목은 잘록해졌다가 차오르고, 넘친 만큼 부푼다
    final pinched = capHeight * (1 - .62 * math.sin(math.pi * _unit(out * .86 + .02)));
    final neck = math.max(9.0, out <= 0 ? capHeight : _mix(pinched, radius, _unit(fill)) + math.max(0, fill - 1) * 26);
    final since = s - DropMotion.fill;
    final wave = since < 0
        ? 0.0
        : 9 * _unit(since / .12) * math.exp(-since * 2.6) * _unit((DropMotion.seconds(1) - s) / .25);
    final top = <Offset>[], bottom = <Offset>[];
    for (var i = 0; i <= 60; i++) {
      final v = i / 30 - 1;
      final thick = _mix(neck, capHeight, (1 - math.cos(math.pi * v)) / 2);
      final y = wave * (1 - math.pow(v, 4)) * math.sin(v * 7.5 - s * 17);
      top.add(center + Offset(v * half, y - thick));
      bottom.add(center + Offset(v * half, y * .8 + thick));
    }
    List<Offset> cap(int side) => [
      for (var i = 1; i < 24; i++)
        center +
            Offset(
              side * (half + capWidth * math.sin(math.pi * i / 24)),
              -side * capHeight * math.cos(math.pi * i / 24),
            ),
    ];
    return Path()..addPolygon([...top, ...cap(1), ...bottom.reversed, ...cap(-1)], true);
  }

  @override
  bool shouldRepaint(SearchDropPainter old) => old.colors != colors || old.origin != origin;
}

/// 누른 자리에서 동그란 물결 두 개가 번진다. 누르기는 [child]가 그대로 받는다.
class TouchRipples extends StatefulWidget {
  const TouchRipples({super.key, required this.child});

  final Widget child;

  @override
  State<TouchRipples> createState() => _TouchRipplesState();
}

class _TouchRipplesState extends State<TouchRipples> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: DropMotion.ripple);
  Offset _at = Offset.zero;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _start(PointerDownEvent event) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    _at = event.localPosition;
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: _start,
    child: CustomPaint(
      foregroundPainter: _RipplePainter(_controller, () => _at, context.colors.fgBrand),
      child: widget.child,
    ),
  );
}

class _RipplePainter extends CustomPainter {
  _RipplePainter(this.progress, this.at, this.color) : super(repaint: progress);

  final Animation<double> progress;
  final Offset Function() at;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (!progress.isAnimating) return;
    for (final delay in const [0.0, DropMotion.rippleGap]) {
      final t = Curves.easeOut.transform(_unit((progress.value - delay) / (1 - DropMotion.rippleGap)));
      if (t == 0) continue;
      canvas.drawCircle(
        at(),
        lerpDouble(4, 67, t)!,
        Paint()
          ..color = color.withValues(alpha: .55 * (1 - t))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_RipplePainter old) => old.color != color;
}
