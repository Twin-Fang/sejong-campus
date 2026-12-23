import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/saves_remote_data_source.dart';
import 'data/repositories/saves_repository_impl.dart';
import 'domain/repositories/saves_repository.dart';

final savesRepositoryProvider = Provider<SavesRepository>(
  (ref) => SavesRepositoryImpl(SavesRemoteDataSource(ref.watch(dioProvider))),
);

/// 로그인 쿠키의 값. 로그인하지 않았으면 null이다.
/// 학생 자료를 담는 provider는 이것을 watch해서, 로그인이 바뀌면 앞 학생의 값을 버리고 다시 받는다.
final sessionTokenProvider = Provider.autoDispose<String?>((ref) {
  final session = ref.watch(sessionStoreProvider);
  session.addListener(ref.invalidateSelf);
  ref.onDispose(() => session.removeListener(ref.invalidateSelf));
  return session.token;
});
