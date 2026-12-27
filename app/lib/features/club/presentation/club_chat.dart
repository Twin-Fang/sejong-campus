import 'package:flutter/widgets.dart';

import '../../../core/widgets/empty_view.dart';
import '../../../router/service_shell.dart';
import '../../chat/domain/entities/chat.dart';
import '../../chat/presentation/pages/chat_list_page.dart';
import '../../chat/presentation/pages/chat_room_page.dart';

const clubChatPath = '/clubs/chat';

/// 동아리의 방에 더하는 것.
final ChatService clubChat = (
  home: clubChatPath,
  top: null,
  invitePath: (_) => null,
  meetPath: null,
  // 세종캠퍼스와 회장단의 방에는 회장이나 부회장인 동안 계속 있는다
  leaveMessage: (_, room) => room.isOfficial ? null : '지난 대화는 다시 볼 수 없어요. 동아리의 채팅방 목록에서 언제든 다시 들어올 수 있어요.',
  onLeft: null,
);

/// 하단 메뉴의 채팅 탭.
class ClubChatList extends StatelessWidget {
  const ClubChatList({super.key});

  @override
  Widget build(BuildContext context) => ChatListPage(
    domain: ChatDomain.club,
    serviceOf: (_) => clubChat,
    empty: EmptyView(
      icon: chatIconPath,
      title: '동아리 사람들과 나눈 이야기가 여기에 모여요',
      message: '내 동아리에서 채팅방에 들어가 보세요.',
      actionLabel: '내 동아리 보기',
      onAction: () => openServiceTab(context, '/clubs/mine'),
    ),
  );
}
