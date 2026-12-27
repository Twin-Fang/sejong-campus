import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

// 10x10 칸에 그린 별의 꼭짓점. 웹의 StarRow와 같다
const _points = [
  Offset(5, 0),
  Offset(6.35, 3.35),
  Offset(10, 3.7),
  Offset(7.25, 6.1),
  Offset(8.1, 9.7),
  Offset(5, 7.75),
  Offset(1.9, 9.7),
  Offset(2.75, 6.1),
  Offset(0, 3.7),
  Offset(3.65, 3.35),
];

/// 별 [count]개. [size]는 별 하나의 크기다. 점수는 화면 낭독기만 읽는다.
class StarRow extends StatelessWidget {
  const StarRow(this.value, {super.key, this.size = 10, this.count = 5});

  final num value;
  final double size;
  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '별점 $value점',
    child: CustomPaint(
      size: Size(size * (1 + (count - 1) * 1.2), size),
      painter: _StarsPainter(value.round(), count, on: context.colors.fgBrand, off: context.colors.strokeWeak),
    ),
  );
}

class _StarsPainter extends CustomPainter {
  const _StarsPainter(this.filled, this.count, {required this.on, required this.off});

  final int filled;
  final int count;
  final Color on;
  final Color off;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.height / 10;
    for (var i = 0; i < count; i++) {
      final star = Path()..addPolygon([for (final it in _points) (it + Offset(i * 12, 0)) * scale], true);
      canvas.drawPath(star, Paint()..color = i < filled ? on : off);
    }
  }

  @override
  bool shouldRepaint(_StarsPainter old) => old.filled != filled || old.count != count || old.on != on || old.off != off;
}
