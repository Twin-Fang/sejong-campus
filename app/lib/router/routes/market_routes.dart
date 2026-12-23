import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../../features/market/presentation/pages/market_detail_page.dart';
import '../../features/market/presentation/pages/market_form_page.dart';
import '../../features/market/presentation/pages/market_page.dart';
import '../../features/market/presentation/widgets/market_gate.dart';
import '../member_page.dart';

/// 책 장터 화면의 주소. 로그인해야 보는 화면은 memberPage로 감싼다.
List<RouteBase> marketRoutes(SessionStore session) => [
  GoRoute(
    path: '/market',
    builder: (_, _) => memberPage(session, GuestTab.market, MarketGate(builder: (_) => const MarketPage())),
  ),
  // ':id'보다 앞에 둔다
  GoRoute(
    path: '/market/write',
    builder: (_, _) =>
        memberPage(session, GuestTab.market, MarketGate(builder: (seller) => MarketFormPage(seller: seller))),
  ),
  GoRoute(
    path: '/market/:id',
    builder: (_, state) => memberPage(
      session,
      GuestTab.market,
      MarketGate(
        builder: (seller) => MarketDetailPage(id: state.pathParameters['id']!, seller: seller),
      ),
    ),
  ),
  GoRoute(
    path: '/market/:id/edit',
    builder: (_, state) => memberPage(
      session,
      GuestTab.market,
      MarketGate(
        builder: (seller) => MarketFormPage(id: state.pathParameters['id'], seller: seller),
      ),
    ),
  ),
];
