import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/todo.dart';
import '../../domain/repositories/todo_repository.dart';
import '../../todo_providers.dart';
import '../providers/todo_data_providers.dart';
import '../todo_labels.dart';
import '../widgets/category_sheet.dart';
import '../widgets/todo_tile.dart';

const _gripPath = 'M5 9h14M5 15h14';

/// 할 일의 분류: 더하기, 이름과 색, 순서, 친구 공개와 집현캠퍼스 마감 보이기.
class TodoCategoriesPage extends ConsumerStatefulWidget {
  const TodoCategoriesPage({super.key});

  @override
  ConsumerState<TodoCategoriesPage> createState() => _TodoCategoriesPageState();
}

class _TodoCategoriesPageState extends ConsumerState<TodoCategoriesPage> {
  /// 저장하는 동안 먼저 보이는 값. 다시 받거나 저장하지 못하면 비운다.
  TodoSetting? _changing;

  Future<void> _refresh() async {
    ref.invalidate(todoSettingProvider);
    // 까닭은 화면이 보여 준다
    await ref.read(todoSettingProvider.future).then<void>((_) {}, onError: (_) {});
  }

  /// 바로 바꿔 보이고, 저장하지 못하면 되돌린다.
  Future<void> _change(TodoSetting next, Future<void> Function(TodoRepository repository) save) async {
    setState(() => _changing = next);
    if (await attempt(context, () => save(ref.read(todoRepositoryProvider))) && mounted) await _refresh();
    if (mounted) setState(() => _changing = null);
  }

  void _show(TodoSetting setting, TodoCategory category, bool friendsVisible) {
    final next = TodoCategory(
      id: category.id,
      name: category.name,
      tone: category.tone,
      friendsVisible: friendsVisible,
    );
    _change((
      categories: [for (final one in setting.categories) one.id == category.id ? next : one],
      showsDeadlines: setting.showsDeadlines,
      connected: setting.connected,
    ), (repository) => repository.updateCategory(next));
  }

  void _move(TodoSetting setting, int from, int to) {
    if (from == to || _changing != null) return;
    final moved = setting.categories[from];
    final rest = [
      for (final one in setting.categories)
        if (one.id != moved.id) one,
    ];
    final next = [...rest.take(to), moved, ...rest.skip(to)];
    _change((
      categories: next,
      showsDeadlines: setting.showsDeadlines,
      connected: setting.connected,
    ), (repository) => repository.reorderCategories([for (final one in next) one.id]));
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(todoSettingProvider);
    final setting = _changing ?? currentOf(async);
    return RefetchOnReturn(
      path: '/todos/categories',
      onReturn: _refresh,
      child: BackScaffold(
        title: '분류',
        body: setting != null
            ? _body(setting)
            : async.hasError && !async.isLoading
            ? MessageView.error(async.error!, title: '분류를 불러오지 못했어요', onRetry: _refresh)
            : const SkeletonList(),
      ),
    );
  }

