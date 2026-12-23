import 'package:flutter/material.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';

class StepBar extends StatelessWidget {
  const StepBar({super.key, required this.step, required this.total});

  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: '$total단계 중 $step단계',
      child: Row(
        spacing: AppSpace.s8,
        children: [
          for (var i = 0; i < total; i++)
            Expanded(
              child: Container(
                height: 5,
                decoration: BoxDecoration(
                  color: i < step ? colors.fgBrand : colors.bgNeutralWeak,
                  borderRadius: BorderRadius.circular(AppRadius.r1),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
