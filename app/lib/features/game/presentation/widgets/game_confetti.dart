import 'dart:math';

import 'package:flutter/widgets.dart';

import 'game_colors.dart';

const _pieceCount = 22;
const _life = Duration(milliseconds: 1600);

/// 결과가 나온 순간에 [child] 위로 흩날리는 종잇조각. [count]가 커질 때마다 한 번 날린다.
class GameConfetti extends StatefulWidget {
  const GameConfetti({super.key, required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  State<GameConfetti> createState() => _GameConfettiState();
}

class _GameConfettiState extends State<GameConfetti> with SingleTickerProviderStateMixin {
  late final _flight = AnimationController(vsync: this, duration: _life, value: 1);
  List<_Piece> _pieces = const [];

  @override
  void didUpdateWidget(GameConfetti old) {
    super.didUpdateWidget(old);
    if (widget.count <= old.count) return;
    final random = Random();
    _pieces = [
      for (var i = 0; i < _pieceCount; i++)
        (
          angle: random.nextDouble() * 2 * pi,
          far: 70 + random.nextDouble() * 90,
          turn: (200 + random.nextDouble() * 300) * pi / 180,
          life: .68 + random.nextDouble() * .32,
          color: confettiColors[i % confettiColors.length],
        ),
    ];
    _flight.forward(from: 0);
  }

  @override
  void dispose() {
    _flight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(foregroundPainter: _ConfettiPainter(_flight, () => _pieces), child: widget.child);
}

/// [far]는 날아가는 거리, [life]는 사라질 때까지의 비율이다.
typedef _Piece = ({double angle, double far, double turn, double life, Color color});

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter(this.flight, this.pieces) : super(repaint: flight);

  final Animation<double> flight;
  final List<_Piece> Function() pieces;

  static const _risen = .45;

  @override
  void paint(Canvas canvas, Size size) {
    if (flight.value >= 1) return;
    for (final (:angle, :far, :turn, :life, :color) in pieces()) {
      final portion = flight.value / life;
      if (portion >= 1) continue;
      final x = cos(angle) * far, y = sin(angle) * far;
      final isRising = portion < _risen;
      final step = isRising
          ? Curves.easeOutCubic.transform(portion / _risen)
          : Curves.easeIn.transform((portion - _risen) / (1 - _risen));
      final at = isRising ? Offset(x, y - 40) * step : Offset.lerp(Offset(x, y - 40), Offset(x * 1.2, y + 110), step)!;
      canvas
        ..save()
        ..translate(size.width / 2 + at.dx, size.height / 2 + at.dy)
        ..rotate(isRising ? turn * step : turn + (10 * pi / 3 - turn) * step)
        ..scale(isRising ? .4 + .6 * step : 1)
        ..drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-4.5, -7, 9, 14), const Radius.circular(2)),
          Paint()..color = color.withValues(alpha: isRising ? 1 : 1 - step),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.flight != flight;
}
