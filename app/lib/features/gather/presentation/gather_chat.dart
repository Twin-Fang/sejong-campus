import '../../chat/presentation/pages/chat_room_page.dart';
import 'providers/gather_data_providers.dart';
import 'widgets/gather_strip.dart';

// 같이 하기에서 채팅으로 이어지는 것은 모두 여기에 있다. 채팅은 같이 하기를 모른다

/// 같이 하기의 방에 더하는 것. 방에서 나가면 서버가 참여도 취소한다.
final ChatService gatherChat = (
  home: '/chat',
  top: (room) => GatherStrip(room: room),
  invitePath: (_) => null,
  meetPath: (room) => '/meets/new?room=${room.id}',
  leaveMessage: (ref, room) => switch (ref.read(gatherDetailProvider(room.targetId)).value?.item.isMine) {
    // 채팅 목록에서 나갈 때는 글을 받지 않아 글쓴이인지 모른다
    null => '지난 대화는 다시 볼 수 없어요. 참여한 글이면 참여도 함께 취소해요.',
    true => '지난 대화는 다시 볼 수 없어요. 내가 올린 글은 그대로 남아서 글에서 다시 들어올 수 있어요.',
    false => '참여도 함께 취소하고 지난 대화는 다시 볼 수 없어요. 자리가 있으면 글에서 다시 참여할 수 있어요.',
  },
  onLeft: (ref, room) => refreshGather(ref, room.targetId),
);
