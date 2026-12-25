import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../domain/entities/classroom.dart';
import '../classroom_labels.dart';

/// 날짜, 시작과 끝 시간, 인원을 고른다.
class SlotPicker extends StatelessWidget {
  const SlotPicker({super.key, required this.days, required this.slot, required this.onChanged});

  final List<DateTime> days;
  final ClassroomSlot slot;
  final ValueChanged<ClassroomSlot> onChanged;

  void _changeStart(String start) {
    // 시작을 끝보다 늦게 고르면 끝을 30분 뒤로 민다
    final end = slot.end.compareTo(start) > 0 ? slot.end : classroomTimes[classroomTimes.indexOf(start) + 1];
    onChanged((date: slot.date, start: start, end: end, people: slot.people));
  }

  @override
  Widget build(BuildContext context) {
    final fields = [
      SelectField(
        label: '시작',
        value: slot.start,
        items: {for (final time in classroomTimes.take(classroomTimes.length - 1)) time: time},
        onChanged: _changeStart,
      ),
      SelectField(
        label: '끝',
        value: slot.end,
        items: {
          for (final time in classroomTimes)
            if (time.compareTo(slot.start) > 0) time: time,
        },
        onChanged: (end) => onChanged((date: slot.date, start: slot.start, end: end, people: slot.people)),
      ),
      _PeopleField(
        people: slot.people,
        onChanged: (people) => onChanged((date: slot.date, start: slot.start, end: slot.end, people: people)),
      ),
    ];
    // 큰 글자에서는 시각이 잘리지 않게 위아래로 놓는다
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s16,
      children: [
        DayStrip(
          days: [for (final day in days) (date: day, closed: false)],
          selected: slot.date,
          onChanged: (day) => onChanged((date: day, start: slot.start, end: slot.end, people: slot.people)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
          child: large
              ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s12, children: fields)
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.s8,
                  children: [
                    Expanded(flex: 5, child: fields[0]),
                    Expanded(flex: 5, child: fields[1]),
                    Expanded(flex: 4, child: fields[2]),
                  ],
                ),
        ),
      ],
    );
  }
}

/// 옆으로 밀어 고르는 날짜. closed인 날은 누를 수 없다.
class DayStrip extends StatelessWidget {
  const DayStrip({super.key, required this.days, required this.selected, required this.onChanged});

  final List<({DateTime date, bool closed})> days;
  final DateTime selected;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
    child: Row(
      spacing: AppSpace.s6,
      children: [
        for (final (:date, :closed) in days)
          _DayTile(day: date, selected: date == selected, onTap: closed ? null : () => onChanged(date)),
      ],
    ),
  );
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.day, required this.selected, required this.onTap});

  final DateTime day;
  final bool selected;

  /// 쉬는 날이면 null이다.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final closed = onTap == null;
    final color = selected ? AppColors.onSolid : (closed ? colors.fgSubtle : colors.fgNeutral);
    return Semantics(
      button: true,
      selected: selected,
      label: '${day.month}월 ${day.day}일 ${weekdayLabel(day)}요일${closed ? ', 쉬는 날' : ''}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected ? colors.fgBrand : (closed ? Colors.transparent : colors.bgNeutralWeak),
        borderRadius: BorderRadius.circular(AppRadius.r4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 52, minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: AppSpace.s8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    day.day == 1 ? '${day.month}월' : weekdayLabel(day),
                    style: textTheme.labelSmall?.copyWith(color: color),
                  ),
                  Text('${day.day}', style: textTheme.titleLarge?.copyWith(color: color)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 이름표가 위에 붙은 고르기 칸. [items]는 값과 보이는 이름이다.
class SelectField extends StatelessWidget {
  const SelectField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final String value;
  final Map<String, String> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return _Labeled(
      label: label,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          itemHeight: null,
          menuMaxHeight: 360,
          dropdownColor: context.colors.bgFloating,
          borderRadius: BorderRadius.circular(AppRadius.r3),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s4),
          style: textTheme.bodyLarge,
          items: [for (final MapEntry(:key, :value) in items.entries) DropdownMenuItem(value: key, child: Text(value))],
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
        ),
      ),
    );
  }
}

class _PeopleField extends StatefulWidget {
  const _PeopleField({required this.people, required this.onChanged});

  final int people;
  final ValueChanged<int> onChanged;

  @override
  State<_PeopleField> createState() => _PeopleFieldState();
}

class _PeopleFieldState extends State<_PeopleField> {
  late final _controller = TextEditingController(text: '${widget.people}');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _Labeled(
      label: '인원',
      child: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
        style: Theme.of(context).textTheme.bodyLarge,
        decoration: const InputDecoration(
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: AppSpace.s12),
        ),
        onChanged: (text) => widget.onChanged(int.tryParse(text) ?? 0),
      ),
    );
  }
}

class _Labeled extends StatelessWidget {
  const _Labeled({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s6,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
          Material(
            color: context.colors.bgNeutralWeak,
            borderRadius: BorderRadius.circular(AppRadius.r3),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Center(child: child),
            ),
          ),
        ],
      ),
    );
  }
}