  Widget _body(TodoSetting setting) {
    final TodoSetting(:categories, :connected) = setting;
    final textTheme = Theme.of(context).textTheme;
    final isFull = categories.length >= maxCategories, isBusy = _changing != null;
    void open(TodoCategory? category) =>
        showCategorySheet(context, category: category, count: categories.length, onSaved: _refresh);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(keepWords('친구에게 보여 줄 분류를 골라요'), style: textTheme.titleLarge),
                Text(keepWords('처음에는 나만 볼 수 있어요.'), style: textTheme.bodyMedium),
              ],
            ),
          ),
        ),
        SliverReorderableList(
          itemCount: categories.length,
          onReorderStart: (_) => AppHaptics.select(),
          onReorderItem: (from, to) => _move(setting, from, to),
          proxyDecorator: (child, _, _) => Material(color: context.colors.bgFloating, elevation: 4, child: child),
          itemBuilder: (context, index) {
            final category = categories[index];
            return Material(
              key: ValueKey(category.id),
              color: Colors.transparent,
              child: _CategoryRow(
                category: category,
                onOpen: () => open(category),
                onShow: isBusy ? null : (visible) => _show(setting, category, visible),
                onUp: index == 0 ? null : () => _move(setting, index, index - 1),
                onDown: index == categories.length - 1 ? null : () => _move(setting, index, index + 1),
                grip: categories.length < 2
                    ? null
                    : ReorderableDragStartListener(
                        index: index,
                        enabled: !isBusy,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(AppSpace.s12, AppSpace.s16, AppSpace.s20, AppSpace.s16),
                          child: LineIcon(_gripPath, color: context.colors.fgSubtle),
                        ),
                      ),
              ),
            );
          },
        ),
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isFull)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
                  child: Text('분류는 $maxCategories개까지 만들 수 있어요.', style: textTheme.bodyMedium),
                )
              else
                Semantics(
                  button: true,
                  child: InkWell(
                    onTap: () => open(null),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s14),
                      child: Row(
                        spacing: AppSpace.s8,
                        children: [
                          const LineIcon(plusPath, size: 20),
                          Flexible(child: Text('분류 더하기', style: textTheme.bodyLarge)),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: AppSpace.s8),
              const SectionGap(),
              const SizedBox(height: AppSpace.s8),
              if (connected)
                AppSwitchRow(
                  label: '과제와 영상 마감 보이기',
                  description: keepWords('집현캠퍼스 마감을 할 일에 넣어요. 친구에게는 보이지 않아요.'),
                  value: setting.showsDeadlines,
                  onChanged: isBusy
                      ? null
                      : (shows) => _change((
                          categories: categories,
                          showsDeadlines: shows,
                          connected: connected,
                        ), (repository) => repository.setShowsDeadlines(shows)),
                )
              else
                AppRow(
                  label: '과제와 영상 마감 보이기',
                  description: keepWords('집현캠퍼스를 연결하면 마감을 할 일에 넣어 드려요. 친구에게는 보이지 않아요.'),
                  onTap: () => context.push('/courses/connect'),
                ),
              const SizedBox(height: AppSpace.s40),
            ],
          ),
        ),
      ],
    );
  }
}

/// 분류 한 줄. 이름을 누르면 고치고, 스위치로 친구에게 보일지 고르고, 끝을 끌어 순서를 바꾼다.
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.onOpen,
    required this.onShow,
    required this.onUp,
    required this.onDown,
    required this.grip,
  });

  final TodoCategory category;
  final VoidCallback onOpen;
  final ValueChanged<bool>? onShow;

  /// 맨 위나 맨 아래라 옮길 수 없으면 null이다.
  final VoidCallback? onUp;
  final VoidCallback? onDown;
  final Widget? grip;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: MergeSemantics(
            child: Semantics(
              button: true,
              hint: '고치기',
              // 화면 낭독기로는 줄을 끌 수 없다
              customSemanticsActions: {
                const CustomSemanticsAction(label: '위로 옮기기'): ?onUp,
                const CustomSemanticsAction(label: '아래로 옮기기'): ?onDown,
              },
              child: InkWell(
                onTap: onOpen,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s10, AppSpace.s8, AppSpace.s10),
                  child: Row(
                    spacing: AppSpace.s12,
                    children: [
                      ToneDot(category.tone),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(keepWords(category.name), style: textTheme.bodyLarge),
                            Text(category.friendsVisible ? '친구가 볼 수 있어요' : '나만 봐요', style: textTheme.bodyMedium),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        MergeSemantics(
          child: Semantics(
            label: '${category.name}, 친구에게 보여 주기',
            child: AppSwitch(value: category.friendsVisible, onChanged: onShow),
          ),
        ),
        grip ?? const SizedBox(width: AppSpace.s20),
      ],
    );
  }
}
