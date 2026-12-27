import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../domain/entities/game.dart';
import 'food_art.dart';
import 'game_colors.dart';
import 'game_stage.dart' show portionOf;

const _cell = 100.0;
const _tone = AppColors.artYellow;

// 웹의 Stage.tsx와 같은 움직임이다. 끝에서 살짝 지나쳤다가 돌아온다
const _curve = Cubic(.13, .68, .16, 1);
const _overAt = .93;
const _over = 14.0;

/// 지난 시간에 메뉴판이 올라간 자리.
double _offsetOf(LunchResult? result, Duration elapsed) {
  final to = -((result?.index ?? 1) - 1) * _cell;
  final at = _curve.transform(portionOf(elapsed, GameType.lunch.spinning));
  if (at >= 1) return to;
  final over = to - _over;
  return at < _overAt ? over * at / _overAt : over + _over * (at - _overAt) / (1 - _overAt);
}

/// 지난 시간에 맨 위에 보이는 칸.
int reelCellAt(LunchResult result, Duration elapsed) => (-_offsetOf(result, elapsed) / _cell).floor();

/// 위로 돌다가 멈추는 메뉴판. 세 칸이 보이고 가운데가 고른 것이다.
class LunchReel extends StatelessWidget {
  const LunchReel({super.key, required this.result, required this.foods, required this.elapsed});

  final LunchResult? result;

  /// 돌기 전에 보일 음식.
  final List<Food> foods;
  final ValueListenable<Duration> elapsed;

  @override
  Widget build(BuildContext context) {
    final cells =
        result?.reel ?? (foods.isEmpty ? const <Food>[] : [for (var i = 0; i < 3; i++) foods[i % foods.length]]);
    final strip = Column(mainAxisSize: MainAxisSize.min, children: [for (final food in cells) _FoodCell(food)]);
    return SizedBox(
      height: _cell * 3,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.r6),
              child: ColoredBox(
                color: _tone,
                child: Stack(
                  children: [
                    if (cells.isEmpty)
                      Center(
                        child: Text(
                          '고를 음식이 없어요',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: inkColor),
                        ),
                      )
                    else
                      ValueListenableBuilder(
                        valueListenable: elapsed,
                        builder: (_, elapsed, child) =>
                            Positioned(left: 0, right: 0, top: _offsetOf(result, elapsed), child: child!),
                        child: RepaintBoundary(child: strip),
                      ),
                    const _Veil(isTop: true),
                    const _Veil(isTop: false),
                  ],
                ),
              ),
            ),
          ),
          for (final isLeft in const [true, false])
            Positioned(
              left: isLeft ? 0 : null,
              right: isLeft ? null : 0,
              top: _cell * 1.5 - 12,
              child: CustomPaint(size: const Size(16, 24), painter: _ArrowPainter(context.colors.fgBrand, isLeft)),
            ),
        ],
      ),
    );
  }
}

class _FoodCell extends StatelessWidget {
  const _FoodCell(this.food);

  final Food food;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _cell,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s28),
      // 칸의 높이가 정해져 있어 더 키우면 잘린다. 결과는 아래에 큰 글자로도 나온다
      child: MediaQuery.withNoTextScaling(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 18,
          children: [
            FoodArt(food),
            Flexible(
              child: SizedBox(
                width: 170,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      keepWords(food.name),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 25,
                        height: 1.25,
                        fontWeight: AppFont.extraBold,
                        color: inkColor,
                      ),
                    ),
                    Text(
                      food.detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: AppFont.s14,
                        height: 1.4,
                        fontWeight: AppFont.semibold,
                        color: reelInkColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// 위아래 칸을 흐리게 덮는다.
class _Veil extends StatelessWidget {
  const _Veil({required this.isTop});

  final bool isTop;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    top: isTop ? 0 : null,
    bottom: isTop ? null : 0,
    height: _cell,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: isTop ? Alignment.topCenter : Alignment.bottomCenter,
          end: isTop ? Alignment.bottomCenter : Alignment.topCenter,
          colors: [_tone, _tone.withValues(alpha: .55)],
          stops: const [.1, 1],
        ),
      ),
    ),
  );
}

/// 가운데 칸을 가리키는 세모.
class _ArrowPainter extends CustomPainter {
  const _ArrowPainter(this.color, this.isLeft);

  final Color color;
  final bool isLeft;

  @override
  void paint(Canvas canvas, Size size) {
    final base = isLeft ? 0.0 : size.width, tip = size.width - base;
    canvas.drawPath(
      Path()
        ..moveTo(base, 0)
        ..lineTo(tip, size.height / 2)
        ..lineTo(base, size.height)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.color != color || old.isLeft != isLeft;
}
