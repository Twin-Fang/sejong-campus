import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../notice/presentation/widgets/category_icon.dart';
import '../../../saves/presentation/providers/saves_provider.dart';
import '../../domain/entities/home_data.dart';
import '../providers/home_data_providers.dart';
import '../providers/week_provider.dart';
import 'home_section.dart';

// 먼저 보이는 건수
const _first = 3;
const _calendarPath = 'M5 6.5h14V20H5zM5 10.5h14M9 4v4M15 4v4';

/// 학사일정. 다음 주부터의 3건을 먼저 보이고, 펼치면 달마다 본다. 저장한 공지의 마감도 같은 목록에 보인다.
class CalendarSection extends ConsumerStatefulWidget {
  const CalendarSection({super.key});

  @override
  ConsumerState<CalendarSection> createState() => _CalendarSectionState();
}

class _CalendarSectionState extends ConsumerState<CalendarSection> {
  DateTime? _picked;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final events = ref.watch(scheduleProvider).value ?? const <ScheduleRow>[];
    // 학사일정을 읽지 못했으면 저장한 마감만으로는 보이지 않는다
    if (events.isEmpty) return const SizedBox.shrink();
    final saves = ref.watch(savesProvider);
    final rows = [
      ...events,
      for (final Notice notice in (saves.isReloading ? null : saves.value) ?? const [])
        if (notice.status == NoticeStatus.current && notice.applyEnd != null)
          ScheduleRow(title: notice.title, from: notice.applyEnd!, to: notice.applyEnd!, saved: notice),
    ];
    final now = seoulNow();
    final today = DateTime(now.year, now.month, now.day);
    // 첫 구역의 날짜 띠에 나온 일은 되풀이하지 않는다
    final next = rows.where((r) => daysLeft(_turnOf(r, today), today) >= weekLength).toList()
      ..sort((a, b) => _turnOf(a, today).compareTo(_turnOf(b, today)));
    if (!_all && next.isNotEmpty) {
      return HomeSection(
        title: '학사일정',
        action: AppLinkButton(label: '전체 일정 보기', onPressed: () => setState(() => _all = true)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, row) in next.take(_first).indexed) ...[
              if (index > 0) const Divider(),
              _NextTile(row: row, today: today),
            ],
          ],
        ),
      );
    }
    final months = _monthsOf(rows);
    // 고르기 전이나 고른 달이 범위에서 빠지면 이번 달. 받은 범위 밖이면 가까운 끝 달
    final month = months.contains(_picked)
        ? _picked!
        : months.lastWhere((m) => !m.isAfter(today), orElse: () => months.first);
    final at = months.indexOf(month);
    final list = rows.where((r) => !_month(r.from).isAfter(month) && !_month(r.to).isBefore(month)).toList()
      ..sort((a, b) => a.from.compareTo(b.from));
    void go(int index) => setState(() => _picked = months[index]);
    final textTheme = Theme.of(context).textTheme;

    return HomeSection(
      title: '학사일정',
      action: next.isEmpty ? null : AppLinkButton(label: '접기', onPressed: () => setState(() => _all = false)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s12,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: '이전 달',
                onPressed: at <= 0 ? null : () => go(at - 1),
                icon: LineIcon('M19 12H5M11 6l-6 6 6 6', color: at <= 0 ? context.colors.fgPlaceholder : null),
              ),
              Expanded(
                child: Text('${month.year}년 ${month.month}월', textAlign: TextAlign.center, style: textTheme.titleLarge),
              ),
              IconButton(
                tooltip: '다음 달',
                onPressed: at >= months.length - 1 ? null : () => go(at + 1),
                icon: LineIcon(
                  'M5 12h14M13 6l6 6-6 6',
                  color: at >= months.length - 1 ? context.colors.fgPlaceholder : null,
                ),
              ),
            ],
          ),
          for (final row in list) _ScheduleTile(row: row, past: row.to.isBefore(today)),
          if (list.isEmpty) const SectionNote('다른 달을 눌러 일정을 살펴보세요.'),
        ],
      ),
    );
  }
}

/// 진행 중이면 끝나는 날, 아직이면 시작하는 날.
DateTime _turnOf(ScheduleRow row, DateTime today) => row.from.isAfter(today) ? row.from : row.to;

String _day(DateTime d) => '${monthDay(d)} (${'월화수목금토일'[d.weekday - 1]})';

String _span(ScheduleRow row) => row.from == row.to ? _day(row.from) : '${_day(row.from)} – ${_day(row.to)}';

/// 다가오는 일정 한 줄: 이름, 날짜, 남은 날.
class _NextTile extends StatelessWidget {
  const _NextTile({required this.row, required this.today});

  final ScheduleRow row;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final saved = row.saved;
    final started = !row.from.isAfter(today);
    final days = daysLeft(_turnOf(row, today), today);
    final when = days == 0 ? '오늘' : (days == 1 ? '내일' : '$days일 뒤');
    final left = Text(
      '$when ${started || saved != null ? '끝나요' : '시작해요'}',
      style: textTheme.bodyMedium?.copyWith(
        fontWeight: AppFont.bold,
        color: started && days <= 3 ? context.colors.fgBrand : context.colors.fgNeutral,
      ),
    );
    // 큰 글자에서는 남은 날이 이름 아래로 간다
    final large = usesLargeText(context);
    return InkWell(
      onTap: saved == null ? null : () => context.push('/notices/${saved.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
        child: Row(
          spacing: AppSpace.s12,
          children: [
            if (saved != null) CategoryIcon(saved.category) else const LineIcon(_calendarPath),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s2,
                children: [
                  Text(
                    keepWords(row.title),
                    maxLines: large ? null : 2,
                    overflow: large ? null : TextOverflow.ellipsis,
                    style: textTheme.bodyLarge,
                  ),
                  Text(saved == null ? _span(row) : '저장한 마감 · ${_span(row)}', style: textTheme.bodyMedium),
                  if (large) left,
                ],
              ),
            ),
            if (!large) left,
          ],
        ),
      ),
    );
  }
}

class _ScheduleTile extends StatelessWidget {
  const _ScheduleTile({required this.row, required this.past});

  final ScheduleRow row;
  final bool past;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final saved = row.saved;
    return InkWell(
      onTap: saved == null ? null : () => context.push('/notices/${saved.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s2,
        children: [
          Text(_span(row), style: textTheme.bodyMedium),
          Text(
            keepWords(row.title),
            style: textTheme.bodyLarge?.copyWith(color: past ? context.colors.fgSubtle : null),
          ),
          if (saved != null) Text('저장한 마감', style: textTheme.labelSmall?.copyWith(color: context.colors.fgBrand)),
        ],
      ),
    );
  }
}

DateTime _month(DateTime d) => DateTime(d.year, d.month);

/// 첫 일정의 달부터 마지막 일정이 끝나는 달까지, 빈 달도 넣는다.
List<DateTime> _monthsOf(List<ScheduleRow> rows) {
  final first = _month(rows.map((r) => r.from).reduce((a, b) => a.isBefore(b) ? a : b));
  final last = _month(rows.map((r) => r.to).reduce((a, b) => a.isAfter(b) ? a : b));
  return [for (var m = first; !m.isAfter(last); m = DateTime(m.year, m.month + 1)) m];
}
