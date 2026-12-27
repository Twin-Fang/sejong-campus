import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../auth/presentation/providers/me_provider.dart';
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

/// 한 서비스의 내 채팅방들. 열쇠가 null이면 모든 방이다. 안 읽은 수와 마지막 메시지는 서버가 세므로, 새 메시지가 오면 다시 받는다.
final chatRoomsProvider = AsyncNotifierProvider.autoDispose.family<ChatRoomsNotifier, List<ChatRoom>, ChatDomain?>(
  ChatRoomsNotifier.new,
);

class ChatRoomsNotifier extends AsyncNotifier<List<ChatRoom>> implements ChatListener {
  ChatRoomsNotifier(this._domain);

  final ChatDomain? _domain;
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
    return ref.watch(chatRepositoryProvider).getRooms(_domain);
  }

  @override
  void onMessage(ChatMessage message) => _refreshSoon();

  @override
  void onRead(ChatRead read) {}

  @override
  void onReaction(ChatReactionChange change) {}

  @override
  void onConnected() => _refreshSoon();

  void _refreshSoon() => _waiting ??= Timer(_refreshDelay, () {
    _waiting = null;
    // 받지 못하면 보던 목록을 그대로 둔다
    refresh().ignore();
  });

  Future<void> refresh() async {
    final mine = ++_latest;
    final rooms = await ref.read(chatRepositoryProvider).getRooms(_domain);
    // 늦게 온 앞의 답은 버린다
    if (ref.mounted && mine == _latest) state = AsyncData(rooms);
  }

  Future<void> setMuted(ChatRoom room, {required bool muted}) async {
    await ref.read(chatRepositoryProvider).setMuted(room.id, muted: muted);
    if (ref.mounted) refreshChatRooms(ref, from: this);
  }

  Future<void> leave(ChatRoom room) async {
    await ref.read(chatRepositoryProvider).leave(room.id);
    if (ref.mounted) refreshChatRooms(ref, from: this);
  }
}

/// 방이 바뀐 뒤 열려 있는 목록과 본체 머리줄의 점을 다시 받는다.
/// 목록이 부르면 자신을 [from]으로 준다. 자기 ref로 자신을 읽을 수 없다.
void refreshChatRooms(Ref ref, {ChatRoomsNotifier? from}) {
  for (final domain in [null, ...ChatDomain.values]) {
    final rooms = chatRoomsProvider(domain);
    if (from != null && from._domain == domain) {
      from.refresh().ignore();
    } else if (ref.exists(rooms)) {
      ref.read(rooms.notifier).refresh().ignore();
    }
  }
  ref.invalidate(hasUnreadChatProvider);
}

/// 본체 머리줄의 점. 탭을 보는 내내 실시간 연결을 잡지 않게, 화면으로 돌아오거나 푸시가 왔을 때만 다시 받는다.
final hasUnreadChatProvider = FutureProvider.autoDispose<bool>((ref) async {
  // 채팅은 커뮤니티 이용에 동의해야 쓸 수 있다
  final consented = await ref.watch(meProvider.selectAsync((me) => me?.communityConsented ?? false));
  return consented && await ref.watch(chatRepositoryProvider).hasUnread();
});

/// 메뉴의 점. 알림을 끈 방은 뺀다.
final hasNewChatProvider = Provider.autoDispose.family<bool, ChatDomain>((ref, domain) {
  final viewing = ref.watch(viewingRoomProvider);
  final rooms = ref.watch(chatRoomsProvider(domain)).value ?? const [];
  return rooms.any((room) => room.unreadCount > 0 && !room.muted && room.id != viewing);
});
