import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import 'showcase_poster.dart';

/// 고를 수 있는 포스터 색과 화면 낭독기가 읽는 이름.
const _names = {'#C3002F': '크림슨', '#0F6B4F': '초록', '#1D4ED8': '파랑', '#6D28D9': '보라', '#B45309': '주황', '#1A1C20': '검정'};

final posterColors = _names.keys.toList(growable: false);

const _swatch = 48.0;

class ColorSwatches extends StatelessWidget {
  const ColorSwatches({super.key, required this.selected, required this.onChanged});

  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpace.s8,
      runSpacing: AppSpace.s8,
      children: [
        // 웹에서 고른 다른 색도 그대로 남길 수 있게 함께 보인다
        for (final color in {...posterColors, selected.toUpperCase()})
          Semantics(
            button: true,
            selected: color == selected.toUpperCase(),
            label: _names[color] ?? '지금 색',
            child: InkResponse(
              onTap: () {
                AppHaptics.select();
                onChanged(color);
              },
              child: Container(
                width: _swatch,
                height: _swatch,
                padding: const EdgeInsets.all(AppSpace.s4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    width: AppSize.selectedStroke,
                    color: color == selected.toUpperCase() ? context.colors.fgNeutral : Colors.transparent,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(shape: BoxShape.circle, color: showcaseColor(color)),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
