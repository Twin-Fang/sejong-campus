import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';

/// 별점. 글자로도 읽을 수 있게 점수를 함께 적는다.
class Stars extends StatelessWidget {
  const Stars(this.value, {super.key});

  final double value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final filled = value.round().clamp(0, 5);
    final score = value.toStringAsFixed(value % 1 == 0 ? 0 : 1);
    return Semantics(
      label: '별점 $score점',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s6,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '★' * filled,
                  style: TextStyle(color: colors.fgBrand),
                ),
                TextSpan(
                  text: '★' * (5 - filled),
                  style: TextStyle(color: colors.strokeWeak),
                ),
              ],
            ),
          ),
          Text(score, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}
