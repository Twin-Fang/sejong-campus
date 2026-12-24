import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../router/service_shell.dart';
import '../../domain/entities/club.dart';
import '../providers/club_pick_provider.dart';
import '../widgets/club_row.dart';
import '../widgets/clubs_view.dart';

/// 동아리의 첫 화면. 지금 지원할 수 있거나 곧 시작하는 모집을 모으고, 끝에는 분과로 가는 길을 둔다.
class ClubHomePage extends ConsumerWidget {
  const ClubHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 찾기 탭을 처음 열기 전에도 고른 분과가 남아 있게 한다
    ref.watch(clubPickProvider);
    final textTheme = Theme.of(context).textTheme;
    Widget heading(String text) => Semantics(header: true, child: Text(text, style: textTheme.titleLarge));
    return ClubsView(
      children: (clubs) {
        final open = clubs.where((club) => club.recruit?.status == RecruitStatus.open);
        final sections = {
          '지금 모집해요': open.where((club) => club.recruit!.endsOn != null).toList()
            ..sort((a, b) => a.recruit!.endsOn!.compareTo(b.recruit!.endsOn!)),
          '언제든 지원할 수 있어요': open.where((club) => club.recruit!.endsOn == null).toList(),
          '곧 모집을 시작해요': clubs.where((club) => club.recruit?.status == RecruitStatus.upcoming).toList()
            ..sort((a, b) => a.recruit!.startsOn.compareTo(b.recruit!.startsOn)),
        };
        return [
          if (sections.values.every((list) => list.isEmpty)) ...[
            Text(keepWords('모집이 시작되면 여기에 모아 드려요'), style: textTheme.bodyMedium),
            const SizedBox(height: AppSpace.s28),
          ],
          for (final MapEntry(key: title, value: list) in sections.entries)
            if (list.isNotEmpty) ...[
              heading('$title ${list.length}'),
              for (final club in list) ClubRow(club),
              const SizedBox(height: AppSpace.s28),
            ],
          heading('분과로 둘러보기'),
          for (final division in ClubDivision.values)
            if (clubs.where((club) => club.division == division).length case final count when count > 0)
              AppRow(
                label: division.label,
                value: '$count곳',
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                onTap: () {
                  ref.read(clubPickProvider.notifier).pick(division);
                  openServiceTab(context, '/clubs/find');
                },
              ),
        ];
      },
    );
  }
}
