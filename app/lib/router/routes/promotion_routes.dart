import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../../features/promotion/presentation/pages/promotion_page.dart';
import '../../features/promotion/presentation/pages/promotion_rules_page.dart';
import '../../features/promotion/presentation/pages/promotions_page.dart';
import '../member_page.dart';

/// 세종캠퍼스가 여는 이벤트의 주소. 웹의 주소, 서버(PromotionNotices)가 알림에 넣는 주소와 같다.
List<RouteBase> promotionRoutes(SessionStore session) => [
  GoRoute(path: '/promotions', builder: (_, _) => memberPage(session, GuestTab.promotions, const PromotionsPage())),
  // 아래의 /promotions/:id보다 먼저 있어야 이벤트의 id로 읽히지 않는다
  GoRoute(path: '/promotions/rules', builder: (_, _) => const PromotionRulesPage()),
  GoRoute(
    path: '/promotions/:id',
    builder: (_, state) =>
        memberPage(session, GuestTab.promotions, PromotionPage(key: state.pageKey, id: state.pathParameters['id']!)),
  ),
];
