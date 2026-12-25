import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../friend/friend_providers.dart';
import '../../../friend/presentation/friend_labels.dart';
import '../../domain/entities/chat.dart';
import 'chat_list_page.dart';

const _addPath = 'M12 5v14M5 12h14';

/// 나가면 어떻게 되는지. 과목과 팀, 친구 방은 다시 들어오는 길이 서로 다르다.
String leaveMessageOf(ChatRoom room) => switch (room.domain) {
  ChatDomain.friend => '지난 대화는 다시 볼 수 없어요. 친구 목록에서 다시 대화할 수 있어요.',
  ChatDomain.course => '지난 대화는 다시 볼 수 없어요. 학기 중에는 과목 화면에서 다시 들어올 수 있어요.',
  _ => '지난 대화는 다시 볼 수 없어요. 초대 링크를 받으면 다시 들어올 수 있어요.',
};

/// 모든 채팅. 과목, 팀, 친구 방과 장터, 동아리의 방을 함께 보인다.
class ChatsPage extends ConsumerStatefulWidget {
  const ChatsPage({super.key});

  @override
  ConsumerState<ChatsPage> createState() => _ChatsPageState();
}

class _ChatsPageState extends ConsumerState<ChatsPage> {
  ChatDomain? _domain;

  Widget _empty() {
    final (title, message, label, path) = switch (_domain) {
      ChatDomain.course => ('같은 분반 학생과 이야기해 보세요', '내 과목에서 과목 채팅방에 들어갈 수 있어요.', '내 과목 보기', '/courses'),
      ChatDomain.friend => ('친구와 이야기해 보세요', '친구를 추가하면 연락처를 몰라도 대화할 수 있어요.', '친구 보기', '/friends'),
      ChatDomain.market => ('거래하면서 나눈 이야기가 여기에 모여요', '마음에 드는 물건을 찾아 말을 걸어 보세요.', '장터 보기', '/market'),
      ChatDomain.club => ('동아리 사람들과 나눈 이야기가 여기에 모여요', '내 동아리에서 채팅방에 들어가 보세요.', '내 동아리 보기', '/clubs/mine'),
      _ => ('팀플 채팅을 여기에서 시작해요', '전화번호나 다른 메신저 아이디를 알려 주지 않아도 대화할 수 있어요.', '팀 채팅방 만들기', '/chat/new'),
    };
    return EmptyView(
      icon: chatIconPath,
      title: title,
      message: message,
      actionLabel: label,
      onAction: () => context.push(path),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasRequest = ref.watch(friendRequestsProvider).value?.received.isNotEmpty ?? false;
    return BackScaffold(
      title: '채팅',
      actions: [
        IconButton(
          tooltip: hasRequest ? '친구, 받은 요청이 있어요' : '친구',
          onPressed: () => context.push('/friends'),
          icon: Badge(
            isLabelVisible: hasRequest,
            smallSize: 8,
            backgroundColor: context.colors.fgBrand,
            child: const LineIcon(peoplePath),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: AppSpace.s8),
          child: IconButton(
            tooltip: '팀 채팅방 만들기',
            onPressed: () => context.push('/chat/new'),
            icon: const LineIcon(_addPath),
          ),
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: AppLineTabs<ChatDomain?>(
              options: const [
                (null, '모두'),
                (ChatDomain.course, '과목'),
                (ChatDomain.team, '팀'),
                (ChatDomain.friend, '친구'),
                (ChatDomain.market, '장터'),
                (ChatDomain.club, '동아리'),
              ],
              selected: _domain,
              onSelect: (domain) => setState(() => _domain = domain),
            ),
          ),
          Expanded(
            child: ChatListPage.all(only: _domain, empty: _empty()),
          ),
        ],
      ),
    );
  }
}
