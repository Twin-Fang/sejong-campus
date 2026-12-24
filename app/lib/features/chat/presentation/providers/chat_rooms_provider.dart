import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../chat_providers.dart';
import '../../data/chat_socket.dart';
import '../../domain/entities/chat.dart';

// 메시지가 한꺼번에 와도 목록은 한 번만 다시 받는다
const _refreshDelay = Duration(milliseconds: 300);

/// 지금 보고 있는 방. 이 방의 알림과 메뉴의 점은 띄우지 않는다.
final viewingRoomProvider = NotifierProvider<ViewingRoomNotifier, String?>(ViewingRoomNotifier.new);

class ViewingRoomNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void enter(String roomId) => state = roomId;

  /// 그사이 다른 방을 열었으면 그대로 둔다.
  void leave(String roomId) {
    if (state == roomId) state = null;
  }
}

/// 내 채팅방들. 안 읽은 수와 마지막 메시지는 서버가 세므로, 새 메시지가 오면 다시 받는다.
final chatRoomsProvider = AsyncNotifierProvider.autoDispose<ChatRoomsNotifier, List<ChatRoom>>(ChatRoomsNotifier.new);

class ChatRoomsNotifier extends AsyncNotifier<List<ChatRoom>> implements ChatListener {
  Timer? _waiting;
  int _latest = 0;

  @override
  Future<List<ChatRoom>> build() async {
    if (ref.watch(sessionTokenProvider) == null) return const [];
    final socket = ref.watch(chatSocketProvider);
    socket?.addListener(this);
    ref.onDispose(() {
      socket?.removeListener(this);
      _waiting?.cancel();
      _waiting = null;
    });
    _latest++;
    return ref.watch(chatRepositoryProvider).getRooms();
  }

  @override
  void onMessage(ChatMessage message) => _refreshSoon();

  @override
  void onConnected() => _refreshSoon();

  void _refreshSoon() => _waiting ??= Timer(_refreshDelay, () {
    _waiting = null;
    // 받지 못하면 보던 목록을 그대로 둔다
    refresh().ignore();
  });

  Future<void> refresh() async {
    final mine = ++_latest;
    final rooms = await ref.read(chatRepositoryProvider).getRooms();
    // 늦게 온 앞의 답은 버린다
    if (ref.mounted && mine == _latest) state = AsyncData(rooms);
  }
}

/// 메뉴의 점. 알림을 끈 방은 뺀다.
final hasNewChatProvider = Provider.autoDispose<bool>((ref) {
  final viewing = ref.watch(viewingRoomProvider);
  final rooms = ref.watch(chatRoomsProvider).value ?? const [];
  return rooms.any((room) => room.unreadCount > 0 && !room.muted && room.id != viewing);
});
