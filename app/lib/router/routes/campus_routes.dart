import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/campus_guide/presentation/pages/cafeteria_page.dart';
import '../../features/campus_guide/presentation/pages/graduate_page.dart';
import '../../features/campus_guide/presentation/pages/lab_page.dart';
import '../../features/campus_guide/presentation/pages/labs_page.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../member_page.dart';

/// 대학원 모집, 연구실, 교내 식당 화면의 주소. 로그인해야 보는 화면은 memberPage로 감싼다.
List<RouteBase> campusRoutes(SessionStore session) => [
  // 대학원은 로그인 없이 본다
  GoRoute(path: '/graduate', builder: (_, _) => const GraduatePage()),
  GoRoute(path: '/graduate/labs', builder: (_, _) => const LabsPage()),
  GoRoute(
    path: '/graduate/labs/:id',
    builder: (_, state) => LabPage(id: state.pathParameters['id']!),
  ),
  GoRoute(path: '/cafeteria', builder: (_, _) => memberPage(session, GuestTab.cafeteria, const CafeteriaPage())),
];
