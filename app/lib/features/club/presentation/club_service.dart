import '../../../router/service_shell.dart';
import '../../intro/presentation/widgets/guest_view.dart';
import 'pages/club_list_page.dart';
import 'pages/my_clubs_page.dart';

/// 동아리 서비스의 이름과 하단 메뉴.
const clubService = Service(
  name: '동아리',
  tabs: [
    ServiceTab(label: '홈', icon: 'assets/icons/home.svg', path: '/clubs', page: ClubList(linksToMine: false)),
    ServiceTab(
      label: '내 동아리',
      icon: 'assets/icons/clubs.svg',
      path: '/clubs/mine',
      page: MyClubsPage(),
      guest: GuestTab.clubs,
    ),
  ],
);
