import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:flutter/gestures.dart' show Drag;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/todo.dart';
import '../providers/todo_data_providers.dart';
import '../todo_dates.dart';

const _downPath = 'M6 9l6 6 6-6';
const _circle = 32.0;
const _textScaleMost = 1.4; // 칸의 폭이 정해져 있어 글자가 더 커지면 넘친다
const _flingSpeed = 300.0;

/// 날짜 고르기. 고른 날이 든 한 주에서 아래로 끌거나 화살표를 누르면 한 달로 펼친다. 옆으로 밀면 보이는 만큼(한 주나 한 달) 옮긴다.
class TodoCalendar extends StatefulWidget {
  const TodoCalendar({
    super.key,
    required this.day,
    required this.today,
    required this.count,
    required this.isOpen,
    required this.onOpen,
    required this.onPick,
  });

  final String day;
  final String today;

  /// 고른 날의 지금 수. 체크하면 바로 바뀐다. 아직 모르면 null이다.
  final TodoCount? count;

  /// 한 달을 펼쳤는지.
  final bool isOpen;
  final ValueChanged<bool> onOpen;
  final ValueChanged<String> onPick;

  @override
  State<TodoCalendar> createState() => _TodoCalendarState();
}

class _TodoCalendarState extends State<TodoCalendar> with SingleTickerProviderStateMixin {
  /// 0이면 한 주, 1이면 한 달이다.
  late final _fold = AnimationController(vsync: this, value: widget.isOpen ? 1 : 0);

  DragStartDetails? _start;
  Drag? _scroll;
  bool _isFolding = false;

  @override
  void didUpdateWidget(TodoCalendar old) {
    super.didUpdateWidget(old);
    if (old.isOpen != widget.isOpen) _settle();
  }

  @override
  void dispose() {
    _fold.dispose();
    super.dispose();
  }

  void _settle() => _fold.animateTo(
    widget.isOpen ? 1 : 0,
    duration: AppMotion.of(context, AppMotion.normal),
    curve: AppMotion.standard,
  );

  void _toggle() {
    AppHaptics.select();
    widget.onOpen(!widget.isOpen);
  }

  void _onDrag(DragUpdateDetails details, double distance) {
    final moved = details.primaryDelta!;
    if (!_isFolding && _scroll == null) {
      if (moved == 0) return;
      final position = Scrollable.of(context).position;
      // 펼치거나 접을 수 없는 쪽으로 끌면 화면을 넘기거나 새로 고친다
      if (moved > 0 != widget.isOpen && position.pixels <= 0) {
        _isFolding = true;
      } else {
        _scroll = position.drag(_start!, () => _scroll = null);
      }
    }
    _isFolding ? _fold.value += moved / distance : _scroll?.update(details);
  }

  void _onDragEnd(DragEndDetails details) {
    _scroll?.end(details);
    if (!_isFolding) return;
    _isFolding = false;
    final speed = details.primaryVelocity ?? 0;
    final opens = speed.abs() > _flingSpeed ? speed > 0 : _fold.value > .5;
    opens == widget.isOpen ? _settle() : _toggle();
  }

  void _onDragCancel() {
    _scroll?.cancel();
    if (!_isFolding) return;
    _isFolding = false;
    _settle();
  }

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: _textScaleMost,
    child: Builder(
      builder: (context) {
        final TodoCalendar(:day) = widget;
        final weeks = weeksOf(day);
        final row = _circle + AppSpace.s14 + MediaQuery.textScalerOf(context).scale(AppFont.s12) * 1.2;
        final full = row * weeks.length;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onVerticalDragStart: (details) => _start = details,
          onVerticalDragUpdate: (details) => _onDrag(details, max(full - row, row)),
          onVerticalDragEnd: _onDragEnd,
          onVerticalDragCancel: _onDragCancel,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpace.s12),
                child: _Weekdays(),
              ),
              AnimatedBuilder(animation: _fold, builder: (context, _) => _days(context, weeks, row, full)),
              Semantics(
                // 달력 전체가 이 버튼으로 읽히지 않게 나눈다
                container: true,
                button: true,
                expanded: widget.isOpen,
                label: widget.isOpen ? '한 주만 보기' : '한 달 보기',
                excludeSemantics: true,
                onTap: _toggle,
                child: InkWell(
                  onTap: _toggle,
                  child: SizedBox(
                    height: 44,
                    child: Center(
                      child: AnimatedBuilder(
                        animation: _fold,
                        builder: (_, child) => Transform.rotate(angle: _fold.value * pi, child: child),
                        child: LineIcon(_downPath, size: 22, color: context.colors.fgSubtle),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _days(BuildContext context, List<List<String>> weeks, double row, double full) {
    final open = _fold.value;
    if (open == 0) {
      return SizedBox(
        height: row,
        child: _Pager(
          key: const ValueKey('week'),
          count: weekPages,
          index: weekIndexOf(widget.day),
          onMove: (by) => widget.onPick(addDays(widget.day, by * 7)),
          builder: (index) => _Week(week: weekOf(weekPageDay(index)), isWeekly: true, height: row, calendar: widget),
        ),
      );
    }
    if (open == 1) {
      return AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.fast),
        height: full,
        child: _Pager(
          key: const ValueKey('month'),
          count: monthPages,
          index: monthIndexOf(widget.day),
          onMove: (by) => widget.onPick(addMonths(widget.day, by)),
          builder: (index) {
            final first = monthPageDay(index);
            // 달마다 주의 수가 달라 옮기는 동안 아래가 잘릴 수 있다
            return OverflowBox(
              alignment: Alignment.topCenter,
              maxHeight: row * 6,
              child: _month(weeksOf(first), monthOf(first), row),
            );
          },
        ),
      );
    }
    // 고른 날이 든 주를 제자리에 두고 나머지를 펼친다
    final above = weeks.indexWhere((week) => week.contains(widget.day)) * row * (1 - open);
    return ClipRect(
      child: SizedBox(
        height: lerpDouble(row, full, open),
        child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: full,
          child: Transform.translate(
            offset: Offset(0, -above),
            child: _month(weeks, monthOf(widget.day), row, open: open),
          ),
        ),
      ),
    );
  }

  Widget _month(List<List<String>> weeks, String month, double row, {double open = 1}) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final week in weeks)
        _Week(week: week, month: month, outside: 1 - open, isWeekly: open < .5, height: row, calendar: widget),
    ],
  );
}

