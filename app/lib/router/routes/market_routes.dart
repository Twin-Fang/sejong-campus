import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../../features/market/presentation/market_labels.dart';
import '../../features/market/presentation/market_service.dart';
import '../../features/market/presentation/pages/market_detail_page.dart';
import '../../features/market/presentation/pages/market_form_page.dart';
import '../member_page.dart';
import '../service_shell.dart';

/// 장터 화면의 주소. 로그인해야 보는 화면은 memberPage로 감싼다.
List<RouteBase> marketRoutes(SessionStore session) => [
  // 서비스의 탭과 write는 :id보다 먼저 둔다
  ...serviceRoutes(session, marketService),
  GoRoute(
    path: '/market/write',
    builder: (_, state) =>
        memberPage(session, GuestTab.market, MarketFormPage(type: marketTypeOf(state.uri.queryParameters['type']))),
  ),
  GoRoute(
    path: '/market/:id',
    builder: (_, state) => memberPage(session, GuestTab.market, MarketDetailPage(id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/market/:id/edit',
    builder: (_, state) => memberPage(session, GuestTab.market, MarketFormPage(id: state.pathParameters['id'])),
  ),
];
