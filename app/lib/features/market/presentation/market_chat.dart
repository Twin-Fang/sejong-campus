import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../router/service_shell.dart';
import '../../chat/domain/entities/chat.dart';
import '../../chat/presentation/pages/chat_list_page.dart';
import '../../chat/presentation/pages/chat_room_page.dart';
import '../domain/entities/market_item.dart';
import 'providers/market_data_providers.dart';
import 'widgets/chat_strip.dart';
import 'widgets/market_empty.dart';

// 장터에서 채팅으로 이어지는 것은 모두 여기에 있다. 채팅은 장터를 모른다

const _chatIcon = 'M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1Z';
const marketChatPath = '/market/chat';

/// 장터의 방에 더하는 것.
final ChatService marketChat = (
  home: marketChatPath,
  top: (room) => ChatStrip(room: room),
  leaveMessage: _leaveMessage,
);

// 단체방에서 나가면 서버가 참여도 취소한다. 글쓴이는 참여자가 아니라 글이 남는다
String _leaveMessage(WidgetRef ref, ChatRoom room) {
  if (!room.isGroup) return '지난 대화는 다시 볼 수 없고, 상대는 메시지를 더 보낼 수 없어요.';
  final detail = ref.read(marketDetailProvider(room.targetId)).value;
  if (detail == null) return '지난 대화는 다시 볼 수 없어요.';
  if (detail.mine) return '내가 올린 글은 그대로 남아요. 글에서 언제든 다시 들어올 수 있어요.';
  return '${detail.item.type.label} 참여도 함께 취소해요. '
      '${detail.item.isOver ? '모집을 마친 글이라 다시 참여할 수 없어요.' : '마감 전에는 다시 참여할 수 있어요.'}';
}

/// 하단 메뉴의 채팅 탭.
class MarketChatList extends StatelessWidget {
  const MarketChatList({super.key});

  @override
  Widget build(BuildContext context) => ChatListPage(
    empty: MarketEmpty(
      icon: _chatIcon,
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
