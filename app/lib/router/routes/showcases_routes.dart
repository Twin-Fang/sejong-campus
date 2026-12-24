import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../../features/showcase/presentation/pages/my_showcases_page.dart';
import '../../features/showcase/presentation/pages/showcase_detail_page.dart';
import '../../features/showcase/presentation/pages/showcase_form_page.dart';
import '../../features/showcase/presentation/pages/showcase_list_page.dart';
import '../member_page.dart';

/// 학생 앱·사이트 모음 화면의 주소. 로그인해야 보는 화면은 memberPage로 감싼다.
List<RouteBase> showcaseRoutes(SessionStore session) => [
  GoRoute(path: '/services', builder: (_, _) => const ShowcaseListPage()),
  // new와 mine은 :id보다 먼저 둔다
  GoRoute(path: '/services/new', builder: (_, _) => memberPage(session, GuestTab.showcases, const ShowcaseFormPage())),
  GoRoute(path: '/services/mine', builder: (_, _) => memberPage(session, GuestTab.showcases, const MyShowcasesPage())),
  GoRoute(
    path: '/services/mine/:id',
    builder: (_, state) => memberPage(session, GuestTab.showcases, ShowcaseFormPage(id: state.pathParameters['id'])),
  ),
  GoRoute(
    path: '/services/:id',
    builder: (_, state) => ShowcaseDetailPage(id: state.pathParameters['id']!, ad: state.extra == true),
  ),
];
