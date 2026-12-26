import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../router/locations.dart';
import '../../../me/domain/entities/timetable.dart';
import '../../../me/presentation/providers/me_data_providers.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../providers/week_provider.dart';
import 'home_section.dart';

const _dotSize = 6.0;
const _maxDots = 3;
const _timeWidth = 56.0;

/// 홈의 첫 구역. 오늘을 한 문장으로 말하고, 날짜 띠에서 고른 날의 수업과 마감을 보인다.
class WeekSection extends ConsumerStatefulWidget {
  const WeekSection({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  ConsumerState<WeekSection> createState() => _WeekSectionState();
}

class _WeekSectionState extends ConsumerState<WeekSection> {
  DateTime? _picked;

  @override
  Widget build(BuildContext context) {
    final week = ref.watch(weekProvider);
    final loggedIn = ref.watch(sessionTokenProvider) != null;
    final claimable = currentOf(ref.watch(missionsProvider))?.claimable ?? 0;
    final textTheme = Theme.of(context).textTheme;
    final today = week.days.first;
    // 자정이 지나 고른 날이 띠에서 빠지면 오늘로 돌아온다
    final selected = week.days.firstWhere((day) => day.date == _picked, orElse: () => today);
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpace.s20, loggedIn ? 0 : AppSpace.s12, AppSpace.s20, AppSpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 큰 글자에서는 버튼이 날짜 아래로 간다
          OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${monthDay(today.date)} ${_weekday(today.date)}요일', style: textTheme.bodyMedium),
              if (loggedIn) AppLinkButton(label: '홈 꾸미기', arrow: true, onPressed: () => context.push('/home/edit')),
            ],
          ),
          if (!loggedIn) const SizedBox(height: AppSpace.s4),
          if (week.isLoading) const Skeleton(height: 68) else _Headline(week: week, loggedIn: loggedIn),
          if (claimable > 0)
            Align(
              alignment: Alignment.centerLeft,
              child: AppLinkButton(
                label: '받을 수 있는 ${commaText(claimable)} 크레딧이 있어요',
                arrow: true,
                onPressed: () => context.push('/credit'),
              ),
            ),
          const SizedBox(height: AppSpace.s16),
          _DayStrip(
            days: week.days,
            selected: selected.date,
            onSelect: (date) {
              AppHaptics.select();
              setState(() => _picked = date);
            },
          ),
          const SizedBox(height: AppSpace.s8),
          if (week.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpace.s12),
              child: Skeleton(height: 48),
            )
          else ...[
            if (selected.items.isEmpty && !week.hasFailed)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpace.s12),
                child: SectionNote('비어 있는 날이에요.'),
              ),
            for (final (index, item) in selected.items.indexed) ...[if (index > 0) const Divider(), _ItemRow(item)],
            _NextStep(week: week, loggedIn: loggedIn, onRetry: widget.onRetry),
          ],
        ],
      ),
    );
  }
}

String _weekday(DateTime date) => weekdayNames[date.weekday % 7];

/// 오늘 남은 수업과 마감을 말하고, 없으면 7일 안의 마감을 말한다. 마감의 수만 크림슨이다.
class _Headline extends StatelessWidget {
  const _Headline({required this.week, required this.loggedIn});

  final Week week;
  final bool loggedIn;

  @override
  Widget build(BuildContext context) {
    final (before, accent, after) = _words();
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: keepWords(before)),
          TextSpan(
            text: keepWords(accent),
            style: TextStyle(color: context.colors.fgBrand),
          ),
          TextSpan(text: keepWords(after)),
        ],
      ),
      style: Theme.of(context).textTheme.headlineMedium,
    );
  }

  (String, String, String) _words() {
    if (!loggedIn) return ('지금 캠퍼스에서\n무슨 일이 있나요?', '', '');
    // 받은 것만 세면 수가 틀리므로 못 받은 값이 있으면 수를 말하지 않는다
    if (week.hasFailed) return ('오늘 일정을\n다 불러오지 못했어요', '', '');
    int count(Iterable<WeekItem> items, WeekItemKind kind) =>
        items.where((item) => item.kind == kind && !item.isPast).length;
    final today = week.days.first.items;
    final lessons = count(today, WeekItemKind.lesson);
    final closing = count(today, WeekItemKind.deadline);
    if (lessons > 0 && closing > 0) return ('오늘 수업이 $lessons개 남았고\n', '마감이 $closing건', ' 있어요');
    if (lessons > 0) return ('오늘 수업이\n$lessons개 남았어요', '', '');
    if (closing > 0) return ('오늘 끝나는\n', '마감이 $closing건', ' 있어요');
    final later = count(week.days.expand((day) => day.items), WeekItemKind.deadline);
    if (later > 0) return ('일주일 안에\n', '마감이 $later건', ' 있어요');
    return ('일주일 안에\n급한 마감은 없어요', '', '');
  }
}

