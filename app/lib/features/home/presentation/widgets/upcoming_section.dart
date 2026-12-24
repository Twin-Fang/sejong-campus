import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../domain/entities/home_data.dart';
import '../providers/home_data_providers.dart';
import 'home_section.dart';

/// 곧 올라올 공지: 이번 날짜는 모르므로 지난번 게시일만 적는다. 누르면 지난 원문이 열린다.
class UpcomingSection extends ConsumerWidget {
  const UpcomingSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return HomeSection(
      title: '곧 올라올 공지',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionNote('해마다 비슷한 때에 올라온 학사 공지예요. 이번 날짜는 바뀔 수 있어요.'),
          const SizedBox(height: 8),
          Loadable(
            value: ref.watch(upcomingProvider),
            onRetry: () => ref.invalidate(upcomingProvider),
            builder: (rows) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (rows.isEmpty) const SectionNote('올라올 때가 가까워지면 여기에 보여요.'),
                for (final row in rows) _UpcomingRow(row: row),
              ],
            ),
          ),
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
      showErrorNotice(context, '원문을 열지 못했어요. 잠시 뒤 다시 시도해 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => _openOriginal(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          spacing: AppSpace.s12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s2,
                children: [
                  Text(row.name, style: textTheme.bodyLarge),
                  Text('지난번에는 ${monthDay(row.postedDates.first)}에 올라왔어요', style: textTheme.bodyMedium),
                ],
              ),
            ),
            LineIcon('M9 6l6 6-6 6', size: AppSpace.s20, color: context.colors.fgSubtle),
          ],
        ),
      ),
    );
  }
}
