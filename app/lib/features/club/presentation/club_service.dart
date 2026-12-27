import '../../../router/service_shell.dart';
import '../../chat/domain/entities/chat.dart';
import '../../chat/presentation/providers/chat_rooms_provider.dart';
import '../../intro/presentation/widgets/guest_view.dart';
import 'club_chat.dart';
import 'pages/club_find_page.dart';
import 'pages/club_home_page.dart';
import 'pages/my_clubs_page.dart';

/// 동아리 서비스의 이름과 하단 메뉴.
final clubService = Service(
  name: '동아리',
  icon: 'assets/icons/clubs.svg',
  tabs: [
    const ServiceTab(label: '홈', icon: 'assets/icons/tab_home.svg', path: '/clubs', page: ClubHomePage()),
    const ServiceTab(label: '찾기', icon: 'assets/icons/tab_search.svg', path: '/clubs/find', page: ClubFindPage()),
    const ServiceTab(
      label: '내 동아리',
      icon: 'assets/icons/tab_clubs.svg',
      path: '/clubs/mine',
      page: MyClubsPage(),
      guest: GuestTab.clubs,
    ),
    ServiceTab(
      label: '채팅',
      icon: 'assets/icons/tab_chat.svg',
      path: clubChatPath,
      page: const ClubChatList(),
      guest: GuestTab.chat,
      isNew: hasNewChatProvider(ChatDomain.club),
    ),
  ],
);
