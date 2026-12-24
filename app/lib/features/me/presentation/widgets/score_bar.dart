import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';

/// 전체 가운데 얼마인지 보이는 막대. [value]는 0부터 1 사이다.
class ScoreBar extends StatelessWidget {
  const ScoreBar({super.key, required this.value, this.label});

  final double value;
  final String? label;

  @override
  Widget build(BuildContext context) => LinearProgressIndicator(
    value: value.clamp(0, 1),
    minHeight: 6,
    color: context.colors.fgBrand,
    backgroundColor: context.colors.bgNeutralWeak,
    borderRadius: BorderRadius.circular(AppRadius.r1),
    semanticsLabel: label,
  );
}
