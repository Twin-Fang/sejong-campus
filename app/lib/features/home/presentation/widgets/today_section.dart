import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../saves/presentation/providers/saves_provider.dart';
import '../../domain/entities/home_data.dart';
import '../providers/home_data_providers.dart';
import 'home_section.dart';

/// 오늘의 캠퍼스: 지금 진행 중인 행사와 오늘 마감하는 공지. 내용이 없는 묶음은 제목째 그리지 않는다.
class TodaySection extends ConsumerWidget {
  const TodaySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(eventsNowProvider);
    final closing = ref.watch(closingTodayProvider);
    final saves = ref.watch(savesProvider);
    final saved = {for (final n in (saves.isReloading ? null : saves.value) ?? const []) n.id};
    final me = ref.watch(meProvider);
    final interests = (me.isReloading ? null : me.value?.interests) ?? const [];
    final loading = (events.isLoading && !events.hasValue) || (closing.isLoading && !closing.hasValue);
    // 받지 못한 것과 정말 없는 것은 다르다. 받지 못했으면 "없어요"라고 하지 않는다
    final failed = events.hasError || closing.hasError;
    final eventRows = events.value ?? const <CampusEvent>[];
    final closingRows = closing.value ?? const <ClosingNotice>[];
    final textTheme = Theme.of(context).textTheme;

    return HomeSection(
      title: '오늘의 캠퍼스',
      linkLabel: '지도에서 보기',
      onLink: () => context.go('/map'),
      child: loading
          ? const Column(spacing: AppSpace.s12, children: [Skeleton(height: 40), Skeleton(height: 40)])
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (failed) ...[
                  const SectionNote('오늘의 소식을 다 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.'),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AppLinkButton(
                      label: '다시 시도하기',
                      onPressed: () {
                        ref.invalidate(eventsNowProvider);
                        ref.invalidate(closingTodayProvider);
                      },
                    ),
                  ),
                ] else if (eventRows.isEmpty && closingRows.isEmpty)
                  const SectionNote('오늘은 열리는 행사와 마감이 없어요. 관심 지도에서 다가오는 행사를 볼 수 있어요.'),
                if (eventRows.isNotEmpty) ...[
                  Text('지금 진행 중', style: textTheme.bodyLarge),
                  for (final event in eventRows) _EventRow(event: event),
                  const SizedBox(height: AppSpace.s16),
                ],
                if (closingRows.isNotEmpty) ...[
                  Text('오늘 마감', style: textTheme.bodyLarge),
                  for (final ClosingNotice(:notice) in closingRows)
                    _TimeRow(
                      noticeId: notice.id,
                      big: notice.applyEndTime == null ? '오늘까지' : '오늘',
                      small: notice.applyEndTime == null ? '' : '${notice.applyEndTime}까지',
                      title: notice.title,
                      detail: [
                        saved.contains(notice.id)
                            ? '저장한 공지'
                            : (interests.contains(notice.category)
                                  ? '내 관심: ${notice.category.label}'
                                  : notice.category.label),
                        if (saved.contains(notice.id)) _closesIn(notice.applyEndTime),
                      ].where((s) => s.isNotEmpty).join(' · '),
                    ),
                ],
              ],
            ),
    );
  }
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

/// 마감까지 몇 시간 남았는지. 지났거나 시각을 모르면 빈 글이다(없는 긴박감을 만들지 않는다).
String _closesIn(String? applyEndTime) {
  if (applyEndTime == null) return '';
  final [hour, minute] = applyEndTime.split(':').map(int.parse).toList();
  final now = seoulNow();
  final left = (DateTime(now.year, now.month, now.day, hour, minute).difference(now).inSeconds / 3600).floor();
  if (left < 0) return '';
  return left == 0 ? '한 시간 안에 닫혀요' : '$left시간 뒤에 닫혀요';
}
