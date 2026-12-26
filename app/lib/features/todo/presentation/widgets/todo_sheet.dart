import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../course/presentation/widgets/due_rows.dart' show nextPath;
import '../../domain/entities/todo.dart';
import '../../todo_providers.dart';
import '../providers/todo_data_providers.dart';
import '../todo_dates.dart';
import 'todo_tile.dart';

enum _Repeat {
  once('한 번만'),
  daily('매일'),
  weekly('요일마다');

  const _Repeat(this.label);

  final String label;

  static _Repeat of(Todo todo) => switch (todo.repeatDays.length) {
    0 => once,
    7 => daily,
    _ => weekly,
  };
}

/// 고치면 언제부터 바뀌는지. 반복하지 않는 것은 따로 알리지 않는다.
String _changeNote(String day, String date, _Repeat was, _Repeat repeat) {
  final from = todoMonthDay(day), to = todoMonthDay(date);
  if (was == _Repeat.once) return repeat == _Repeat.once ? '' : '$to부터 반복해요.';
  if (repeat == _Repeat.once) return '$to 하루만 하고 반복을 멈춰요. $from 전의 기록은 그대로예요.';
  return date == day ? '$from부터 바뀌어요. 그 전의 기록은 그대로예요.' : '$to에 다시 시작하고 그 전까지 쉬어요. $from 전의 기록은 그대로예요.';
}

/// 할 일 하나를 고치는 창을 연다. 다른 날로 옮기면 [onGo]로 그 날을 보러 갈 수 있다.
Future<void> showTodoSheet(
  BuildContext context, {
  required Todo todo,
  required TodoCategory category,
  required List<TodoCategory> categories,
  required String day,
  required String today,
  required ValueChanged<String> onGo,
}) => showAppBottomSheet<void>(
  context,
  builder: (_) => _TodoSheet(
    page: context,
    todo: todo,
    category: category,
    categories: categories,
    day: day,
    today: today,
    onGo: onGo,
  ),
);

/// 할 일 하나: 내용, 날짜, 분류, 반복을 고치고, 미루거나 지운다.
class _TodoSheet extends ConsumerStatefulWidget {
  const _TodoSheet({
    required this.page,
    required this.todo,
    required this.category,
    required this.categories,
    required this.day,
    required this.today,
    required this.onGo,
  });

  /// 창을 닫은 뒤에 알림을 띄울 화면.
  final BuildContext page;
  final Todo todo;
  final TodoCategory category;
  final List<TodoCategory> categories;
  final String day;
  final String today;
  final ValueChanged<String> onGo;

  @override
  ConsumerState<_TodoSheet> createState() => _TodoSheetState();
}

class _TodoSheetState extends ConsumerState<_TodoSheet> {
  late final _was = _Repeat.of(widget.todo);
  late final _content = TextEditingController(text: widget.todo.content);
  late String _date = widget.day;
  late TodoCategory _category = widget.category;
  late _Repeat _repeat = _was;
  late Set<int> _days = _was == _Repeat.weekly ? widget.todo.repeatDays : {weekdayOf(widget.day)};
  bool _busy = false;

  Set<int> get _repeatDays => switch (_repeat) {
    _Repeat.once => const {},
    _Repeat.daily => everyDay,
    _Repeat.weekly => _days,
  };

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  /// 되면 창을 닫고 [done]을 띄운다.
  Future<void> _act(Future<void> Function() action, void Function(BuildContext page) done) async {
    setState(() => _busy = true);
    final ok = await attempt(context, () => ref.read(todoDayProvider(widget.day).notifier).run(action));
    if (!mounted) return;
    if (!ok) return setState(() => _busy = false);
    Navigator.pop(context);
    if (widget.page.mounted) done(widget.page);
  }

  Future<void> _save(String date) {
    final input = (content: _content.text.trim(), categoryId: _category.id, date: date, repeatDays: _repeatDays);
    return _act(() => ref.read(todoRepositoryProvider).update(widget.todo.id, widget.day, input), (page) {
      AppHaptics.light();
      final first = firstDayOf(date, input.repeatDays);
      if (first == widget.day) return showNotice(page, '저장했어요');
      showNotice(
        page,
        input.repeatDays.isEmpty ? '${todoMonthDay(first)}로 옮겼어요' : '${todoMonthDay(first)}부터 보여요',
        actionLabel: '보러 가기',
        onAction: () => widget.onGo(first),
      );
    });
  }

  Future<void> _delete() async {
    final content = widget.todo.content, day = todoMonthDay(widget.day);
    final bool? following;
    if (_was == _Repeat.once) {
      final confirmed = await showConfirmDialog(context, title: '이 할 일을 지울까요?', message: content, confirmLabel: '지우기');
      following = confirmed ? false : null;
    } else {
      following = await showChoiceSheet<bool>(
        context,
        title: '어디까지 지울까요?',
        message: content,
        choices: [
          (value: false, label: '이 날만 지우기', detail: '$day에만 빠져요'),
          (value: true, label: '이 날부터 모두 지우기', detail: '$day 전의 기록은 그대로예요'),
        ],
      );
    }
    if (following == null || !mounted) return;
    await _act(
      () => ref.read(todoRepositoryProvider).delete(widget.todo.id, widget.day, following: following!),
      (page) => showNotice(page, '할 일을 지웠어요', kind: NoticeKind.undone),
    );
  }

