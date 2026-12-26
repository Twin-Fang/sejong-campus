import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../home/presentation/widgets/home_section.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/todo.dart';
import '../providers/todo_data_providers.dart';
import '../todo_dates.dart';
import '../todo_labels.dart';
import 'todo_tile.dart';

const _previewCount = 4;

/// 홈의 오늘의 할 일: 약속과 내가 적은 것을 몇 개만 보인다. 과제 마감은 홈의 하루와 과목 마감에 있다. 받지 못하면 자리도 없다.
class TodayTodosSection extends ConsumerWidget {
  const TodayTodosSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = seoulToday();
    final value = currentOf(ref.watch(todoDayProvider(day)));
    if (value == null) return const SizedBox.shrink();
    final rows = <(Todo, int)>[
      for (final (:category, :todos) in value.groups)
        for (final todo in todos) (todo, category.tone),
    ];
    void open() => context.push('/todos');
    return HomeSection(
      title: '오늘의 할 일',
      linkLabel: rows.length > _previewCount ? '${rows.length - _previewCount}개 더 보기' : '할 일 보기',
      onLink: open,
      childPadding: EdgeInsets.zero,
      child: rows.isEmpty && value.meets.isEmpty
          ? Padding(padding: todoPadding, child: SectionNote(keepWords('오늘은 뭐부터 할까요? 할 일을 적고 하나씩 체크해 보세요.')))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final meet in value.meets) Padding(padding: todoPadding, child: MeetTile(meet)),
                for (final (todo, tone) in rows.take(_previewCount))
                  Padding(
                    key: ValueKey(todo.id),
                    padding: checkRowPadding,
                    child: TodoTile(
                      todo: todo,
                      tone: tone,
                      onToggle: () => toggleTodo(context, ref, day, todo),
                      onOpen: open,
                      openLabel: '할 일 보기',
                      showsAbout: false,
                    ),
                  ),
              ],
            ),
    );
  }
}
