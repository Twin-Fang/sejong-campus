import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../auth_providers.dart';
import '../../domain/entities/me.dart';
import '../../domain/entities/public_profile.dart';
import '../../domain/repositories/auth_repository.dart';

/// 로그인한 학생. 로그인하지 않았으면 null이다. 로그인이 바뀌면 스스로 다시 읽는다.
/// 앞서 로그인한 학생의 값이 남지 않게 autoDispose로 둔다. 학생 자료를 담는 provider는 모두 이렇게 한다.
/// 값을 고친 뒤에는 ref.invalidate(meProvider)로 새로 받는다. 고친 값을 서버가 돌려주면 [MeNotifier.save]를 쓴다.
final meProvider = AsyncNotifierProvider.autoDispose<MeNotifier, Me?>(MeNotifier.new);

class MeNotifier extends AsyncNotifier<Me?> {
  /// 읽는 사이에 저장한 값. 늦게 온 읽기가 덮지 않게 한다.
  Me? _saved;

  @override
  FutureOr<Me?> build() {
    _saved = null;
    if (ref.watch(sessionTokenProvider) == null) return null;
    return ref.watch(authRepositoryProvider).getMe().then((fetched) => _saved ?? fetched);
  }

  /// [request]로 저장하고 응답을 그대로 내 정보로 쓴다. 다시 읽기가 늦거나 실패해도 옛 값이 남지 않는다.
  Future<void> save(Future<Me> Function(AuthRepository repository) request) async {
    final token = ref.read(sessionTokenProvider);
    final me = await request(ref.read(authRepositoryProvider));
    // 그 사이에 로그인이 바뀌었으면 앞 학생의 값이다
    if (!ref.mounted || ref.read(sessionTokenProvider) != token) return;
    _saved = me;
    state = AsyncData(me);
  }
}

/// 공개 프로필 하나. 로그인한 학생에게만 보이는 값이라 로그인이 바뀌면 다시 받는다.
final publicProfileProvider = FutureProvider.autoDispose.family<PublicProfile, String>((ref, memberId) {
  ref.watch(sessionTokenProvider);
  return ref.watch(authRepositoryProvider).getPublicProfile(memberId);
});
