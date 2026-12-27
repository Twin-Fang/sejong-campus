import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../friend/presentation/friend_labels.dart' show peoplePath;
import '../../../home/presentation/widgets/home_section.dart' show usesLargeText;
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/todo.dart';
import '../../todo_providers.dart';
import '../providers/todo_data_providers.dart';
import '../todo_dates.dart';
import '../widgets/todo_list.dart';
import '../widgets/todo_tile.dart';

const _faceSize = 52.0;
const _personWidth = 72.0;
const _faded = .55;

/// 친구의 할 일. 고른 친구가 보여 주기로 한 오늘의 할 일을 보고 응원한다.
class FriendTodosPage extends ConsumerStatefulWidget {
  const FriendTodosPage({super.key});

  @override
  ConsumerState<FriendTodosPage> createState() => _FriendTodosPageState();
}

class _FriendTodosPageState extends ConsumerState<FriendTodosPage> {
  /// 고른 친구. 고르기 전에는 첫 친구다.
  String? _picked;

  Future<void> _refresh() async {
    ref.invalidate(todoFriendsProvider);
    ref.invalidate(friendTodoDayProvider);
    // 까닭은 화면이 보여 준다
    await ref.read(todoFriendsProvider.future).then<void>((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(todoFriendsProvider);
    final friends = currentOf(async);
    return RefetchOnReturn(
      path: '/todos/friends',
      onReturn: () {
        // 자정을 넘겼으면 오늘이 바뀐다
        setState(() {});
        _refresh();
      },
      child: BackScaffold(
        title: '친구의 할 일',
        body: friends != null
            ? friends.isEmpty
                  ? EmptyView(
                      icon: peoplePath,
                      title: '친구와 서로 응원해 보세요',
                      message: '친구를 추가하면 서로 보여 주기로 한 할 일을 보고 응원할 수 있어요.',
                      actionLabel: '친구 추가하기',
                      onAction: () => context.push('/friends'),
                    )
                  : _body(friends)
            : async.hasError && !async.isLoading
            ? MessageView.error(async.error!, title: '친구의 할 일을 불러오지 못했어요', onRetry: _refresh)
            : const SkeletonList(row: SkeletonRow(leading: 44, lines: [.4])),
      ),
    );
  }

  Widget _body(List<TodoFriend> friends) {
    final chosen = friends.firstWhere((it) => it.memberId == _picked, orElse: () => friends.first);
    return AppRefreshView(
      onRefresh: _refresh,
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(AppSpace.s10, AppSpace.s8, AppSpace.s10, AppSpace.s16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final friend in friends)
                      _Person(
                        friend: friend,
                        selected: friend.memberId == chosen.memberId,
                        onTap: () => setState(() => _picked = friend.memberId),
                      ),
                  ],
                ),
              ),
              const SectionGap(),
              _Shared(key: ValueKey(chosen.memberId), friend: chosen, day: seoulToday()),
              const SizedBox(height: AppSpace.s40),
            ],
          ),
        ),
      ],
    );
  }
}

class _Person extends StatelessWidget {
  const _Person({required this.friend, required this.selected, required this.onTap});

  final TodoFriend friend;
  final bool selected;
  final VoidCallback onTap;

