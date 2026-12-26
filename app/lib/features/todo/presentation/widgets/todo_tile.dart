import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../course/domain/entities/course.dart';
import '../../../course/presentation/widgets/task_sheet.dart';
import '../../domain/entities/todo.dart';
import '../todo_labels.dart';

const _checkPath = 'M5 12.500l4.500 4.500L19 7.500';
const _boxSize = 26.0;
const _boxRadius = 9.0;

/// 네모를 누르는 자리의 폭. 네모의 왼쪽 끝이 화면의 여백과 맞게 옆 여백을 그만큼 뺀다.
const _tapWidth = 48.0;
const _tapInset = (_tapWidth - _boxSize) / 2;

/// 할 일 줄의 옆 여백.
const todoPadding = EdgeInsets.symmetric(horizontal: AppSpace.s20);

/// 분류 색의 네모. 했으면 색을 채우고 체크를 그린다.
class TodoBox extends StatelessWidget {
  const TodoBox({super.key, required this.done, required this.tone});

  final bool done;
  final int tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = colors.todoTones[tone];
    return AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.fast),
      width: _boxSize,
      height: _boxSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_boxRadius),
        color: done ? color : color.withValues(alpha: 0),
        border: Border.all(color: done ? color : colors.fgPlaceholder, width: 2),
      ),
      child: done ? const LineIcon(_checkPath, size: 17, color: AppColors.onSolid, strokeWidth: 3.4) : null,
    );
  }
}

/// 분류 색의 점.
class ToneDot extends StatelessWidget {
  const ToneDot(this.tone, {super.key});

  final int tone;

  @override
  Widget build(BuildContext context) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(color: context.colors.todoTones[tone], borderRadius: BorderRadius.circular(AppSpace.s4)),
  );
}

/// 내 할 일 한 줄. 네모를 누르면 체크하고 글을 누르면 연다.
class TodoTile extends StatelessWidget {
  const TodoTile({
    super.key,
    required this.todo,
    required this.tone,
    required this.onToggle,
    required this.onOpen,
    required this.openLabel,
    this.showsAbout = true,
  });

  final Todo todo;
  final int tone;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  /// 글을 누르면 무엇을 하는지. 화면 낭독기가 읽는다.
  final String openLabel;
  final bool showsAbout;

  @override
  Widget build(BuildContext context) {
    final about = showsAbout ? todoAbout(todo) : '';
    return Row(
      children: [
        Semantics(
          label: todo.content,
          checked: todo.done,
          button: true,
          onTap: onToggle,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onToggle,
            child: SizedBox(
              width: _tapWidth,
              height: _tapWidth,
              child: Center(
                child: TodoBox(done: todo.done, tone: tone),
              ),
            ),
          ),
        ),
        Expanded(
          child: Semantics(
            label: [todo.content, if (about.isNotEmpty) about, openLabel].join(', '),
            button: true,
            onTap: onOpen,
            excludeSemantics: true,
            child: InkWell(
              onTap: onOpen,
              child: Container(
                constraints: const BoxConstraints(minHeight: _tapWidth),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
                child: TodoText(
                  todo.content,
                  done: todo.done,
                  about: about.isEmpty ? null : Text(keepWords(about), style: Theme.of(context).textTheme.bodyMedium),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 네모를 누를 수 있는 줄은 누르는 자리가 넓어 왼쪽 여백을 그만큼 줄인다.
const checkRowPadding = EdgeInsets.only(left: AppSpace.s20 - _tapInset, right: AppSpace.s20);

/// 할 일의 글. 했으면 흐리게 긋는다.
class TodoText extends StatelessWidget {
  const TodoText(this.content, {super.key, required this.done, this.about});

  final String content;
  final bool done;
  final Widget? about;

  @override
  Widget build(BuildContext context) {
    final subtle = context.colors.fgSubtle;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          keepWords(content),
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            fontWeight: AppFont.regular,
            color: done ? subtle : null,
            decoration: done ? TextDecoration.lineThrough : null,
            decorationColor: subtle,
          ),
        ),
        ?about,
      ],
    );
  }
}

/// 과제나 영상. 직접 체크하지 못하고 제출 상태를 따른다. 누르면 집현캠퍼스로 가는 창이 열린다.
class TaskTile extends StatelessWidget {
  const TaskTile(this.task, {super.key});

  final CourseTask task;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (:course, :due, :isPast, :hint) = taskAbout(task);
    final done = task.done == true;
    return Semantics(
      checked: done,
      child: _DatedRow(
        onTap: () => showTaskSheet(context, task),
        leading: TodoBox(done: done, tone: deadlineTone),
        child: TodoText(
          task.title,
          done: done,
          about: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: keepWords(course)),
                if (due != null) ...[
                  const TextSpan(text: ' · '),
                  TextSpan(
                    text: keepWords(due),
                    style: TextStyle(fontWeight: AppFont.bold, color: isPast ? null : colors.fgBrand),
                  ),
                ],
                TextSpan(text: keepWords(' · $hint')),
              ],
            ),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ),
    );
  }
}

/// 이 날로 정한 약속. 누르면 약속을 연다.
class MeetTile extends StatelessWidget {
  const MeetTile(this.meet, {super.key});

  final TodoMeet meet;

  @override
  Widget build(BuildContext context) => _DatedRow(
    onTap: () => context.push('/meets/${meet.id}'),
    leading: const LineIcon(calendarPath, size: _boxSize),
    child: TodoText(
      meet.name,
      done: false,
      about: Text('${meet.time.startTime}~${meet.time.endTime}', style: Theme.of(context).textTheme.bodyMedium),
    ),
  );
}

class _DatedRow extends StatelessWidget {
  const _DatedRow({required this.onTap, required this.leading, required this.child});

  final VoidCallback onTap;
  final Widget leading;
  final Widget child;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: _tapWidth),
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
          child: Row(
            spacing: _tapInset,
            children: [
              leading,
              Expanded(child: child),
            ],
          ),
        ),
      ),
    ),
  );
}
