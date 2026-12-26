import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../domain/entities/game.dart';
import '../../domain/game_rules.dart';
import 'game_colors.dart';
import 'game_stage.dart' show portionOf;

const _height = 250.0;
const _rows = 10;
const _token = 13.0;

// 웹의 Stage.tsx와 같은 움직임이다. 내려간 뒤에 덮어 둔 결과가 열린다

/// 끝까지 내려가는 시간.
const ladderTravel = Duration(milliseconds: 3400);
const _open = Duration(milliseconds: 260);

/// 모든 화면에서 같은 빠르기로 내려가게, 가로 길이는 정해 둔 폭으로 잰다.
const _nominalWidth = 360.0;

/// 모두가 한꺼번에 타고 내려오는 사다리. 가로줄은 탈 때 생긴다.
class LadderBoard extends StatelessWidget {
  const LadderBoard({
    super.key,
    required this.result,
    required this.names,
    required this.elapsed,
    required this.isMoving,
  });

  final LadderResult? result;

  /// 타기 전에 보일 사람.
  final List<String> names;
  final ValueListenable<Duration> elapsed;
  final bool isMoving;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    final result = this.result, names = result?.names ?? this.names;
    final style = textTheme.bodyMedium?.copyWith(fontWeight: AppFont.bold, height: 1.35);
    // 여덟 명까지 나란히 서서 더 키우면 이름이 한 글자씩 끊긴다. 결과는 아래에 큰 글자로도 나온다
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: names.length > 4 ? 1 : 1.3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (i, name) in names.indexed)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: AppSpace.s8),
                    child: Text(
                      name,
                      textAlign: TextAlign.center,
                      style: style?.copyWith(color: personColors[i % personColors.length]),
                    ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s6, bottom: AppSpace.s16),
            child: SizedBox(
              height: _height,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _LadderPainter(
                    count: names.length,
                    result: result,
                    elapsed: elapsed,
                    rail: colors.strokeWeak,
                    ground: colors.bgDefault,
                  ),
                  child: result != null ? null : const Center(child: _Before()),
                ),
              ),
            ),
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < names.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s2),
                      child: result == null
                          ? _Outcome(text: '?', isHit: false, style: style)
                          : _OpeningOutcome(
                              text: result.outcomes[i],
                              isHit: !isMoving && result.outcomes[i] != pass,
                              elapsed: elapsed,
                              style: style,
                            ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Before extends StatelessWidget {
  const _Before();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: AppSpace.s12),
    decoration: BoxDecoration(
      color: context.colors.bgDefault,
      border: Border.all(color: context.colors.strokeWeak),
      borderRadius: BorderRadius.circular(AppRadius.r3),
    ),
    child: Text('타면 가로줄이 생겨요', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
  );
}

/// 사다리 아래의 결과. 다 내려갈 때까지 물음표로 덮어 둔다.
class _OpeningOutcome extends StatelessWidget {
  const _OpeningOutcome({required this.text, required this.isHit, required this.elapsed, required this.style});

  final String text;
  final bool isHit;
  final ValueListenable<Duration> elapsed;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: elapsed,
    builder: (_, elapsed, child) {
      final opened = portionOf(elapsed - ladderTravel, _open);
      return Stack(
        fit: StackFit.passthrough,
        children: [
          Transform.scale(
            scale: .6 + .4 * opened,
            child: Opacity(opacity: opened, child: child),
          ),
          if (opened < 1)
            Positioned.fill(
              child: Opacity(
                opacity: 1 - opened,
                child: _Outcome(text: '?', isHit: false, style: style),
              ),
            ),
        ],
      );
    },
    child: _Outcome(text: text, isHit: isHit, style: style),
  );
}

class _Outcome extends StatelessWidget {
  const _Outcome({required this.text, required this.isHit, required this.style});

  final String text;
  final bool isHit;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: 54),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 1, vertical: AppSpace.s8),
      decoration: BoxDecoration(
        color: isHit ? colors.fgBrand : colors.bgNeutralWeak,
        borderRadius: BorderRadius.circular(AppRadius.r3),
      ),
      child: Text(
        // 좁은 칸에서는 낱말도 나눠야 다 보인다
        text.length > 4 ? text : keepWords(text),
        textAlign: TextAlign.center,
        style: style?.copyWith(color: isHit ? AppColors.onSolid : colors.fgNeutral),
      ),
    );
  }
}

class _LadderPainter extends CustomPainter {
  _LadderPainter({
    required this.count,
    required this.result,
    required this.elapsed,
    required this.rail,
    required this.ground,
  }) : super(repaint: elapsed);

  final int count;
  final LadderResult? result;
  final ValueListenable<Duration> elapsed;
  final Color rail;
  final Color ground;

  @override
  void paint(Canvas canvas, Size size) {
    double x(int column) => (column + .5) / count * size.width;
    double y(int row) => row / _rows * _height;
    final rails = Path();
    for (var i = 0; i < count; i++) {
      rails
        ..moveTo(x(i), 0)
        ..lineTo(x(i), _height);
    }
    final result = this.result;
    for (final rung in result?.rungs ?? const <Rung>[]) {
      rails
        ..moveTo(x(rung.column), y(rung.row + 1))
        ..lineTo(x(rung.column + 1), y(rung.row + 1));
    }
    canvas.drawPath(rails, _line(rail, 4));
    if (result == null) return;
    final portion = portionOf(elapsed.value, ladderTravel);
    final tokens = <(Offset, Color)>[];
    for (var i = 0; i < count; i++) {
      final path = ladderPath(result.rungs, i), color = personColors[i % personColors.length];
      final lengths = [
        for (var k = 1; k < path.length; k++)
          (path[k].row - path[k - 1].row).abs() * _height / _rows +
              (path[k].column - path[k - 1].column).abs() * _nominalWidth / count,
      ];
      var left = portion * lengths.fold(0, (sum, it) => sum + it);
      var at = Offset(x(path.first.column), 0);
      final trail = Path()..moveTo(at.dx, at.dy);
      for (var k = 0; k < lengths.length; k++) {
        final next = Offset(x(path[k + 1].column), y(path[k + 1].row));
        final part = portion >= 1 ? 1.0 : (left / lengths[k]).clamp(0.0, 1.0);
        at = Offset.lerp(at, next, part)!;
        trail.lineTo(at.dx, at.dy);
        left -= lengths[k];
        if (left <= 0 && portion < 1) break;
      }
      canvas.drawPath(trail, _line(color, 6));
      tokens.add((at, color));
    }
    for (final (at, color) in tokens) {
      canvas
        ..drawCircle(at, _token + 3, Paint()..color = ground)
        ..drawCircle(at, _token, Paint()..color = color);
    }
  }

  Paint _line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  bool shouldRepaint(_LadderPainter old) => old.result != result || old.count != count;
}
