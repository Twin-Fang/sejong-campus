import 'package:flutter/material.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../domain/entities/timetable.dart';

/// 고른 학기와 시간표. [isNew]이면 그 학기에 새 시간표를 만들고, [isImport]이면 학교에서 들은 시간표를 가져온다. [id]가 null이면 아직 시간표가 없는 학기다.
typedef TimetablePick = ({Term term, String? id, bool isNew, bool isImport});

/// 학기와 시간표를 함께 고른다. 지난 학기는 접어 두어 학기가 쌓여도 길어지지 않는다. 닫으면 null이다.
Future<TimetablePick?> showTimetablePicker(BuildContext context, Timetables data, Term term, String? pickedId) =>
    showAppBottomSheet<TimetablePick>(context, builder: (_) => _TimetablePicker(data, term, pickedId));

class _TimetablePicker extends StatefulWidget {
  const _TimetablePicker(this.data, this.term, this.pickedId);

  final Timetables data;
  final Term term;
  final String? pickedId;

  @override
  State<_TimetablePicker> createState() => _TimetablePickerState();
}

class _TimetablePickerState extends State<_TimetablePicker> {
  late bool _showsPast = widget.data.terms.indexOf(widget.term) >= openTermCount;

  void _pick(Term term, String? id, {bool isNew = false, bool isImport = false}) =>
      Navigator.pop(context, (term: term, id: id, isNew: isNew, isImport: isImport));

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final terms = widget.data.terms;
    final pastCount = terms.length - openTermCount;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('시간표 고르기', style: textTheme.titleLarge),
          for (final (index, term) in (_showsPast ? terms : terms.take(openTermCount)).indexed)
            _term(context, term, isPast: index >= openTermCount),
          if (pastCount > 0 && !_showsPast)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s12),
              child: AppButton(
                label: '지난 학기 $pastCount개 보기',
                neutral: true,
                onPressed: () => setState(() => _showsPast = true),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s12),
            child: AppButton(
              label: '지난 시간표 가져오기',
              neutral: true,
              onPressed: () => _pick(widget.term, widget.pickedId, isImport: true),
            ),
          ),
        ],
      ),
    );
  }

  Widget _term(BuildContext context, Term term, {required bool isPast}) {
    final mine = [
      for (final row in widget.data.timetables)
        if (row.year == term.year && row.termCode == term.code) row,
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s8,
        children: [
          Text('${term.year}년 ${term.name}', style: Theme.of(context).textTheme.bodyLarge),
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              for (final row in mine)
                AppChip(
                  label: row.main ? '${row.name} · 대표' : row.name,
                  selected: row.id == widget.pickedId,
                  onTap: () => _pick(term, row.id),
                ),
              if (!isPast)
                mine.isEmpty
                    ? AppChip(label: '이 학기로 짜기', selected: term == widget.term, onTap: () => _pick(term, null))
                    : AppChip(label: '새 시간표', selected: false, onTap: () => _pick(term, null, isNew: true)),
            ],
          ),
        ],
      ),
    );
  }
}
