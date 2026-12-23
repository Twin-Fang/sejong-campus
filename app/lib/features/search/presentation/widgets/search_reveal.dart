import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/drop_motion.dart';
import '../../../../core/widgets/search_drop.dart';

/// 하단 탭의 돋보기([origin])에서 물결이 퍼지며 [child]가 나타난다. 닫을 때는 거꾸로 모인다.
class SearchReveal extends StatelessWidget {
  const SearchReveal({super.key, required this.route, required this.origin, required this.field, required this.child});

  final Animation<double> route;
  final Offset origin;

  /// 물방울이 닿을 질문 칸.
  final GlobalKey field;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      IgnorePointer(child: CustomPaint(painter: _WavePainter(route, origin, context.colors))),
      IgnorePointer(
        child: CustomPaint(
          painter: SearchDropPainter(
            route: route,
            origin: origin,
            field: field,
            colors: context.colors,
            inField: false,
          ),
        ),
      ),
      ClipPath(clipper: _PondClipper(route, origin), child: child),
    ],
  );
}

class _PondClipper extends CustomClipper<Path> {
  _PondClipper(this.route, this.origin) : super(reclip: route);

  final Animation<double> route;
  final Offset origin;

  @override
  Path getClip(Size size) => route.isCompleted
      ? (Path()..addRect(Offset.zero & size))
      : pondPath(origin, farthest(origin, size), DropMotion.seconds(route.value), DropMotion.waves.last);

  @override
  bool shouldReclip(_PondClipper old) => old.origin != origin;
}

/// 검색 화면보다 앞서 퍼지는 크림슨과 옅은 크림슨 물결.
class _WavePainter extends CustomPainter {
  _WavePainter(this.route, this.origin, this.colors) : super(repaint: route);

  final Animation<double> route;
  final Offset origin;
  final AppColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final s = DropMotion.seconds(route.value);
    // 검색 화면이 다 덮은 뒤에는 그리지 않는다
    if (s >= DropMotion.waves.last + DropMotion.waveLength) return;
    final far = farthest(origin, size);
    for (final (index, color) in [colors.fgBrand, Color.lerp(colors.bgDefault, colors.fgBrand, .28)!].indexed) {
      canvas.drawPath(pondPath(origin, far, s, DropMotion.waves[index]), Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.colors != colors || old.origin != origin;
}
