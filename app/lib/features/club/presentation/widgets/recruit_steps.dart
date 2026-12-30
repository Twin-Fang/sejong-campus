import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../domain/entities/club.dart';

const _dot = 11.0;

/// 뽑는 순서와 지금 단계. [onPick]을 주면 눌러서 그 단계를 본다.
class RecruitSteps extends StatelessWidget {
  const RecruitSteps({super.key, required this.process, required this.current, this.viewing, this.onPick});

  final RecruitProcess process;

  /// 모두 끝났으면 단계 수와 같다.
  final int current;
  final int? viewing;
  final ValueChanged<int>? onPick;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors, style = Theme.of(context).textTheme.bodyMedium;
    final onPick = this.onPick;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, label) in process.steps.indexed)
            Expanded(
              child: Semantics(
                selected: index == (viewing ?? current),
                button: onPick != null,
                child: InkWell(
                  onTap: onPick == null ? null : () => onPick(index),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpace.s8,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: _dot,
                              height: _dot,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: index <= current ? colors.fgBrand : colors.fgPlaceholder,
                              ),
                            ),
                            if (index < process.steps.length - 1)
                              Expanded(
                                child: Container(
                                  height: 3,
                                  color: index < current ? colors.fgBrand : colors.strokeWeak,
                                ),
                              ),
                          ],
                        ),
                        Text(
                          label,
                          style: style?.copyWith(
                            fontWeight: index == current ? AppFont.bold : AppFont.semibold,
                            color: index == current || index == viewing ? colors.fgNeutral : colors.fgMuted,
                            decoration: onPick != null && index == viewing ? TextDecoration.underline : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
