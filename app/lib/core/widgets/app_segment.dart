import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_font.dart';
import '../theme/app_haptics.dart';
import '../theme/app_motion.dart';
import '../theme/app_space.dart';

const _inset = 3.0; // 바깥 테두리와 고른 칸 사이
const _pinch = .3; // 가장 길게 늘어났을 때 허리가 잘록해지는 정도(높이에 대한 비율)

// 가는 쪽 끝이 먼저 닿고, 떠나는 쪽 끝이 뒤따라온다
const _head = Interval(0, .62, curve: Curves.easeOutCubic);
const _tail = Interval(.18, 1, curve: Curves.easeInOutCubic);

/// 여럿 가운데 하나를 고르는 스위치. 고른 칸은 검정이고, 바꾸면 물처럼 흘러 옮겨 간다. 폭은 부모가 정한다.
class AppSegment<T> extends StatefulWidget {
  const AppSegment({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
    this.floating = false,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelect;

  /// 지도처럼 그림 위에 뜨는 스위치면 바탕을 채우고 테두리를 두른다.
  final bool floating;

  @override
  State<AppSegment<T>> createState() => _AppSegmentState<T>();
}

class _AppSegmentState<T> extends State<AppSegment<T>> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: AppMotion.flow, value: 1);

  /// 떠난 자리의 왼쪽과 오른쪽 끝. 칸 하나의 폭이 1이다.
  late (double, double) _from = _spotOf(widget);

  static (double, double) _spotOf<T>(AppSegment<T> segment) {
    final index = segment.options.indexWhere((option) => option.$1 == segment.selected).toDouble();
    return (index, index + 1);
  }

  /// [to]로 흘러가는 물방울의 지금 양 끝.
  (double, double) _toward((double, double) to) {
    final forward = to.$1 > _from.$1;
    final head = _head.transform(_time.value), tail = _tail.transform(_time.value);
    return (
      _from.$1 + (to.$1 - _from.$1) * (forward ? tail : head),
      _from.$2 + (to.$2 - _from.$2) * (forward ? head : tail),
    );
  }

  @override
  void didUpdateWidget(AppSegment<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected == oldWidget.selected) return;
    // 흐르는 도중에 또 바꾸면 그 자리에서 이어서 흐른다
    _from = _toward(_spotOf(oldWidget));
    MediaQuery.disableAnimationsOf(context) ? _time.value = 1 : _time.forward(from: 0);
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: AppFont.s14);
    return Material(
      color: widget.floating ? colors.bgFloating : colors.bgNeutralWeak,
      shape: StadiumBorder(side: widget.floating ? BorderSide(color: colors.strokeWeak) : BorderSide.none),
      child: Padding(
        padding: const EdgeInsets.all(_inset),
        child: AnimatedBuilder(
          animation: _time,
          builder: (context, _) {
            final (left, right) = _toward(_spotOf(widget));
            return CustomPaint(
              painter: _DropPainter(left, right, widget.options.length, colors.fgNeutral),
              child: Row(
                children: [
                  for (final (index, (value, label)) in widget.options.indexed)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: value == widget.selected,
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: () {
                            if (value == widget.selected) return;
                            AppHaptics.select();
                            widget.onSelect(value);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: AppSpace.s10),
                            // 글자를 크게 쓰는 기기에서 잘리지 않게 칸에 맞춰 줄인다
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label,
                                style: style!.copyWith(
                                  // 물방울이 덮은 만큼 글자색이 바뀐다
                                  color: Color.lerp(
                                    colors.fgNeutral,
                                    colors.bgDefault,
                                    math.max(0.0, math.min(right, index + 1.0) - math.max(left, index.toDouble())),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 고른 칸을 채우는 물방울. 한 칸보다 길게 늘어난 만큼 허리가 잘록해진다.
class _DropPainter extends CustomPainter {
  const _DropPainter(this.left, this.right, this.count, this.color);

  final double left;
  final double right;
  final int count;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / count, h = size.height;
    final l = left * cell, r = right * cell, radius = Radius.circular(h / 2);
    final waist = h * _pinch * math.min(1, math.max(0, right - left - 1));
    final a = math.min(l + h / 2, (l + r) / 2), b = math.max(r - h / 2, (l + r) / 2), mid = (l + r) / 2;
    canvas.drawPath(
      Path()
        ..moveTo(a, 0)
        ..quadraticBezierTo(mid, waist * 2, b, 0)
        ..arcToPoint(Offset(b, h), radius: radius)
        ..quadraticBezierTo(mid, h - waist * 2, a, h)
        ..arcToPoint(Offset(a, 0), radius: radius)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_DropPainter old) => left != old.left || right != old.right || color != old.color;
}
