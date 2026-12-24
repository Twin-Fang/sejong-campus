import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/home_data.dart';
import '../providers/home_data_providers.dart';
import 'home_section.dart';

const _first = 3;

/// 곧 올라올 공지: 이번 날짜는 모르므로 지난번 게시일만 적고 3건을 먼저 보인다. 누르면 지난 원문이 열린다. 비었거나 받지 못하면 구역째 뺀다.
class UpcomingSection extends ConsumerStatefulWidget {
  const UpcomingSection({super.key});

  @override
  ConsumerState<UpcomingSection> createState() => _UpcomingSectionState();
}

class _UpcomingSectionState extends ConsumerState<UpcomingSection> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final rows = ref.watch(upcomingProvider).value ?? const <UpcomingNotice>[];
    if (rows.isEmpty) return const SizedBox.shrink();
    return HomeSection(
      title: '곧 올라올 공지',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionNote('해마다 비슷한 때에 올라온 학사 공지예요. 이번 날짜는 바뀔 수 있어요.'),
          const SizedBox(height: 8),
          for (final row in _all ? rows : rows.take(_first)) _UpcomingRow(row: row),
          if (!_all && rows.length > _first)
            AppButton(
              label: '${rows.length - _first}개 더 보기',
              neutral: true,
              onPressed: () => setState(() => _all = true),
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
