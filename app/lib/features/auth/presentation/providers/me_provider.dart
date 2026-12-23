import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../auth_providers.dart';
import '../../domain/entities/me.dart';

/// 로그인한 학생. 로그인하지 않았으면 null이다. 로그인이 바뀌면 스스로 다시 읽는다.
/// 앞서 로그인한 학생의 값이 남지 않게 autoDispose로 둔다. 학생 자료를 담는 provider는 모두 이렇게 한다.
/// 값을 고친 뒤에는 ref.invalidate(meProvider)로 새로 받는다.
final meProvider = FutureProvider.autoDispose<Me?>((ref) {
  final session = ref.watch(sessionStoreProvider);
  session.addListener(ref.invalidateSelf);
  ref.onDispose(() => session.removeListener(ref.invalidateSelf));
  if (!session.isLoggedIn) return null;
  return ref.watch(authRepositoryProvider).getMe();
});
