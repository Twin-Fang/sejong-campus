import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/notice_snack_bar.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/home_data.dart';
import '../providers/home_data_providers.dart';
import 'home_section.dart';

/// 곧 올라올 공지: 이번 날짜는 모르므로 지난 게시일만 적고, 누르면 지난 원문이 열린다. 비었거나 받지 못하면 구역째 뺀다.
class UpcomingSection extends ConsumerWidget {
  const UpcomingSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(upcomingProvider).value ?? const <UpcomingNotice>[];
    if (rows.isEmpty) return const SizedBox.shrink();
    return HomeSection(
      title: '곧 올라올 공지',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionNote('해마다 비슷한 때에 올라온 학사 공지예요. 이번 날짜는 바뀔 수 있어요.'),
          const SizedBox(height: 8),
          for (final row in rows) _UpcomingRow(row: row),
        ],
      ),
    );
  }
}

class _UpcomingRow extends StatelessWidget {
  const _UpcomingRow({required this.row});

  final UpcomingNotice row;

  Future<void> _openOriginal(BuildContext context) async {
    if (!await openWebLink(row.url) && context.mounted) {
      showNotice(context, '원문을 열지 못했어요. 잠시 뒤 다시 시도해 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final [latest, ...earlier] = row.postedDates;
    return InkWell(
      onTap: () => _openOriginal(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(row.name, style: textTheme.bodyLarge),
            Text('지난번에는 ${monthDay(latest)}에 올라왔어요', style: textTheme.bodyMedium),
            Text('그 전에는 ${earlier.map(pastDateLabel).join(', ')}', style: textTheme.bodyMedium),
            Text(
              '지난 원문 보기',
              style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: context.colors.fgBrand),
            ),
          ],
        ),
      ),
    );
  }
}