  void _pick() {
    AppHaptics.select();
    onTap();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${friend.name}${friend.doneCount > 0 ? ', 오늘 ${friend.doneCount}개를 했어요' : ''}',
    button: true,
    selected: selected,
    excludeSemantics: true,
    onTap: _pick,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _pick,
      child: Opacity(
        opacity: selected ? 1 : _faded,
        child: SizedBox(
          width: _personWidth,
          child: Column(
            spacing: AppSpace.s4,
            children: [
              AvatarImage(friend.avatar, size: _faceSize),
              Text(
                friend.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: context.colors.fgNeutral, fontWeight: selected ? AppFont.bold : null),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// 고른 친구가 보여 주기로 한 오늘의 할 일.
class _Shared extends ConsumerWidget {
  const _Shared({super.key, required this.friend, required this.day});

  final TodoFriend friend;
  final String day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final asked = (memberId: friend.memberId, day: day), name = friend.name;
    final async = ref.watch(friendTodoDayProvider(asked));
    final groups = [
      for (final group in currentOf(async) ?? const <FriendTodoGroup>[])
        if (group.todos.isNotEmpty) group,
    ];
    final todos = [for (final group in groups) ...group.todos];
    final done = todos.where((it) => it.done).length;
    Widget top(List<Widget> children) => Padding(
      padding: const EdgeInsets.all(AppSpace.s20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: AppSpace.s8, children: children),
    );
    if (currentOf(async) == null) {
      return async.hasError && !async.isLoading
          ? top([
              SectionFailed(
                '$name 님의 할 일을 불러오지 못했어요. ${errorMessageOf(async.error!)}',
                onRetry: () => ref.invalidate(friendTodoDayProvider(asked)),
              ),
            ])
          : top(const [SkeletonLine(.6, height: 24), SkeletonRow(), SkeletonRow()]);
    }
    if (todos.isEmpty) {
      return top([
        Text(keepWords('$name 님의 할 일을 기다리고 있어요'), style: textTheme.titleLarge),
        Text(keepWords('친구에게 보여 주기로 한 오늘의 할 일이 생기면 여기에 보여요.'), style: textTheme.bodyMedium),
      ]);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        top([
          Text(
            keepWords(done > 0 ? '$name 님은 오늘 $done개를 했어요' : '$name 님의 오늘 할 일은 ${todos.length}개예요'),
            style: textTheme.titleLarge,
          ),
        ]),
        for (final (name: group, :tone, :todos) in groups) ...[
          TodoGroupTitle(name: group, tone: tone),
          for (final todo in todos)
            _FriendTodoTile(
              // 다시 받아 응원이 달라졌으면 받은 것을 보인다
              key: ValueKey((todo.id, todo.cheered)),
              todo: todo,
              tone: tone,
              day: day,
            ),
          const SizedBox(height: AppSpace.s14),
        ],
      ],
    );
  }
}

/// 친구의 할 일 한 줄. 한 것에는 하루 한 번 응원하고, 다시 누르면 취소한다.
class _FriendTodoTile extends ConsumerStatefulWidget {
  const _FriendTodoTile({super.key, required this.todo, required this.tone, required this.day});

  final FriendTodo todo;
  final int tone;
  final String day;

  @override
  ConsumerState<_FriendTodoTile> createState() => _FriendTodoTileState();
}

class _FriendTodoTileState extends ConsumerState<_FriendTodoTile> {
  late bool _cheered = widget.todo.cheered;
  bool _busy = false;

  Future<void> _toggle() async {
    if (_busy) return;
    final next = !_cheered;
    AppHaptics.light();
    setState(() {
      _busy = true;
      _cheered = next;
    });
    final ok = await attempt(
      context,
      () => ref.read(todoRepositoryProvider).setCheered(widget.todo.id, widget.day, next),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!ok) _cheered = !next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final FriendTodo(:content, :done) = widget.todo;
    final cheer = Semantics(
      label: '$content ${_cheered ? '응원했어요. 누르면 취소해요' : '응원하기'}',
      button: true,
      excludeSemantics: true,
      onTap: _toggle,
      child: PressScale(
        child: FilledButton(
          onPressed: _toggle,
          style: FilledButton.styleFrom(
            minimumSize: const Size(64, 44),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
            backgroundColor: context.colors.bgNeutralWeak,
            foregroundColor: _cheered ? context.colors.fgBrand : context.colors.fgNeutral,
            textStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.bold),
          ),
          child: Text(_cheered ? '응원했어요' : '응원하기'),
        ),
      ),
    );
    // 큰 글자에서는 버튼이 글을 밀어내지 않게 아래로 내린다
    final large = usesLargeText(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s4),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          spacing: AppSpace.s12,
          children: [
            TodoBox(done: done, tone: widget.tone),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    checked: done,
                    child: TodoText(content, done: done),
                  ),
                  if (done && large) cheer,
                ],
              ),
            ),
            if (done && !large) cheer,
          ],
        ),
      ),
    );
  }
}
