import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../friend/presentation/friend_labels.dart' show peoplePath;
import '../../domain/entities/todo.dart';
import '../todo_labels.dart';
import 'todo_tile.dart';

const _lockPath =
    'M7 11h10a1 1 0 0 1 1 1v7a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1v-7a1 1 0 0 1 1-1ZM8.500 11V8a3.500 3.500 0 0 1 7 0v3';

/// 고른 날의 할 일: 과제와 약속, 그 아래에 분류마다. [writingIn]은 한 줄을 적고 있는 분류다.
class TodoList extends StatelessWidget {
  const TodoList({
    super.key,
    required this.value,
    required this.writingIn,
    required this.input,
    required this.onWrite,
    required this.onToggle,
    required this.onOpen,
  });

  final TodoDay value;
  final String? writingIn;

  /// 적는 칸.
  final Widget input;
  final ValueChanged<TodoCategory> onWrite;
  final ValueChanged<Todo> onToggle;
  final void Function(Todo todo, TodoCategory category) onOpen;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s14,
    children: [
      if (value.tasks.isNotEmpty || value.meets.isNotEmpty)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TodoGroupTitle(name: '과제와 약속', tone: deadlineTone),
            for (final task in value.tasks) Padding(padding: todoPadding, child: TaskTile(task)),
            for (final meet in value.meets) Padding(padding: todoPadding, child: MeetTile(meet)),
          ],
        ),
      for (final (:category, :todos) in value.groups)
        Column(
          key: ValueKey(category.id),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TodoGroupTitle(
              name: category.name,
              tone: category.tone,
              friendsVisible: category.friendsVisible,
              onAdd: () => onWrite(category),
            ),
            for (final todo in todos)
              Padding(
                key: ValueKey(todo.id),
                padding: checkRowPadding,
                child: TodoTile(
                  todo: todo,
                  tone: category.tone,
                  onToggle: () => onToggle(todo),
                  onOpen: () => onOpen(todo, category),
                  openLabel: '고치기',
                ),
              ),
            if (category.id == writingIn)
              Padding(
                padding: todoPadding,
                child: Row(
                  spacing: AppSpace.s12,
                  children: [
                    TodoBox(done: false, tone: category.tone),
                    Expanded(child: input),
                  ],
                ),
              ),
          ],
        ),
    ],
  );
}

/// 분류의 이름. [friendsVisible]이 있으면 누가 볼 수 있는지, [onAdd]가 있으면 더하는 단추를 둔다.
class TodoGroupTitle extends StatelessWidget {
  const TodoGroupTitle({super.key, required this.name, required this.tone, this.friendsVisible, this.onAdd});

  final String name;
  final int tone;
  final bool? friendsVisible;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: AppSpace.s20, right: AppSpace.s8),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              label: switch (friendsVisible) {
                null => name,
                true => '$name, 친구가 볼 수 있어요',
                false => '$name, 나만 봐요',
              },
              excludeSemantics: true,
              child: Row(
                spacing: AppSpace.s8,
                children: [
                  ToneDot(tone),
                  Flexible(
                    child: Text(
                      keepWords(name),
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold),
                    ),
                  ),
                  if (friendsVisible case final visible?)
                    LineIcon(visible ? peoplePath : _lockPath, size: 16, color: context.colors.fgSubtle),
                ],
              ),
            ),
          ),
          if (onAdd case final onAdd?)
            IconButton(tooltip: '$name에 할 일 더하기', onPressed: onAdd, icon: const LineIcon(plusPath, size: 22)),
        ],
      ),
    ),
  );
}
