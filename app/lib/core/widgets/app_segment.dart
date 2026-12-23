import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_font.dart';
import '../theme/app_haptics.dart';
import '../theme/app_motion.dart';
import '../theme/app_space.dart';

const _inset = 3.0; // 바깥 테두리와 고른 칸 사이

/// 여럿 가운데 하나를 고르는 스위치. 고른 칸은 검정으로 채운다. 폭은 부모가 정한다.
class AppSegment<T> extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: AppFont.s14);
    final duration = AppMotion.of(context, AppMotion.fast);
    return Material(
      color: floating ? colors.bgFloating : colors.bgNeutralWeak,
      shape: StadiumBorder(side: floating ? BorderSide(color: colors.strokeWeak) : BorderSide.none),
      child: Padding(
        padding: const EdgeInsets.all(_inset),
        child: Row(
          children: [
            for (final (value, label) in options)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: value == selected,
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () {
                      if (value == selected) return;
                      AppHaptics.select();
                      onSelect(value);
                    },
                    child: AnimatedContainer(
                      duration: duration,
                      curve: AppMotion.standard,
                      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: AppSpace.s10),
                      decoration: ShapeDecoration(
                        color: value == selected ? colors.fgNeutral : colors.fgNeutral.withValues(alpha: 0),
                        shape: const StadiumBorder(),
                      ),
                      // 글자를 크게 쓰는 기기에서 잘리지 않게 칸에 맞춰 줄인다
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: AnimatedDefaultTextStyle(
                          duration: duration,
                          style: style!.copyWith(color: value == selected ? colors.bgDefault : colors.fgNeutral),
                          child: Text(label),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
