import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../community/presentation/providers/community_data_providers.dart';
import '../../../friend/friend_providers.dart';
import '../../../friend/presentation/friend_labels.dart';
import '../../../group_chat/group_chat_providers.dart';
import '../../../group_chat/presentation/widgets/course_chat_row.dart';
import '../../domain/entities/chat.dart';
import '../providers/chat_rooms_provider.dart';
import '../widgets/chat_kinds.dart';
import '../widgets/chat_theme.dart';
import 'chat_list_page.dart';
import 'chat_room_page.dart' show ChatService;

const _addPath = 'M12 5v14M5 12h14';

/// 나가면 어떻게 되는지. 과목과 팀, 친구 방은 다시 들어오는 길이 서로 다르다.
String leaveMessageOf(ChatRoom room) => switch (room.domain) {
  ChatDomain.friend => '지난 대화는 다시 볼 수 없어요. 친구 목록에서 다시 대화할 수 있어요.',
  ChatDomain.course => '지난 대화는 다시 볼 수 없어요. 학기 중에는 과목 화면에서 다시 들어올 수 있어요.',
  ChatDomain.support => '지난 대화는 다시 볼 수 없어요. 세종캠퍼스에서 새 메시지를 보내면 다시 보여요.',
  _ => '지난 대화는 다시 볼 수 없어요. 초대 링크를 받으면 다시 들어올 수 있어요.',
};

/// 모든 채팅. 과목, 팀, 친구 방과 장터, 동아리의 방을 함께 보인다. 커뮤니티의 채팅 탭과 내용이 같다.
class ChatsPage extends StatelessWidget {
  const ChatsPage({super.key, required this.serviceOf});

  final ChatService Function(String kind) serviceOf;

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '채팅',
    actions: const [
      FriendsButton(),
      Padding(
        padding: EdgeInsets.only(right: AppSpace.s8),
        child: NewTeamChatButton(),
      ),
    ],
    body: ChatsView(path: '/chat', serviceOf: serviceOf),
  );
}

/// 채팅 화면 머리줄의 친구 단추. 받은 요청이 있으면 점을 붙인다.
class FriendsButton extends ConsumerWidget {
  const FriendsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasRequest = ref.watch(friendRequestsProvider).value?.received.isNotEmpty ?? false;
    return IconButton(
      tooltip: hasRequest ? '친구, 받은 요청이 있어요' : '친구',
      onPressed: () => context.push('/friends'),
      icon: Badge(
        isLabelVisible: hasRequest,
        smallSize: 8,
        backgroundColor: context.colors.fgBrand,
        child: const LineIcon(peoplePath),
      ),
    );
  }
}

class NewTeamChatButton extends StatelessWidget {
  const NewTeamChatButton({super.key});

  @override
  Widget build(BuildContext context) =>
      IconButton(tooltip: '팀 채팅방 만들기', onPressed: () => context.push('/chat/new'), icon: const LineIcon(_addPath));
}

/// 서비스별로 골라 보는 채팅 목록과 들어갈 수 있는 과목. [path]는 이 목록이 놓인 화면의 주소다.
class ChatsView extends ConsumerStatefulWidget {
  const ChatsView({super.key, required this.path, required this.serviceOf});

  final String path;
  final ChatService Function(String kind) serviceOf;

  @override
  ConsumerState<ChatsView> createState() => _ChatsViewState();
}

class _ChatsViewState extends ConsumerState<ChatsView> {
  ChatKind _kind = (domain: null, unread: false);

  Widget _empty() {
    if (_kind.unread) {
      return const EmptyView(icon: chatIconPath, title: '메시지를 모두 읽었어요', message: '새 메시지가 오면 여기에 모여요.');
    }
    final (title, message, label, path) = switch (_kind.domain) {
      ChatDomain.course => ('같은 분반 학생과 이야기해 보세요', '내 과목에서 과목 채팅방에 들어갈 수 있어요.', '내 과목 보기', '/courses'),
      ChatDomain.friend => ('친구와 이야기해 보세요', '친구를 추가하면 연락처를 몰라도 대화할 수 있어요.', '친구 보기', '/friends'),
      ChatDomain.gather => ('함께하는 학생과 나눈 이야기가 여기에 모여요', '밥, 택시, 팀플을 같이할 사람을 찾아보세요.', '같이 하기 보기', '/community/gather'),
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
    final (:domain, :unread) = _kind;
    final showsCourses = !unread && (domain == null || domain == ChatDomain.course);
    // 이용에 동의하기 전에는 목록 대신 동의 화면이 나온다
    final consented = ref.watch(consentedProvider);
    final courses = consented ? ref.watch(courseChatsProvider) : null;
    final rooms = consented ? ref.watch(chatRoomsProvider(null)).value : null;
    final hasFooter =
        showsCourses &&
        courses != null &&
        (courses.hasValue ? courses.value!.any((chat) => chat.roomId == null) : courses.hasError);
    return RefetchOnReturn(
      path: widget.path,
      // 과목 방에서 나왔으면 다시 들어갈 수 있는 과목이 된다
      onReturn: () => ref.invalidate(courseChatsProvider),
      child: Column(
        children: [
          ChatTheme(
            child: ChatKinds(
              selected: _kind,
              unread: rooms?.where((room) => room.unreadCount > 0).length ?? 0,
              onSelect: (kind) => setState(() => _kind = kind),
            ),
          ),
          Expanded(
            child: ChatListPage.all(
              only: _kind,
              serviceOf: widget.serviceOf,
              empty: hasFooter && domain == ChatDomain.course ? null : _empty(),
              footer: hasFooter ? JoinableCourses(courses) : null,
            ),
          ),
        ],
      ),
    );
  }
}
