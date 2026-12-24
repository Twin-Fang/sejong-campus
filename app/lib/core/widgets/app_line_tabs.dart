import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_font.dart';
import '../theme/app_haptics.dart';
import '../theme/app_motion.dart';
import '../theme/app_space.dart';

const _height = 44.0;
const _lineHeight = 2.0;

/// 여럿 가운데 하나를 고르는 탭. 바탕 없이 글자와 밑줄로만 고른 것을 보여 준다. 폭은 부모가 정한다.
class AppLineTabs<T> extends StatelessWidget {
  const AppLineTabs({super.key, required this.options, required this.selected, required this.onSelect});

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.labelLarge!;
    final index = options.indexWhere((option) => option.$1 == selected);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.strokeWeak)),
      ),
      child: Stack(
        children: [
          Row(
            children: [
              for (final (value, label) in options)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: value == selected,
                    child: InkWell(
                      onTap: () {
                        if (value == selected) return;
                        AppHaptics.select();
                        onSelect(value);
                      },
                      // 탭은 누르는 즉시 바뀌고 물결 효과도 남기지 않는다
                      splashFactory: NoSplash.splashFactory,
                      highlightColor: Colors.transparent,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: _height),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
                        // 글자를 크게 쓰는 기기에서 잘리지 않게 칸에 맞춰 줄인다
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AnimatedDefaultTextStyle(
                            duration: AppMotion.of(context, AppMotion.fast),
                            style: style.copyWith(
                              fontSize: AppFont.s15,
                              color: value == selected ? colors.fgNeutral : colors.fgSubtle,
                            ),
                            child: Text(
                              label,
                              // 칸이 좁아 더 키우면 탭마다 글자 크기가 달라진다
                              textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedAlign(
                duration: AppMotion.of(context, AppMotion.fast),
                curve: AppMotion.standard,
                alignment: Alignment(index * 2 / (options.length - 1) - 1, 1),
                child: FractionallySizedBox(
                  widthFactor: 1 / options.length,
                  child: Container(height: _lineHeight, color: colors.fgNeutral),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
