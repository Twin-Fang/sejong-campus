import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/notice_detail.dart';
import '../verdict_line.dart';

/// 조건 한 줄: 결과 기호, 조건, 근거 문장, 무엇과 견줬는지. 로그인 전에는 조건과 근거만 보인다.
class ConditionRow extends StatelessWidget {
  const ConditionRow({super.key, required this.condition});

  final Condition condition;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final result = condition.result;
    final fill = fillLabel(condition);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s10,
        children: [
          if (result != null)
            LineIcon(
              switch (result) {
                ConditionResult.match => checkIcon,
                ConditionResult.mismatch => noIcon,
                ConditionResult.unknown => unknownIcon,
              },
              size: 22,
              color: result == ConditionResult.mismatch ? context.colors.fgCritical : null,
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s2,
              children: [
                Text(condition.text, style: textTheme.bodyLarge),
                Text('“${condition.evidence}”', style: textTheme.bodyMedium?.copyWith(color: context.colors.fgSubtle)),
                if (condition.basis case final basis?) Text(basis, style: textTheme.bodyMedium),
                if (fill != null)
                  AppLinkButton(
                    label: fill,
                    onPressed: () => context.go('/me?edit=${condition.field == 'GPA' ? 'gpa' : 'language'}'),
                  ),
              ],
            ),
          ),
          if (result != null && fill == null) Text(result.label, style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}
