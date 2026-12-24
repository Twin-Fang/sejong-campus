import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dio_provider.dart';

/// 학생의 값 하나. meProvider처럼 로그인이 바뀌면 스스로 다시 읽고, 로그인하지 않았으면 null이다.
/// asReload라 다시 읽는 동안 앞 학생의 값을 보이지 않는다(화면은 isReloading이면 비워 둔다).
class StudentValueNotifier<T> extends AsyncNotifier<T?> {
  StudentValueNotifier(this._load);

  final Future<T> Function(Ref ref) _load;

  // 받는 사이에 서버의 값을 고쳤으면 늦게 온 답 대신 이것을 둔다
  T? _written;

  @override
  FutureOr<T?> build() {
    // 앞서 고친 값이 이번에 새로 받는 값을 가리지 않게 비운다
    _written = null;
    final session = ref.watch(sessionStoreProvider);
    void reload() {
      // 다시 읽기가 실패하면 앞의 값이 남으므로, 앞 학생의 값은 먼저 버린다
      state = AsyncData<T?>(null);
      ref.invalidateSelf(asReload: true);
    }

    session.addListener(reload);
    ref.onDispose(() => session.removeListener(reload));
    if (!session.isLoggedIn) return null;
    return _load(ref).then((loaded) => _written ?? loaded);
  }

  /// 서버에 고친 값을 다시 받지 않고 그대로 보인다.
  void put(T value) => state = AsyncData<T?>(_written = value);
}
