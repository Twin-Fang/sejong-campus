import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../../features/shop/presentation/pages/deals_form_page.dart';
import '../../features/shop/presentation/pages/nearby_page.dart';
import '../../features/shop/presentation/pages/saved_shops_page.dart';
import '../../features/shop/presentation/pages/shop_form_page.dart';
import '../../features/shop/presentation/pages/shop_page.dart';
import '../../features/shop/presentation/pages/shop_request_page.dart';
import '../member_page.dart';

/// 학교 주변의 주소. 웹의 주소, 서버(ShopRequestService)가 알림에 넣는 주소와 같다.
List<RouteBase> shopRoutes(SessionStore session) => [
  GoRoute(
    path: '/nearby',
    builder: (_, state) {
      final query = state.uri.queryParameters;
      return memberPage(
        session,
        GuestTab.nearby,
        NearbyPage(
          showsRequests: query['tab'] == 'requests',
          showsDeals: query['deals'] == '1',
          query: query['q'] ?? '',
        ),
      );
    },
  ),
  // 아래의 /nearby/:id보다 먼저 있어야 가게의 id로 읽히지 않는다
  GoRoute(
    path: '/nearby/new',
    builder: (_, state) {
      final query = state.uri.queryParameters;
      return memberPage(
        session,
        GuestTab.nearby,
        ShopFormPage(
          key: state.pageKey,
          shopId: query['shop'],
          requestId: query['request'],
          asksListing: query['as'] == 'request',
          query: query['q'] ?? '',
        ),
      );
    },
  ),
  GoRoute(path: '/nearby/saved', builder: (_, _) => memberPage(session, GuestTab.nearby, const SavedShopsPage())),
  GoRoute(
    path: '/nearby/requests/:id',
    builder: (_, state) =>
        memberPage(session, GuestTab.nearby, ShopRequestPage(key: state.pageKey, id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/nearby/:id',
    builder: (_, state) =>
        memberPage(session, GuestTab.nearby, ShopDetailPage(key: state.pageKey, id: state.pathParameters['id']!)),
  ),
  // 맡은 단체의 이름으로 올리는 제휴
  GoRoute(
    path: '/community/accounts/:id/deals/new',
    builder: (_, state) => memberPage(session, GuestTab.community, DealsFormPage(id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/community/accounts/:id/deals/:dealId',
    builder: (_, state) => memberPage(
      session,
      GuestTab.community,
      DealEditPage(id: state.pathParameters['id']!, dealId: state.pathParameters['dealId']!),
    ),
  ),
];
