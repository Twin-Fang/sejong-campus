import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/domain/entities/profile.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../notice/presentation/widgets/category_icon.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../domain/entities/home_data.dart';
import '../providers/home_data_providers.dart';
import '../providers/retry_student.dart';
import 'home_section.dart';

const _fieldWords = {ProfileField.gpa: '평점을', ProfileField.language: '어학 점수를', ProfileField.secondMajor: '복수전공·부전공을'};

/// 내 브레인의 요약: 숫자, 분야, 지원 자격 정보를 얼마나 넣었는지. 그래프는 내 브레인 화면에 있다.
class KnowledgeSection extends ConsumerWidget {
  const KnowledgeSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return HomeSection(
      title: '내 브레인',
      linkLabel: '크게 보기',
      onLink: () => context.push('/knowledge'),
      child: Loadable(
        value: ref.watch(activityProvider),
        onRetry: () => retryStudent(ref, activityProvider),
        builder: (activity) => activity == null ? const SizedBox.shrink() : _Summary(activity: activity),
      ),
    );
  }
}

class _Summary extends ConsumerWidget {
  const _Summary({required this.activity});

  final Activity activity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final profile = ref.watch(meProvider).value?.profile ?? const {};
    final next = ProfileField.values.where((f) => !profile.containsKey(f)).firstOrNull;
    final filled = ProfileField.values.where(profile.containsKey).length;
    final total = ProfileField.values.length;
    final unlocked = next == null ? 0 : activity.unlocks[next]!;
    final groups = activity.groups.where((g) => g.count > 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s12,
      children: [
        Row(
          children: [
            for (final (label, value) in [('저장한 공지', activity.saved), ('이번 주 마감', activity.closingThisWeek)])
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: textTheme.bodyMedium),
                    Text('$value', style: textTheme.headlineMedium),
                  ],
                ),
              ),
          ],
        ),
        if (groups.isEmpty) const SectionNote('저장하거나 열어 본 공지가 쌓이면 내 관심이 여기에 나와요.'),
        for (final group in groups)
          Row(
            spacing: AppSpace.s12,
            children: [
              LineIcon(group.category.iconPath, size: 20),
              Expanded(child: Text(group.category.label, style: textTheme.bodyLarge)),
              Text('${group.count}건', style: textTheme.bodyMedium),
            ],
          ),
        const SizedBox(height: AppSpace.s4),
        Text(next == null ? '지원 자격 정보를 모두 넣었어요' : '지원 자격 정보 $total개 중 $filled개를 넣었어요', style: textTheme.bodyLarge),
        Semantics(
          label: '$total개 중 $filled개 넣음',
          child: Row(
            spacing: AppSpace.s4,
            children: [
              for (var i = 0; i < total; i++)
                Expanded(child: Container(height: 6, color: i < filled ? colors.fgBrand : colors.bgNeutralWeak)),
            ],
          ),
        ),
        if (next != null)
          Align(
            alignment: Alignment.centerLeft,
            child: AppLinkButton(
              label: '${_fieldWords[next]} 넣으면 ${unlocked > 0 ? '$unlocked건을 더' : '더 많은 공지를'} 확인해 드려요',
              onPressed: () => context.go('/me?edit=${next.name}'),
            ),
          ),
      ],
    );
  }
}
