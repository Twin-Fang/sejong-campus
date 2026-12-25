import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/friend/presentation/pages/friend_add_page.dart';
import '../../features/friend/presentation/pages/friend_find_page.dart';
import '../../features/friend/presentation/pages/friends_page.dart';
import '../../features/friend/presentation/pages/my_qr_page.dart';
import '../../features/friend/presentation/pages/qr_scan_page.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../member_page.dart';

/// 친구의 주소. /friends/add는 QR에 담긴 주소다.
List<RouteBase> friendRoutes(SessionStore session) => [
  GoRoute(path: '/friends', builder: (_, _) => memberPage(session, GuestTab.friends, const FriendsPage())),
  GoRoute(path: '/friends/find', builder: (_, _) => memberPage(session, GuestTab.friends, const FriendFindPage())),
  GoRoute(path: '/friends/qr', builder: (_, _) => memberPage(session, GuestTab.friends, const MyQrPage())),
  GoRoute(path: '/friends/scan', builder: (_, _) => memberPage(session, GuestTab.friends, const QrScanPage())),
  GoRoute(
    path: '/friends/add',
    builder: (_, state) =>
        memberPage(session, GuestTab.friends, FriendAddPage(code: state.uri.queryParameters['code'] ?? '')),
  ),
];
