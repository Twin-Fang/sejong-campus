import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import '../../core/network/session_store.dart';
import '../auth/presentation/providers/me_provider.dart';
import 'data/chat_socket.dart';
import 'data/datasources/chat_remote_data_source.dart';
import 'data/repositories/chat_repository_impl.dart';
import 'domain/repositories/chat_repository.dart';

/// 인터페이스와 구현을 잇는 유일한 곳.
final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepositoryImpl(ChatRemoteDataSource(ref.watch(dioProvider))),
);

/// 실시간 연결. 채팅이 있는 서비스나 채팅방을 보는 동안만 이어져 있고, 앱이 뒤로 가면 끊었다가 돌아오면 다시 잇는다.
/// 커뮤니티 이용에 동의하지 않았으면 null이다.
final chatSocketProvider = Provider.autoDispose<ChatSocket?>((ref) {
  final memberId = ref.watch(
    meProvider.select((me) => !me.isReloading && (me.value?.communityConsented ?? false) ? me.value!.id : null),
  );
  if (memberId == null) return null;
  final session = ref.watch(sessionStoreProvider);
  final socket = ChatSocket(
    url: '${ref.watch(dioProvider).options.baseUrl.replaceFirst('http', 'ws')}/api/chat/ws',
    memberId: memberId,
    headers: () => {'cookie': '${SessionStore.cookieName}=${session.token}'},
  )..open();
  final lifecycle = AppLifecycleListener(onHide: socket.close, onShow: socket.open);
  ref.onDispose(() {
    lifecycle.dispose();
    socket.close();
  });
  return socket;
});
