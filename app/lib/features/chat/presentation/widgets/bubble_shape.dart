import 'package:flutter/rendering.dart';

import '../chat_sizes.dart';

/// 말풍선의 바탕. [hasTail]이면 말한 사람 쪽의 위 모서리에 밖으로 나온 작은 꼬리가 붙는다.
class BubbleShape extends CustomPainter {
  const BubbleShape({required this.color, required this.mine, required this.hasTail});

  final Color color;
  final bool mine;
  final bool hasTail;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(ChatSize.bubbleRadius)), paint);
    if (!hasTail) return;
    if (mine) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    canvas.drawPath(
      Path()
        ..moveTo(-ChatSize.tail, 1)
        ..quadraticBezierTo(3, 2.2, 8, 1.6)
        ..lineTo(12, 12)
        ..lineTo(1.9, 7.5)
        ..quadraticBezierTo(.6, 3.5, -ChatSize.tail, 1)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(BubbleShape old) => old.color != color || old.mine != mine || old.hasTail != hasTail;
}
