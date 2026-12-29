import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/repositories/ai_connection_repository.dart';
import 'domain/entities/ai_connection.dart';

final aiConnectionRepositoryProvider = Provider<AiConnectionRepository>(
  (ref) => AiConnectionRepository(ref.watch(dioProvider)),
);

/// 로그인이 바뀌면 다시 받는다.
final aiConnectionsProvider = FutureProvider.autoDispose<List<AiConnection>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(aiConnectionRepositoryProvider).getConnections();
});
