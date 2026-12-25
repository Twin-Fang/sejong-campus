import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/network/session_store.dart';
import 'providers/me_provider.dart';

// 기기에 저장하지 않고 앱이 켜져 있는 동안만 둔다
final _drafts = <String, Object>{};

/// 적는 중에 로그인이 풀려 화면이 닫혔으면, 같은 학생이 다시 로그인해 같은 화면을 열 때 적던 것을 한 번 돌려준다.
mixin KeepsDraft<W extends ConsumerStatefulWidget, D extends Object> on ConsumerState<W> {
  // 닫힐 때는 ref를 쓸 수 없어 미리 읽어 둔다
  late final SessionStore _session;
  late final String _key;

  /// 어느 화면의 무엇인지. 고치는 화면이면 그 글의 번호를 넣는다.
  String get draftName;

  /// 지금 적은 것.
  D get draft;
  set draft(D kept);

  @override
  void initState() {
    super.initState();
    _session = ref.read(sessionStoreProvider);
    _key = '${ref.read(meProvider).value?.id} $draftName';
    if (_drafts.remove(_key) case final D kept) draft = kept;
  }

  @override
  void dispose() {
    if (!_session.isLoggedIn) _drafts[_key] = draft;
    super.dispose();
  }
}
