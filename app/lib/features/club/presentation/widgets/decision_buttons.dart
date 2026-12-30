import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../domain/entities/club_office.dart';

/// 목록에서 바로 합격인지 정한다. 고른 것을 다시 누르면 정하기 전으로 돌아간다.
class DecisionButtons extends StatelessWidget {
  const DecisionButtons({super.key, required this.decision, required this.onChanged});

  final RecruitDecision? decision;
  final ValueChanged<RecruitDecision?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors, onChanged = this.onChanged;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.s6,
      children: [
        for (final it in RecruitDecision.values)
          Semantics(
            button: true,
            selected: it == decision,
            child: Material(
              color: it == decision ? colors.fgNeutral : colors.bgNeutralWeak,
              borderRadius: BorderRadius.circular(AppRadius.r3),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onChanged == null
                    ? null
                    : () {
                        AppHaptics.select();
                        onChanged(it == decision ? null : it);
                      },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        it.label,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: AppFont.bold,
                          color: it == decision ? colors.bgDefault : colors.fgMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
