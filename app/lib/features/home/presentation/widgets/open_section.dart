import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/notice_snack_bar.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../providers/home_data_providers.dart';
import 'home_section.dart';

/// 지금 신청할 수 있어요: 마감이 가까운 순서. 분야를 누르면 그 분야만, 다시 누르면 모두 보인다.
class OpenSection extends ConsumerStatefulWidget {
  const OpenSection({super.key});

  @override
  ConsumerState<OpenSection> createState() => _OpenSectionState();
}

class _OpenSectionState extends ConsumerState<OpenSection> {
  bool _loading = false;
  // 앞서 누른 것의 응답은 버튼을 되살리거나 실패를 알리지 않는다
  int _turn = 0;

  Future<void> _load(NoticeCategory? category, {bool more = false}) async {
    final turn = ++_turn;
    setState(() => _loading = true);
    try {
      await ref.read(openListProvider.notifier).load(category, more: more);
    } catch (error) {
      if (mounted && turn == _turn) showNotice(context, errorMessageOf(error));
    }
    if (mounted && turn == _turn) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(openListProvider);
    // 신청할 수 있는 글이 하나도 없으면 구역째 뺀다
    if (list.value case final value? when value.page.total == 0 && value.category == null) {
      return const SizedBox.shrink();
    }
    final textTheme = Theme.of(context).textTheme;
    return HomeSection(
      title: '지금 신청할 수 있어요',
      child: Loadable(
        value: list,
        onRetry: () => ref.invalidate(openListProvider),
        builder: (data) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: AppSpace.s8,
                children: [
                  for (final category in NoticeCategory.values)
                    if ((data.counts[category] ?? 0) > 0)
                      AppChip(
                        label: '${category.label} ${data.counts[category]}',
                        selected: data.category == category,
                        onTap: () => _load(data.category == category ? null : category),
                      ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s8),
            for (final notice in data.page.rows)
              HomeRow(
                notice: notice,
                onTap: () => context.push('/notices/${notice.id}'),
                children: [
                  Text(
                    leftLabel(notice.applyEnd),
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: AppFont.bold,
                      color: notice.applyEnd != null && daysLeft(notice.applyEnd!) <= 3 ? context.colors.fgBrand : null,
                    ),
                  ),
                  Text(keepWords(notice.title), style: textTheme.bodyLarge),
                  Text(notice.source, style: textTheme.bodyMedium),
                ],
              ),
            if (data.page.rows.length < data.page.total)
              AppButton(
                label: '${data.page.total - data.page.rows.length}개 더 보기',
                neutral: true,
                onPressed: _loading ? null : () => _load(data.category, more: true),
              ),
          ],
        ),
      ),
    );
  }
}
