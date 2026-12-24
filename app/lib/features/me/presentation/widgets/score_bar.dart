import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';

/// 전체 가운데 얼마인지 보이는 막대. [value]는 0부터 1 사이다. 같은 값이 글로 곁에 있어 화면 낭독기는 읽지 않는다.
class ScoreBar extends StatelessWidget {
  const ScoreBar({super.key, required this.value});

  final double value;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LinearProgressIndicator(
      value: value.clamp(0, 1),
      minHeight: 6,
      color: context.colors.fgBrand,
      backgroundColor: context.colors.bgNeutralWeak,
      borderRadius: BorderRadius.circular(AppRadius.r1),
    ),
  );
}
