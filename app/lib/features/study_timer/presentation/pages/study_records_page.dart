import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../me/domain/entities/timetable.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/study_timer.dart';
import '../../study_timer_providers.dart';
import '../providers/study_timer_provider.dart';
import '../study_timer_labels.dart';
import '../widgets/study_rank_parts.dart';

const _backPath = 'M15 5l-7 7 7 7';
const _nextPath = 'M9 6l6 6-6 6';
const _barWidth = 26.0;
const _barMost = 118.0;
const _barLeast = 2.0;
const _totalSize = 32.0;

String _weekdayOf(DateTime day) => weekdayNames[day.weekday % 7];

DateTime _mondayOf(DateTime day) => addDays(day, 1 - day.weekday);

/// 내 기록: 한 주의 합계와 요일 막대, 고른 날의 기록.
class StudyRecordsPage extends ConsumerStatefulWidget {
  const StudyRecordsPage({super.key});

  @override
  ConsumerState<StudyRecordsPage> createState() => _StudyRecordsPageState();
}

class _StudyRecordsPageState extends ConsumerState<StudyRecordsPage> {
  /// 고른 날. 고르기 전에는 오늘이다.
  DateTime? _picked;

  void _refresh() => ref.invalidate(studyWeekProvider);

  /// 다른 주의 같은 요일로 옮긴다. 아직 오지 않은 날이면 오늘이다.
  void _move(DateTime day, DateTime today, int weeks) {
    final moved = addDays(day, 7 * weeks);
    setState(() => _picked = moved.isAfter(today) ? today : moved);
  }

  @override
  Widget build(BuildContext context) {
    // 오늘이 며칠인지는 서버가 정한다
    final (:today, :failure) = ref.watch(
      studyTimerProvider.select((view) => (today: view.status?.today, failure: view.failure)),
    );
    return RefetchOnReturn(
      path: studyRecordsPath,
      onReturn: () {
        ref.read(studyTimerProvider.notifier).refresh();
        _refresh();
      },
      child: BackScaffold(
        title: '내 기록',
        body: today != null
            ? _week(today)
            : failure != null
            ? _failed(failure, ref.read(studyTimerProvider.notifier).retry)
            : const SkeletonSections(),
      ),
    );
  }

  Widget _failed(Object error, VoidCallback onRetry) =>
      MessageView.error(error, title: '기록을 불러오지 못했어요', onRetry: onRetry);

  Widget _week(DateTime today) {
    final day = _picked ?? today, monday = _mondayOf(day), isThisWeek = monday == _mondayOf(today);
    final async = ref.watch(studyWeekProvider(monday)), records = currentOf(async);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
          child: Row(
            children: [
              IconButton(
                tooltip: '지난주',
                constraints: const BoxConstraints.tightFor(width: 48, height: 48),
                onPressed: () => _move(day, today, -1),
                icon: const LineIcon(_backPath),
              ),
              Expanded(
                child: Text(
                  '${monthDay(monday)} ~ ${monthDay(addDays(monday, 6))}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              IconButton(
                tooltip: '다음 주',
                constraints: const BoxConstraints.tightFor(width: 48, height: 48),
                onPressed: isThisWeek ? null : () => _move(day, today, 1),
                icon: LineIcon(_nextPath, color: isThisWeek ? context.colors.fgPlaceholder : null),
              ),
            ],
          ),
        ),
        Expanded(
          child: records != null
              ? AppRefreshView.list(
                  onRefresh: () async {
                    _refresh();
                    await ref.read(studyWeekProvider(monday).future).then<void>((_) {}, onError: (_) {});
                  },
                  padding: const EdgeInsets.only(bottom: AppSpace.s24),
                  children: [
                    ..._summary(records, monday, today, day, isThisWeek: isThisWeek),
                    const SectionGap(),
                    ..._day(records, day),
                  ],
                )
              : async.hasError && !async.isLoading
              ? _failed(async.error!, _refresh)
              : const SkeletonSections(),
        ),
      ],
    );
  }

  List<Widget> _summary(
    StudyRecords records,
    DateTime monday,
    DateTime today,
    DateTime picked, {
    required bool isThisWeek,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final days = [for (var index = 0; index < 7; index++) addDays(monday, index)];
    final seconds = [for (final day in days) records.days[day] ?? 0];
    final total = seconds.reduce((a, b) => a + b), most = math.max(1, seconds.reduce(math.max));
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, 0),
        child: MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(isThisWeek ? '이번 주' : '이 주', style: textTheme.bodyMedium),
              Text(
                studyTime(total),
                textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
                style: textTheme.headlineMedium?.copyWith(
                  fontSize: _totalSize,
                  letterSpacing: _totalSize * -.02,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s16, AppSpace.s16, AppSpace.s12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (index, day) in days.indexed)
              Expanded(
                child: _DayBar(
                  weekday: _weekdayOf(day),
                  seconds: seconds[index],
                  height: math.max(_barLeast, seconds[index] / most * _barMost),
                  isSelected: day == picked,
                  onTap: day.isAfter(today) ? null : () => setState(() => _picked = day),
                ),
              ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _day(StudyRecords records, DateTime day) {
    final textTheme = Theme.of(context).textTheme;
    const figures = [FontFeature.tabularFigures()];
    final parts = [for (final session in records.sessions) ?partOfDay(session, day)];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s16),
        child: MergeSemantics(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.s12,
            children: [
              Text('${monthDay(day)} ${_weekdayOf(day)}요일', style: textTheme.bodyMedium),
              Text(studyTime(records.days[day] ?? 0), style: textTheme.titleLarge?.copyWith(fontFeatures: figures)),
            ],
          ),
        ),
      ),
      StudyRankRows([
        for (final part in parts)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpace.s12,
                children: [
                  Text(
                    keepWords(studySpan(part.start, part.end)),
                    style: textTheme.bodyLarge?.copyWith(fontFeatures: figures),
                  ),
                  Text(
                    studyTime(part.seconds),
                    style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s15, fontFeatures: figures),
                  ),
                ],
              ),
            ),
          ),
      ]),
    ];
  }
}

/// 요일 하나의 막대. 아직 오지 않은 날은 막대가 없고 누를 수 없다.
class _DayBar extends StatelessWidget {
  const _DayBar({
    required this.weekday,
    required this.seconds,
    required this.height,
    required this.isSelected,
    required this.onTap,
  });

  final String weekday;
  final int seconds;
  final double height;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors, onTap = this.onTap;
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: isSelected,
      label: onTap == null ? '$weekday요일' : '$weekday요일 ${studyTime(seconds)}',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null
            ? null
            : () {
                AppHaptics.select();
                onTap();
              },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.s8,
          children: [
            SizedBox(
              height: _barMost,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: onTap == null
                    ? null
                    : AnimatedContainer(
                        duration: AppMotion.of(context, AppMotion.fast),
                        width: _barWidth,
                        height: height,
                        decoration: BoxDecoration(
                          color: isSelected ? colors.fgBrand : AppColors.bar,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(AppSpace.s6)),
                        ),
                      ),
              ),
            ),
            Text(
              weekday,
              textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
              style: TextStyle(
                fontSize: AppFont.s13,
                height: 1.5,
                fontWeight: isSelected ? AppFont.extraBold : AppFont.regular,
                color: onTap == null ? colors.fgPlaceholder : (isSelected ? colors.fgNeutral : colors.fgMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
