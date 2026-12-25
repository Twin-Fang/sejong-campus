import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../../saves/presentation/widgets/save_button.dart';
import '../../domain/entities/home_data.dart';
import '../providers/home_data_providers.dart';
import '../providers/retry_student.dart';
import '../providers/week_provider.dart';
import 'home_section.dart';
import 'topic_lists.dart';

const _first = 3;

/// 나에게 맞는 공지. 3건을 먼저 보이고 나머지는 펼친다. 첫 구역의 오늘에 나온 공지는 뺀다.
class FitList extends ConsumerStatefulWidget {
  const FitList({super.key});

  @override
  ConsumerState<FitList> createState() => _FitListState();
}

class _FitListState extends ConsumerState<FitList> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    return Loadable(
      value: ref.watch(recommendationsProvider),
      onRetry: () => retryStudent(ref, recommendationsProvider),
      builder: _rows,
    );
  }

  Widget _rows(List<Recommendation> found) {
    final today = {for (final item in ref.watch(weekProvider).days.first.items) item.noticeId};
    final rows = [
      for (final row in found)
        if (!today.contains(row.notice.id)) row,
    ];
    if (rows.isEmpty) return const EmptyTopic('관심 분야에 맞는 새 공지가 올라오면 여기에 보여요.');
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in _all ? rows : rows.take(_first))
          HomeRow(
            notice: row.notice,
            onTap: () => context.push('/notices/${row.notice.id}'),
            trailing: SaveButton(notice: row.notice),
            children: [
              Text(keepWords(row.notice.title), style: textTheme.bodyLarge),
              Text('${row.verdict.label} · ${row.why}', style: textTheme.bodyMedium),
              Text(
                leftLabel(row.notice.applyEnd),
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: AppFont.bold,
                  color: row.notice.applyEnd == null ? null : context.colors.fgBrand,
                ),
              ),
            ],
          ),
        if (!_all && rows.length > _first)
          AppButton(
            label: '${rows.length - _first}개 더 보기',
            neutral: true,
            onPressed: () => setState(() => _all = true),
          ),
      ],
    );
  }
}
