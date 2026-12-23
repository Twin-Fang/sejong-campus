import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../saves/presentation/providers/saves_provider.dart';
import '../../domain/entities/home_data.dart';
import '../providers/home_data_providers.dart';
import 'home_section.dart';

/// 오늘 마감하는 공지. 같은 시각에 닫히는 것은 시각을 한 번만 적고 묶는다. 첫 화면에 크게 보인 한 건은 뺀다.
class ClosingSection extends ConsumerWidget {
  const ClosingSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final closing = ref.watch(closingTodayProvider);
    final saves = ref.watch(savesProvider);
    final saved = {for (final n in (saves.isReloading ? null : saves.value) ?? const []) n.id};
    final me = ref.watch(meProvider);
    final interests = (me.isReloading ? null : me.value?.interests) ?? const [];
    final urgent = ref.watch(urgentProvider).value?.notice.id;
    final all = closing.value ?? const <ClosingNotice>[];
    final groups = SplayTreeMap<String, List<Notice>>();
    for (final ClosingNotice(:notice) in all) {
      if (notice.id != urgent) (groups[notice.applyEndTime ?? _noTime] ??= []).add(notice);
    }
    final textTheme = Theme.of(context).textTheme;

    return HomeSection(
      title: '오늘 마감',
      linkLabel: '공지 모두 보기',
      onLink: () => context.push('/notices'),
      child: closing.isLoading && !closing.hasValue
          ? const Column(spacing: AppSpace.s12, children: [Skeleton(height: 40), Skeleton(height: 40)])
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 받지 못한 것과 정말 없는 것은 다르다. 받지 못했으면 "없어요"라고 하지 않는다
                if (closing.hasError)
                  _Failed('오늘 마감하는 공지를 불러오지 못했어요.', () => ref.invalidate(closingTodayProvider))
                else if (groups.isEmpty)
                  SectionNote(all.isEmpty ? '오늘 마감하는 공지는 없어요. 다른 공지를 둘러보세요.' : '오늘 마감은 위에 있는 한 건이에요.'),
                for (final MapEntry(key: time, value: notices) in groups.entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s8),
                    child: Wrap(
                      spacing: AppSpace.s8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          time == _noTime ? '오늘까지' : '$time까지',
                          style: textTheme.bodyLarge?.copyWith(color: context.colors.fgBrand),
                        ),
                        if (time != _noTime) Text(closesIn(time), style: textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  for (final notice in notices)
                    HomeRow(
                      notice: notice,
                      onTap: () => context.push('/notices/${notice.id}'),
                      children: [
                        Text(keepWords(notice.title), style: textTheme.bodyLarge),
                        Text(
                          saved.contains(notice.id)
                              ? '저장한 공지'
                              : (interests.contains(notice.category)
                                    ? '내 관심: ${notice.category.label}'
                                    : notice.category.label),
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                ],
              ],
            ),
    );
  }
}

/// 시각을 모르는 마감. 어느 시각보다 뒤에 온다.
const _noTime = '99';

/// 지금 진행 중인 행사. 없으면 구역을 그리지 않는다.
class EventsSection extends ConsumerWidget {
  const EventsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(eventsNowProvider);
    final rows = events.value ?? const <CampusEvent>[];
    if (rows.isEmpty && !events.hasError) return const SizedBox.shrink();
    return HomeSection(
      title: '지금 진행 중',
      linkLabel: '지도에서 보기',
      onLink: () => context.go('/map'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (events.hasError) _Failed('진행 중인 행사를 불러오지 못했어요.', () => ref.invalidate(eventsNowProvider)),
          for (final event in rows) _EventRow(event: event),
        ],
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed(this.message, this.onRetry);

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SectionNote('$message 잠시 뒤 다시 시도해 주세요.'),
      AppLinkButton(label: '다시 시도하기', onPressed: onRetry),
    ],
  );
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event});

  final CampusEvent event;

  @override
  Widget build(BuildContext context) {
    final (big, small) = _clock(event);
    final posted = '${monthDay(event.notice.postedAt)} 게시';
    return _TimeRow(
      noticeId: event.notice.id,
      big: big,
      small: small,
      title: event.notice.title,
      detail: [
        event.buildings.first,
        for (final building in event.buildings.skip(1)) '$building에서도 열림',
        if (!event.timeKnown) posted,
      ].join(' · '),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.noticeId,
    required this.big,
    required this.small,
    required this.title,
    required this.detail,
  });

  final String noticeId;
  final String big;
  final String small;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => context.push('/notices/$noticeId'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s12,
          children: [
            // 글자를 키우면 시각 칸도 같이 넓어져 "오늘까지"가 잘리지 않는다
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(16) * 5.25,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(big, style: textTheme.bodyLarge?.copyWith(color: context.colors.fgBrand)),
                  if (small.isNotEmpty) Text(small, style: textTheme.labelSmall),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s2,
                children: [
                  Text(title, style: textTheme.bodyLarge),
                  Text(detail, style: textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 줄 앞에 적는 때: 시작 시각과 끝나는 때. 시각을 모르면 ("시간 미정", "").
(String, String) _clock(CampusEvent event) {
  bool hasTime(String? iso) => iso != null && iso.length > 10;
  final CampusEvent(:start, :end) = event;
  if (!event.timeKnown || !hasTime(start)) return ('시간 미정', '');
  if (!hasTime(end)) return (start.substring(11, 16), '');
  final day = DateTime.parse(end!);
  final days = daysLeft(day);
  final prefix = days <= 0 ? '' : (days == 1 ? '내일 ' : '${monthDay(day)} ');
  return (start.substring(11, 16), '$prefix${end.substring(11, 16)}까지');
}
