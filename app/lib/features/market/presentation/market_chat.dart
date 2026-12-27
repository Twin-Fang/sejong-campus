import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/empty_view.dart';
import '../../../router/service_shell.dart';
import '../../chat/domain/entities/chat.dart';
import '../../chat/presentation/pages/chat_list_page.dart';
import '../../chat/presentation/pages/chat_room_page.dart';
import '../../chat/presentation/providers/chat_rooms_provider.dart';
import '../domain/entities/market_item.dart';
import 'providers/market_data_providers.dart';
import 'widgets/chat_strip.dart';

// 장터에서 채팅으로 이어지는 것은 모두 여기에 있다. 채팅은 장터를 모른다

const marketChatPath = '/market/chat';

/// 장터의 방에 더하는 것.
final ChatService marketChat = (
  home: marketChatPath,
  top: (room) => ChatStrip(room: room),
  invitePath: (_) => null,
  meetPath: null,
  leaveMessage: _leaveMessage,
  onLeft: (ref, room) => refreshMarket(ref, room.targetId),
);

// 단체방에서 나가면 서버가 참여도 취소한다. 글쓴이는 참여자가 아니라 글이 남는다
String _leaveMessage(WidgetRef ref, ChatRoom room) {
  final detail = ref.read(marketDetailProvider(room.targetId)).value;
  if (!room.isGroup) {
    return detail != null && detail.mine && detail.item.type == MarketType.usedGoods && !detail.item.isOver
        ? '지난 대화는 다시 볼 수 없어요. 상대가 글에서 다시 말을 걸면 새로 대화할 수 있어요.'
        : '지난 대화는 다시 볼 수 없고, 상대는 메시지를 더 보낼 수 없어요.';
  }
  // 채팅 목록에서 나갈 때는 글을 받지 않아 글쓴이인지 모른다
  if (detail == null) return '지난 대화는 다시 볼 수 없어요. 참여한 글이면 참여도 함께 취소해요.';
  if (detail.mine) return '내가 올린 글은 그대로 남아요. 글에서 언제든 다시 들어올 수 있어요.';
  return '${detail.item.type.label} 참여도 함께 취소해요. '
      '${detail.item.isOver ? '모집을 마친 글이라 다시 참여할 수 없어요.' : '마감 전에는 다시 참여할 수 있어요.'}';
}

/// 참여하거나 취소하면 단체방에도 드나들게 되어 채팅 목록을 다시 받는다.
void refreshMarketChats(WidgetRef ref) => ref.invalidate(chatRoomsProvider(ChatDomain.market));

/// 하단 메뉴의 채팅 탭.
class MarketChatList extends StatelessWidget {
  const MarketChatList({super.key});

  @override
  Widget build(BuildContext context) => ChatListPage(
    domain: ChatDomain.market,
    serviceOf: (_) => marketChat,
    empty: EmptyView(
      icon: chatIconPath,
      title: '거래하면서 나눈 이야기가 여기에 모여요',
      message: '마음에 드는 물건을 찾아 말을 걸어 보세요.',
      actionLabel: '새로 올라온 글 보기',
      onAction: () => openServiceTab(context, '/market'),
    ),
  );
}

/// 이 글로 내가 대화할 방이 있다. 중고거래의 글쓴이는 산 사람마다 방이 달라 채팅 탭에서 본다.
bool hasMarketChat(MarketDetail detail) => switch (detail.item.type) {
  MarketType.usedGoods => !detail.mine,
  MarketType.errand => detail.mine ? detail.participants.any((one) => one.selected) : detail.item.selected,
  _ => detail.mine || detail.item.joined,
};