class _Weekdays extends StatelessWidget {
  const _Weekdays();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      children: [
        for (final letter in weekdayLetters)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
              child: Text(
                letter,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: context.colors.fgMuted),
              ),
            ),
          ),
      ],
    ),
  );
}

/// 옆으로 넘기는 장. 밀어서 넘기면 몇 장을 옮겼는지 알리고, 밖에서 [index]를 바꾸면 그 장으로 간다.
class _Pager extends StatefulWidget {
  const _Pager({super.key, required this.count, required this.index, required this.onMove, required this.builder});

  final int count;
  final int index;
  final ValueChanged<int> onMove;
  final Widget Function(int index) builder;

  @override
  State<_Pager> createState() => _PagerState();
}

class _PagerState extends State<_Pager> {
  late final _controller = PageController(initialPage: widget.index, keepPage: false);
  late int _page = widget.index;

  @override
  void didUpdateWidget(_Pager old) {
    super.didUpdateWidget(old);
    final from = _page, to = widget.index;
    if (from == to) return;
    _page = to;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _page != to) return;
      final duration = AppMotion.of(context, AppMotion.normal);
      (from - to).abs() == 1 && duration > Duration.zero
          ? _controller.animateToPage(to, duration: duration, curve: AppMotion.standard)
          : _controller.jumpToPage(to);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPage(int page) {
    if (page == _page) return;
    final by = page - _page;
    _page = page;
    widget.onMove(by);
  }

  @override
  Widget build(BuildContext context) => PageView.builder(
    controller: _controller,
    itemCount: widget.count,
    onPageChanged: _onPage,
    itemBuilder: (_, index) => widget.builder(index),
  );
}

/// 한 주의 줄. [month]가 있으면 그 달이 아닌 날은 [outside]만큼만 비친다.
class _Week extends ConsumerWidget {
  const _Week({
    required this.week,
    required this.isWeekly,
    required this.height,
    required this.calendar,
    this.month,
    this.outside = 1,
  });

  final List<String> week;
  final bool isWeekly;
  final double height;
  final TodoCalendar calendar;
  final String? month;
  final double outside;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = {
      for (final month in {monthOf(week.first), monthOf(week.last)})
        if (this.month == null || this.month == month) ...?ref.watch(todoCountsProvider(month)).value,
      calendar.day: ?calendar.count,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            for (final day in week)
              Expanded(
                child: month == null || monthOf(day) == month
                    ? _Day(day: day, count: counts[day], isWeekly: isWeekly, calendar: calendar)
                    : outside == 0
                    ? const SizedBox.shrink()
                    : Opacity(
                        opacity: outside,
                        child: _Day(day: day, count: null, isWeekly: isWeekly, calendar: calendar),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.day, required this.count, required this.isWeekly, required this.calendar});

  final String day;
  final TodoCount? count;
  final bool isWeekly;
  final TodoCalendar calendar;

  /// 지난 날은 한 수, 오늘부터는 "한 수/전체".
  String get _countText => switch (count) {
    null || (total: 0, done: _) => '',
    (:final total, :final done) => day.compareTo(calendar.today) < 0 ? (done > 0 ? '$done개' : '') : '$done/$total',
  };

  String get _spoken => [
    fullDayName(day),
    if (day == calendar.today) '오늘',
    if (count case (:final total, :final done) when total > 0) '$total개 가운데 $done개 했어요',
  ].join(', ');

  void _pick() {
    AppHaptics.select();
    calendar.onPick(day);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final isPicked = day == calendar.day, isToday = day == calendar.today;
    final onCircle = isPicked && !isWeekly;
    return Semantics(
      label: _spoken,
      button: true,
      selected: isPicked,
      excludeSemantics: true,
      onTap: _pick,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _pick,
        child: Container(
          alignment: Alignment.topCenter,
          padding: const EdgeInsets.only(top: AppSpace.s4),
          decoration: BoxDecoration(
            color: isPicked && isWeekly ? colors.bgBrandWeak : null,
            borderRadius: BorderRadius.circular(AppRadius.r3),
          ),
          child: Column(
            children: [
              Container(
                width: _circle,
                height: _circle,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: onCircle ? colors.fgBrand : null),
                child: Text(
                  '${int.parse(day.substring(8))}',
                  style: textTheme.bodyLarge?.copyWith(
                    height: 1.2,
                    fontWeight: AppFont.bold,
                    color: onCircle
                        ? AppColors.onSolid
                        : isPicked || isToday
                        ? colors.fgBrand
                        : null,
                  ),
                ),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _countText,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: AppFont.s12,
                      height: 1.2,
                      fontWeight: AppFont.semibold,
                      color: isPicked && isWeekly ? colors.fgBrand : colors.fgMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
