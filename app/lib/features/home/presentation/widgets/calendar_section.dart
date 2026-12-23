import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../saves/presentation/providers/saves_provider.dart';
import '../../domain/entities/home_data.dart';
import '../providers/home_data_providers.dart';
import 'home_section.dart';

/// 학사일정을 달마다 본다. 저장한 공지의 마감도 같은 목록에 보인다.
class CalendarSection extends ConsumerStatefulWidget {
  const CalendarSection({super.key});

  @override
  ConsumerState<CalendarSection> createState() => _CalendarSectionState();
}

class _CalendarSectionState extends ConsumerState<CalendarSection> {
  DateTime? _picked;
  DateTime? _shown;
  final _chips = ScrollController();
  final _selected = GlobalKey();

  @override
  void dispose() {
    _chips.dispose();
    super.dispose();
  }

  /// 고른 달 버튼을 가운데로. 화면 전체는 움직이지 않는다.
  void _center(DateTime month) {
    if (month == _shown) return;
    _shown = month;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = _selected.currentContext?.findRenderObject();
      if (box != null && _chips.hasClients) _chips.position.ensureVisible(box, alignment: 0.5);
    });
  }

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
    final months = _monthsOf(rows);
    final now = seoulNow();
    final today = DateTime(now.year, now.month, now.day);
    // 고르기 전이나 고른 달이 범위에서 빠지면 이번 달. 받은 범위 밖이면 가까운 끝 달
    final month = months.contains(_picked)
        ? _picked!
        : months.lastWhere((m) => !m.isAfter(today), orElse: () => months.first);
    final at = months.indexOf(month);
    _center(month);
    final list = rows.where((r) => !_month(r.from).isAfter(month) && !_month(r.to).isBefore(month)).toList()
      ..sort((a, b) => a.from.compareTo(b.from));
    void go(int index) => setState(() => _picked = months[index]);
    final textTheme = Theme.of(context).textTheme;

    return HomeSection(
      title: '학사일정',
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
          SingleChildScrollView(
            controller: _chips,
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: AppSpace.s8,
              children: [
                for (final (index, m) in months.indexed)
                  AppChip(
                    key: m == month ? _selected : null,
                    label: '${index == 0 || m.month == 1 ? '${m.year % 100}년 ' : ''}${m.month}월',
                    selected: m == month,
                    onTap: () => go(index),
                  ),
              ],
            ),
          ),
          for (final row in list) _ScheduleTile(row: row, past: row.to.isBefore(today)),
          if (list.isEmpty) const SectionNote('다른 달을 눌러 일정을 살펴보세요.'),
        ],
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
    String day(DateTime d) => '${monthDay(d)} (${'월화수목금토일'[d.weekday - 1]})';
    return InkWell(
      onTap: saved == null ? null : () => context.push('/notices/${saved.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s2,
        children: [
          Text(row.from == row.to ? day(row.from) : '${day(row.from)} – ${day(row.to)}', style: textTheme.bodyMedium),
          Text(
            keepWords(row.title),
            style: textTheme.bodyLarge?.copyWith(color: past ? context.colors.fgSubtle : null),
          ),
          Text(
            saved == null ? '학사일정' : '저장한 마감',
            style: textTheme.labelSmall?.copyWith(
              color: saved == null ? context.colors.fgSubtle : context.colors.fgBrand,
            ),
          ),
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
