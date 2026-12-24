import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../saves_providers.dart';

/// 저장한 공지. 상세, 홈, 내 정보, 저장한 공지 화면이 모두 이 목록 하나를 본다.
final savesProvider = AsyncNotifierProvider.autoDispose<SavesNotifier, List<Notice>>(SavesNotifier.new);

/// 서버에 저장이나 해제가 반영될 때마다 늘어난다. 저장에 따라 달라지는 값을 다시 받을 때 듣는다.
final savesRevisionProvider = NotifierProvider<SavesRevision, int>(SavesRevision.new);

class SavesRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

class SavesNotifier extends AsyncNotifier<List<Notice>> {
  /// 요청이 끝나기 전에 다시 누르면 순서가 뒤바뀔 수 있어 그동안은 받지 않는다.
  final _busy = <String>{};

  @override
  FutureOr<List<Notice>> build() {
    if (ref.watch(sessionTokenProvider) == null) return const [];
    return ref.watch(savesRepositoryProvider).getSaves();
  }

  /// 화면을 먼저 바꾸고, 서버에 반영하지 못하면 되돌리고 AppException을 던진다.
  /// 바뀐 것이 없으면 false다.
  Future<bool> setSaved(Notice notice, {required bool saved}) async {
    if (!_busy.add(notice.id)) return false;
    final link = ref.keepAlive();
    final session = ref.read(sessionStoreProvider);
    final token = session.token;
    try {
      // 목록을 받지 못했던 것이면 다시 받고 나서 바꾼다
      if (state.hasError) ref.invalidateSelf();
      final before = await future;
      final index = before.indexWhere((n) => n.id == notice.id);
      state = AsyncData(_with(before, notice, saved, 0));
      try {
        final repository = ref.read(savesRepositoryProvider);
        await (saved ? repository.save(notice.id) : repository.unsave(notice.id));
      } catch (_) {
        // 그 사이에 로그인이 바뀌었으면 다른 학생의 목록이라 건드리지 않는다
        if (session.token == token) {
          state = AsyncData(_with(state.requireValue, notice, index >= 0, index));
        }
        rethrow;
      }
      // 요청 중에 다시 받은 목록은 바뀌기 전 것일 수 있어 한 번 더 받는다
      ref.invalidateSelf();
      ref.read(savesRevisionProvider.notifier).bump();
      return true;
    } finally {
      _busy.remove(notice.id);
      link.close();
    }
  }

  /// [notice]를 뺀 목록에, [saved]면 [index] 자리에 넣는다.
  List<Notice> _with(List<Notice> rows, Notice notice, bool saved, int index) {
    final others = [
      for (final row in rows)
        if (row.id != notice.id) row,
    ];
    if (!saved) return others;
    final at = index.clamp(0, others.length);
    return [...others.sublist(0, at), notice, ...others.sublist(at)];
  }
}
