import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../domain/entities/game.dart';
import 'game_colors.dart';
import 'game_stage.dart' show portionOf;

const _maxSize = 292.0;
const _needleTop = 14.0;
const _hub = 54.0;

// 웹의 Stage.tsx와 같은 움직임이다. 여섯 바퀴를 돌며 느려진다
const _turns = 6;
const _slowing = 3.6;

/// 칸마다 시작하는 각도와 크기(도). 위에서 시계 방향으로 잰다.
List<({double start, double size})> _slicesOf(List<WheelItem> items) {
  final degree = 360 / items.fold(0, (sum, it) => sum + it.weight);
  final slices = <({double start, double size})>[];
  var start = 0.0;
  for (final item in items) {
    slices.add((start: start, size: item.weight * degree));
    start += item.weight * degree;
  }
  return slices;
}

/// 지난 비율([portion])에 원판이 돈 각도.
double _angleOf(WheelResult? result, List<({double start, double size})> slices, double portion) {
  final end = result == null ? 0.0 : 360 - (slices[result.index].start + slices[result.index].size * result.at);
  return portion >= 1 ? end : (end + 360 * _turns) * (1 - pow(1 - portion, _slowing));
}

/// 바늘 아래에 있는 칸.
int _underOf(List<({double start, double size})> slices, double angle) {
  final at = (360 - angle % 360) % 360;
  return slices.lastIndexWhere((it) => it.start <= at);
}

/// 지난 시간에 바늘 아래에 있는 칸.
int wheelSliceAt(WheelResult result, Duration elapsed) {
  final slices = _slicesOf(result.items);
  return _underOf(slices, _angleOf(result, slices, portionOf(elapsed, GameType.wheel.spinning)));
}

/// 바늘 아래에서 도는 원판. 칸의 크기는 나올 확률이다.
class WheelBoard extends StatefulWidget {
  const WheelBoard({super.key, required this.result, required this.items, required this.elapsed});

  final WheelResult? result;

  /// 돌기 전에 보일 항목.
  final List<WheelItem> items;
  final ValueListenable<Duration> elapsed;

  @override
  State<WheelBoard> createState() => _WheelBoardState();
}

class _WheelBoardState extends State<WheelBoard> {
  /// 칸이 바뀔 때마다 바늘이 튕긴 각도.
  double _kick = 0;
  int? _under;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (_, constraints) => _wheel(min(_maxSize, constraints.maxWidth)));

  Widget _wheel(double size) {
    final result = widget.result, items = result?.items ?? widget.items;
    final slices = _slicesOf(items);
    final disc = RepaintBoundary(
      child: CustomPaint(size: Size.square(size), painter: _DiscPainter(items)),
    );
    return SizedBox(
      width: double.infinity,
      height: size + _needleTop,
      child: ValueListenableBuilder(
        valueListenable: widget.elapsed,
        builder: (context, elapsed, child) {
          final portion = result == null ? 1.0 : portionOf(elapsed, GameType.wheel.spinning);
          final angle = _angleOf(result, slices, portion);
          _bounce(slices, angle, portion);
          return Stack(
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                top: _needleTop,
                child: Transform.rotate(angle: angle * pi / 180, child: child),
              ),
              Positioned(
                top: _needleTop + (size - _hub) / 2,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.onSolid,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Color(0x33000F33), offset: Offset(0, 2), blurRadius: 10)],
                  ),
                  child: SizedBox.square(dimension: _hub),
                ),
              ),
              Transform.rotate(
                angle: -_kick * pi / 180,
                alignment: const Alignment(0, -.3),
                child: CustomPaint(size: const Size(28, 42), painter: _NeedlePainter(context.colors.fgBrand)),
              ),
            ],
          );
        },
        child: disc,
      ),
    );
  }

  void _bounce(List<({double start, double size})> slices, double angle, double portion) {
    if (portion >= 1) {
      _kick = 0;
      _under = null;
      return;
    }
    final under = _underOf(slices, angle);
    _kick = _under != null && under != _under ? min(26, 14 + (1 - portion) * 14) : _kick * .86;
    _under = under;
  }
}

class _DiscPainter extends CustomPainter {
  const _DiscPainter(this.items);

  final List<WheelItem> items;

  @override
  void paint(Canvas canvas, Size size) {
    // 웹처럼 100x100으로 보고 그린다
    canvas
      ..scale(size.width / 100)
      ..translate(50, 50);
    const radius = 49.0;
    final area = Rect.fromCircle(center: Offset.zero, radius: radius);
    final line = Paint()
      ..color = AppColors.onSolid
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..strokeJoin = StrokeJoin.round;
    final slices = _slicesOf(items);
    for (final (i, slice) in slices.indexed) {
      // 처음과 끝 칸이 같은 색으로 붙지 않게 한다
      final color = sliceColors[i > 0 && i == items.length - 1 && items.length % 6 == 1 ? 3 : i % 6];
      if (items.length == 1) {
        canvas.drawCircle(Offset.zero, radius, Paint()..color = color);
      } else {
        final path = Path()
          ..moveTo(0, 0)
          ..arcTo(area, (slice.start - 90) * pi / 180, slice.size * pi / 180, false)
          ..close();
        canvas
          ..drawPath(path, Paint()..color = color)
          ..drawPath(path, line);
      }
    }
    for (final (i, slice) in slices.indexed) {
      _write(canvas, items[i].name, slice);
    }
  }

  /// 좁은 칸에는 바깥에서 가운데로 눕혀 적는다.
  void _write(Canvas canvas, String name, ({double start, double size}) slice) {
    final isThin = slice.size < 24;
    final letters = name.characters;
    final text = TextPainter(
      text: TextSpan(
        text: letters.length > 6 ? '${letters.take(5)}…' : name,
        style: TextStyle(
          fontSize: isThin ? (slice.size < 14 ? 3.4 : 4.2) : (slice.size < 40 ? 5 : 6.2),
          fontWeight: AppFont.extraBold,
          color: inkColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas
      ..save()
      ..rotate((slice.start + slice.size / 2) * pi / 180);
    if (isThin) {
      canvas
        ..translate(0, -38)
        ..rotate(pi / 2)
        ..translate(5, 1.5);
    } else {
      canvas.translate(0, -35);
      // 긴 이름이 옆 칸으로 넘어가지 않게 칸의 폭에 맞춰 줄인다
      final width = slice.size < 180 ? 70 * tan(slice.size / 360 * pi) : 70.0;
      if (text.width > width) canvas.scale(width / text.width);
    }
    text.paint(canvas, Offset(-text.width / 2, -text.computeDistanceToActualBaseline(TextBaseline.alphabetic)));
    canvas.restore();
    text.dispose();
  }

  @override
  bool shouldRepaint(_DiscPainter old) => !listEquals(old.items, items);
}

class _NeedlePainter extends CustomPainter {
  const _NeedlePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // 웹의 "M13 33 2.5 12a11.5 11.5 0 1 1 21 0Z"를 옮긴 것이다
    final path = Path()
      ..moveTo(14, 39)
      ..lineTo(3.5, 18)
      ..arcToPoint(const Offset(24.5, 18), radius: const Radius.circular(11.5), largeArc: true)
      ..close();
    canvas
      ..drawPath(path, Paint()..color = color)
      ..drawPath(
        path,
        Paint()
          ..color = AppColors.onSolid
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  @override
  bool shouldRepaint(_NeedlePainter old) => old.color != color;
}