/// 오늘부터 7일. 점은 그날의 일이고 마감만 크림슨이다.
class _DayStrip extends StatelessWidget {
  const _DayStrip({required this.days, required this.selected, required this.onSelect});

  final List<WeekDay> days;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    // 한 줄에 일곱 칸이라 더 키우면 날짜가 잘린다
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Row(
        children: [
          for (final day in days)
            Expanded(
              child: _DayCell(day: day, isSelected: day.date == selected, onTap: () => onSelect(day.date)),
            ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.isSelected, required this.onTap});

  final WeekDay day;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppRadius.r3);
    // 점은 셋까지라 마감이 가려지지 않게 앞에 둔다
    final deadlines = day.items.where((item) => item.kind == WeekItemKind.deadline).length;
    return Semantics(
      button: true,
      selected: isSelected,
      label: '${monthDay(day.date)} ${_weekday(day.date)}요일, ${day.items.length}건',
      excludeSemantics: true,
      child: Material(
        color: isSelected ? colors.bgBrandWeak : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
            child: Column(
              spacing: AppSpace.s4,
              children: [
                Text(
                  _weekday(day.date),
                  style: textTheme.labelSmall?.copyWith(color: isSelected ? colors.fgBrand : colors.fgMuted),
                ),
                Text(
                  '${day.date.day}',
                  style: textTheme.titleLarge?.copyWith(color: isSelected ? colors.fgBrand : null),
                ),
                SizedBox(
                  height: _dotSize,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: AppSpace.s2,
                    children: [
                      for (var i = 0; i < day.items.length && i < _maxDots; i++)
                        Container(
                          width: _dotSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < deadlines ? colors.fgBrand : colors.fgPlaceholder,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow(this.item);

  final WeekItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final large = usesLargeText(context);
    final faded = item.isPast ? colors.fgSubtle : null;
    final badge = Text(
      item.badge,
      style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.bold, color: faded ?? colors.fgBrand),
    );
    final onTap = switch (item) {
      WeekItem(:final noticeId?) => () => context.push('/notices/$noticeId'),
      WeekItem(:final courseId?) => () => context.push('/courses/$courseId'),
      WeekItem(kind: WeekItemKind.lesson) => () => context.push('/study/schedule'),
      _ => null,
    };
    return MergeSemantics(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s8,
            children: [
              // 글자를 키우면 시각 칸도 같이 넓어진다
              SizedBox(
                width: MediaQuery.textScalerOf(context).scale(_timeWidth),
                child: Text(item.time, style: textTheme.bodyLarge?.copyWith(color: faded)),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      keepWords(item.title),
                      maxLines: large ? null : 2,
                      overflow: large ? null : TextOverflow.ellipsis,
                      style: textTheme.bodyLarge?.copyWith(color: faded),
                    ),
                    Text(item.detail, style: textTheme.bodyMedium?.copyWith(color: faded)),
                    if (large && item.badge.isNotEmpty) badge,
                  ],
                ),
              ),
              if (!large && item.badge.isNotEmpty) badge,
            ],
          ),
        ),
      ),
    );
  }
}

/// 빠진 일이 있을 때 채우는 길: 로그인, 다시 시도, 시간표 받기.
class _NextStep extends ConsumerWidget {
  const _NextStep({required this.week, required this.loggedIn, required this.onRetry});

  final Week week;
  final bool loggedIn;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final academic = ref.watch(academicProvider).value;
    final (label, onPressed) = switch (null) {
      _ when !loggedIn => ('로그인하고 내 수업과 마감 보기', () => context.push(loginLocation())),
      _ when week.hasFailed => ('다시 시도하기', onRetry),
      _ when academic != null && academic.result == null => ('시간표 받기', () => context.push('/study/schedule')),
      _ => ('', null),
    };
    if (onPressed == null) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.centerLeft,
      child: AppLinkButton(label: label, arrow: !week.hasFailed || !loggedIn, onPressed: onPressed),
    );
  }
}