  Future<void> _pickDate() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.parse(_date),
      // 반복은 고른 날보다 앞으로 당길 수 없다
      firstDate: DateTime.parse(_was == _Repeat.once ? firstTodoDay : widget.day),
      lastDate: DateTime.parse(lastTodoDay),
      cancelText: '닫기',
      confirmText: '고르기',
    );
    if (picked != null && mounted) setState(() => _date = dayOf(picked));
  }

  Future<void> _pickCategory() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showChoiceSheet<TodoCategory>(
      context,
      title: '어느 분류에 넣을까요?',
      selected: _category,
      choices: [for (final category in widget.categories) (value: category, label: category.name, detail: null)],
    );
    if (picked != null && mounted) setState(() => _category = picked);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final TextStyle? label = textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold);
    final (laterDay, laterLabel) = widget.day.compareTo(widget.today) < 0
        ? (widget.today, '오늘로 옮기기')
        : (addDays(widget.day, 1), widget.day == widget.today ? '내일로 미루기' : '다음 날로 미루기');
    final needsDay = _repeat == _Repeat.weekly && _days.isEmpty;
    final note = needsDay ? '반복할 요일을 골라 주세요.' : _changeNote(widget.day, _date, _was, _repeat);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text('할 일 고치기', style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21)),
                  ),
                  const SizedBox(height: AppSpace.s14),
                  AppTextField(
                    label: '할 일',
                    controller: _content,
                    maxLength: maxTodoContent,
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: AppSpace.s8),
                  _PickRow(
                    label: _repeat == _Repeat.once ? '날짜' : '시작하는 날',
                    value: '${yearPrefix(_date, widget.today)}${shortDayName(_date)}',
                    onTap: _pickDate,
                  ),
                  _PickRow(label: '분류', value: _category.name, tone: _category.tone, onTap: _pickCategory),
                  const SizedBox(height: AppSpace.s8),
                  Text('반복', style: label),
                  const SizedBox(height: AppSpace.s8),
                  Wrap(
                    spacing: AppSpace.s8,
                    runSpacing: AppSpace.s8,
                    children: [
                      for (final repeat in _Repeat.values)
                        AppChip(
                          label: repeat.label,
                          selected: _repeat == repeat,
                          onTap: () => setState(() => _repeat = repeat),
                        ),
                    ],
                  ),
                  if (_repeat == _Repeat.weekly) ...[
                    const SizedBox(height: AppSpace.s10),
                    _WeekdayPicker(_days, onChanged: (days) => setState(() => _days = days)),
                  ],
                  if (note.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.s14),
                    Semantics(liveRegion: true, child: Text(keepWords(note), style: textTheme.bodyMedium)),
                  ],
                  const SizedBox(height: AppSpace.s20),
                ],
              ),
            ),
          ),
          ListenableBuilder(
            listenable: _content,
            builder: (context, _) {
              final canSave = !_busy && _content.text.trim().isNotEmpty;
              final delete = AppButton(label: '지우기', neutral: true, onPressed: _busy ? null : _delete);
              final canDelay = _was == _Repeat.once && _repeat == _Repeat.once && !widget.todo.done;
              final later = AppButton(
                label: laterLabel,
                neutral: true,
                onPressed: canSave ? () => _save(laterDay) : null,
              );
              // 큰 글자에서는 버튼 이름이 끊기지 않게 위아래로 놓는다
              final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s8,
                children: [
                  if (canDelay && large) ...[delete, later],
                  if (canDelay && !large)
                    Row(
                      spacing: AppSpace.s8,
                      children: [
                        Expanded(child: delete),
                        Expanded(child: later),
                      ],
                    ),
                  if (!canDelay) delete,
                  AppButton(label: '저장하기', onPressed: canSave && !needsDay ? () => _save(_date) : null),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// 누르면 고르는 창이 열리는 한 줄. [tone]이 있으면 값 앞에 색을 둔다.
class _PickRow extends StatelessWidget {
  const _PickRow({required this.label, required this.value, required this.onTap, this.tone});

  final String label;
  final String value;
  final int? tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Row(
              spacing: AppSpace.s8,
              children: [
                Text(label, style: style),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    spacing: AppSpace.s8,
                    children: [
                      if (tone case final tone?) ToneDot(tone),
                      Flexible(
                        child: Text(keepWords(value), textAlign: TextAlign.end, style: style),
                      ),
                    ],
                  ),
                ),
                LineIcon(nextPath, size: AppSpace.s20, color: context.colors.fgSubtle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 반복할 요일. 일곱을 한 줄에 놓는다.
class _WeekdayPicker extends StatelessWidget {
  const _WeekdayPicker(this.days, {required this.onChanged});

  final Set<int> days;
  final ValueChanged<Set<int>> onChanged;

  void _toggle(int day) {
    AppHaptics.select();
    onChanged(days.contains(day) ? days.difference({day}) : {...days, day});
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      spacing: AppSpace.s4,
      children: [
        for (final (day, letter) in weekdayLetters.indexed)
          Expanded(
            child: Semantics(
              label: '$letter요일',
              button: true,
              selected: days.contains(day),
              excludeSemantics: true,
              onTap: () => _toggle(day),
              child: Material(
                color: days.contains(day) ? colors.bgBrandWeak : Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpace.s12),
                  side: BorderSide(
                    color: days.contains(day) ? colors.fgBrand : colors.strokeWeak,
                    width: days.contains(day) ? 1.5 : 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _toggle(day),
                  child: SizedBox(
                    height: 48,
                    child: Center(
                      child: Text(
                        letter,
                        // 일곱을 한 줄에 놓아 글자가 더 커지면 칸을 넘친다
                        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
                        style: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(color: days.contains(day) ? colors.fgBrand : colors.fgMuted),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
