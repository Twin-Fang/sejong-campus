import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../domain/entities/todo.dart';
import '../../todo_providers.dart';
import '../todo_dates.dart';

/// 하루의 할 일. 할 일 화면과 홈이 같은 날을 보면 체크한 것이 함께 바뀐다.
final todoDayProvider = AsyncNotifierProvider.autoDispose.family<TodoDayNotifier, TodoDay, String>(TodoDayNotifier.new);

class TodoDayNotifier extends AsyncNotifier<TodoDay> {
  TodoDayNotifier(this._day);

  final String _day;

  // 고치는 요청은 누른 순서대로 하나씩 보낸다. 빠르게 두 번 체크해도 마지막에 누른 것이 남는다
  Future<void> _queue = Future.value();
  int _changes = 0;

  /// 할 일마다 마지막으로 누른 차례와, 서버에 남아 있는 체크.
  final _lastTurn = <String, int>{};
  final _saved = <String, bool>{};

  @override
  Future<TodoDay> build() async {
    ref.watch(sessionTokenProvider);
    final repository = ref.watch(todoRepositoryProvider);
    while (true) {
      await _queue;
      final seen = _changes;
      final day = await repository.getDay(_day);
      // 받는 동안 체크했으면 받은 것이 옛것이다
      if (seen == _changes) return day;
    }
  }

  /// 바로 바꿔 보이고, 저장하지 못하면 되돌리고 AppException을 던진다.
  Future<void> toggle(Todo todo) async {
    final repository = ref.read(todoRepositoryProvider);
    final id = todo.id, done = !todo.done, turn = ++_changes;
    // 앞의 저장을 기다리지 않을 때만 지금 보이는 것이 서버에 남아 있는 것이다
    if (!_lastTurn.containsKey(id)) _saved[id] = todo.done;
    _lastTurn[id] = turn;
    _mark(id, done);
    try {
      await _enqueue(() => repository.setDone(id, _day, done));
      _saved[id] = done;
    } finally {
      if (_lastTurn[id] == turn) {
        _lastTurn.remove(id);
        final saved = _saved.remove(id)!;
        if (ref.mounted) _mark(id, saved);
      }
      if (ref.mounted) ref.invalidate(todoCountsProvider);
    }
  }

  /// 고치고 나서 다시 받는다.
  Future<void> run(Future<void> Function() action) async {
    await _enqueue(action);
    if (!ref.mounted) return;
    ref.invalidate(todoCountsProvider);
    ref.invalidateSelf();
    // 다시 받지 못한 까닭은 화면이 보여 준다
    await future.then<void>((_) {}, onError: (_) {});
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final saving = _queue.then((_) => action());
    _queue = saving.then<void>((_) {}, onError: (_) {});
    return saving;
  }

  void _mark(String id, bool done) {
    if (state.value case final day?) state = AsyncData(day.withDone(id, done));
  }
}

/// 한 달("2026-12")의 날마다의 수.
final todoCountsProvider = FutureProvider.autoDispose.family<Map<String, TodoCount>, String>((ref, month) {
  ref.watch(sessionTokenProvider);
  final first = '$month-01';
  return ref.watch(todoRepositoryProvider).getCounts(first, addDays(addMonths(first, 1), -1));
});

final todoSettingProvider = FutureProvider.autoDispose<TodoSetting>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(todoRepositoryProvider).getSetting();
});

final todoFriendsProvider = FutureProvider.autoDispose<List<TodoFriend>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(todoRepositoryProvider).getFriends();
});

final friendTodoDayProvider = FutureProvider.autoDispose.family<List<FriendTodoGroup>, ({String memberId, String day})>(
  (ref, asked) {
    ref.watch(sessionTokenProvider);
    return ref.watch(todoRepositoryProvider).getFriendDay(asked.memberId, asked.day);
  },
);
