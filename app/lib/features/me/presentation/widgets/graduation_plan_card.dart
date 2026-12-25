import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/section_failed.dart';
import '../providers/me_data_providers.dart';
import 'detail_layout.dart';

/// "그래서 무엇을 해야 하는지". AI가 졸업까지 남은 요건을 보고 먼저 할 일을 정리한다. 처음에는 몇 초가 걸린다.
class GraduationPlanCard extends ConsumerWidget {
  const GraduationPlanCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final async = ref.watch(graduationPlanProvider);
    final plan = currentOf(async);
    final failed = plan == null && async.hasError && !async.isLoading;
    return Container(
      padding: const EdgeInsets.all(AppSpace.s20),
      decoration: BoxDecoration(color: colors.bgBrandWeak, borderRadius: BorderRadius.circular(AppRadius.r4)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s8,
        children: [
          Semantics(
            header: true,
            child: Text('먼저 할 일', style: textTheme.bodyLarge?.copyWith(color: colors.fgBrand)),
          ),
          if (plan != null) ...[
            Text(keepWords(plan.headline), style: textTheme.titleLarge),
            for (final (index, step) in plan.steps.indexed)
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s8),
                child: MergeSemantics(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpace.s12,
                    children: [
                      Text('${index + 1}', style: textTheme.titleLarge?.copyWith(color: colors.fgBrand)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(keepWords(step.title), style: textTheme.titleLarge),
                            Text(keepWords(step.reason), style: textTheme.bodyMedium),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AppSpace.s8),
            const MutedText('남은 학점, 졸업 인증, 필수과목 이름만 AI에 보내 정리했어요. 신청하기 전에 학과 사무실에 확인해 주세요.'),
          ] else if (failed)
            SectionFailed(
              '지금은 할 일을 정리하지 못했어요. 남은 요건은 아래에서 볼 수 있어요.',
              onRetry: () => ref.invalidate(graduationPlanProvider),
            )
          else ...[
            const MutedText('AI가 남은 요건을 살펴보고 있어요.'),
            const Skeleton(height: 24),
            const Skeleton(height: 48),
            const Skeleton(height: 48),
          ],
        ],
      ),
    );
  }
}
