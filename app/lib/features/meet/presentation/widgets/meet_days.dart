import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../domain/entities/meet.dart';
import '../meet_labels.dart';

const _dayHeight = 46.0;
const _circle = 40.0;

/// 띄엄띄엄 고를 수 있는 달력. 지난 날은 고를 수 없지만, 고치기 전에 골라 둔 날([kept])은 그대로 둘 수 있다.
class MeetDays extends StatefulWidget {
  const MeetDays({super.key, required this.selected, required this.kept, required this.onChanged});

  final List<String> selected;
  final List<String> kept;
  final ValueChanged<List<String>> onChanged;

  @override
  State<MeetDays> createState() => _MeetDaysState();
}

class _MeetDaysState extends State<MeetDays> {
  final _today = seoulSlot().substring(0, 10);
  late DateTime _month = _monthOf(
    widget.selected.firstWhere((date) => date.compareTo(_today) >= 0, orElse: () => _today),
  );

  static DateTime _monthOf(String date) => DateTime(int.parse(date.substring(0, 4)), int.parse(date.substring(5, 7)));

  void _toggle(String date) {
    AppHaptics.select();
    FocusManager.instance.primaryFocus?.unfocus();
    final selected = widget.selected;
    if (selected.contains(date)) {
      widget.onChanged([
        for (final one in selected)
          if (one != date) one,
      ]);
    } else if (selected.length >= maxMeetDays) {
      showErrorNotice(context, '날짜는 $maxMeetDays일까지 고를 수 있어요.');
    } else {
      widget.onChanged([...selected, date]..sort());
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final first = _monthOf(([_today, ...widget.kept]..sort()).first);
    final blank = _month.weekday % 7, count = DateTime(_month.year, _month.month + 1, 0).day;
    final canGoBack = _month.isAfter(first);
    Widget move(String tooltip, String path, int by, {required bool enabled}) => IconButton(
      tooltip: tooltip,
      onPressed: enabled ? () => setState(() => _month = DateTime(_month.year, _month.month + by)) : null,
      icon: LineIcon(path, color: enabled ? null : colors.fgPlaceholder),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text('${_month.year}년 ${_month.month}월', style: textTheme.titleLarge),
              ),
            ),
            move('이전 달', 'M15 5l-7 7 7 7', -1, enabled: canGoBack),
            move('다음 달', 'M9 5l7 7-7 7', 1, enabled: true),
          ],
        ),
        // 칸의 폭이 정해져 있어 글자가 더 커지면 넘친다
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.4,
          child: Column(
            children: [
              ExcludeSemantics(
                child: Row(
                  children: [
                    for (final day in '일월화수목금토'.split(''))
                      Expanded(
                        child: Text(
                          day,
                          textAlign: TextAlign.center,
                          style: textTheme.labelSmall?.copyWith(color: colors.fgMuted),
                        ),
                      ),
                  ],
                ),
              ),
              for (var start = 1 - blank; start <= count; start += 7)
                Row(
                  children: [
                    for (var day = start; day < start + 7; day++)
                      Expanded(child: day < 1 || day > count ? const SizedBox(height: _dayHeight) : _day(day)),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _day(int day) {
    final colors = context.colors;
    final date = '${_month.year}-${'${_month.month}'.padLeft(2, '0')}-${'$day'.padLeft(2, '0')}';
    final isSelected = widget.selected.contains(date);
    final enabled = date.compareTo(_today) >= 0 || widget.kept.contains(date);
    return Semantics(
      label: fullDay(date),
      button: true,
      selected: isSelected,
      enabled: enabled,
      excludeSemantics: true,
      onTap: enabled ? () => _toggle(date) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => _toggle(date) : null,
        child: SizedBox(
          height: _dayHeight,
          child: Center(
            child: Container(
              width: _circle,
              height: _circle,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: isSelected ? colors.fgBrand : null),
              child: Text(
                '$day',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: isSelected
                      ? AppColors.onSolid
                      : enabled
                      ? colors.fgNeutral
                      : colors.fgPlaceholder,
                  fontWeight: enabled ? AppFont.semibold : AppFont.regular,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
