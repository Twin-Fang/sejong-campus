import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../chat/chat_providers.dart';
import '../../../chat/domain/entities/chat.dart';
import '../../../chat/presentation/chat_labels.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../friend/domain/entities/friend.dart';
import '../../../friend/friend_providers.dart';

/// 글이나 스토리를 보낼 곳. 채팅방이거나, 아직 나눈 이야기가 없는 친구([isRoom]이 거짓)다. 익명이면 [avatars]가 비어 있다.
typedef SendPlace = ({String id, bool isRoom, bool isGroup, String name, List<ProfileFace> avatars});

/// 최근에 이야기한 방부터, 그다음 방이 없는 친구. 판을 열 때마다 다시 받는다.
final sendPlacesProvider = FutureProvider.autoDispose<List<SendPlace>>((ref) async {
  ref.watch(sessionTokenProvider);
  // 둘을 함께 받는다. 방을 받지 못해 먼저 끝나면 친구 쪽의 오류는 따로 알리지 않는다
  final gettingFriends = ref.watch(friendRepositoryProvider).getFriends()..ignore();
  final all = await ref.watch(chatRepositoryProvider).getRooms(null);
  final friends = await gettingFriends;
  final rooms = all.where((room) => !room.closed).toList();
  final talked = {
    for (final room in rooms)
      if (!room.isGroup && room.domain == ChatDomain.friend) room.peerMemberId,
  };
  return [
    for (final room in rooms)
      (
        id: room.id,
        isRoom: true,
        isGroup: room.isGroup,
        name: roomName(room),
        avatars: switch (room.peer) {
          null => room.avatars,
          final peer => isAnonymous(peer) ? const [] : [room.peerAvatar],
        },
      ),
    for (final friend in friends)
      if (friend.relation == FriendRelation.friend && !talked.contains(friend.memberId))
        (id: friend.memberId, isRoom: false, isGroup: false, name: friend.name, avatars: [friend.avatar]),
  ];
});
