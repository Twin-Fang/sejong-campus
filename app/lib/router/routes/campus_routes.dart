import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/campus_guide/domain/entities/freshman_tip.dart';
import '../../features/campus_guide/presentation/pages/cafeteria_page.dart';
import '../../features/campus_guide/presentation/pages/freshman_page.dart';
import '../../features/campus_guide/presentation/pages/graduate_page.dart';
import '../../features/campus_guide/presentation/pages/lab_page.dart';
import '../../features/campus_guide/presentation/pages/labs_page.dart';
import '../../features/community/presentation/pages/post_page.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../../features/lab_post/presentation/pages/lab_post_form_page.dart';
import '../../features/lab_post/presentation/pages/lab_posts_page.dart';
import '../member_page.dart';

/// 신입생 꿀팁, 대학원 모집, 연구실, 연구실 모집, 교내 식당 화면의 주소. 로그인해야 보는 화면은 memberPage로 감싼다.
List<RouteBase> campusRoutes(SessionStore session) => [
  // 신입생 꿀팁과 대학원은 로그인 없이 본다
  GoRoute(
    path: '/freshman',
    builder: (_, state) => FreshmanPage(opened: state.extra as FreshmanTip?),
  ),
  GoRoute(path: '/graduate', builder: (_, _) => const GraduatePage()),
  GoRoute(path: '/graduate/labs', builder: (_, _) => const LabsPage()),
  GoRoute(
    path: '/graduate/labs/:id',
    builder: (_, state) => LabPage(id: state.pathParameters['id']!),
  ),
  // 연구실 모집은 커뮤니티 글이라 로그인해야 본다. write는 :id보다 먼저 둔다
  GoRoute(
    path: '/graduate/recruits',
    builder: (_, state) =>
        memberPage(session, GuestTab.community, LabPostsPage(labId: state.uri.queryParameters['lab'])),
  ),
  GoRoute(
    path: '/graduate/recruits/write',
    builder: (_, state) =>
        memberPage(session, GuestTab.community, LabPostFormPage(labId: state.uri.queryParameters['lab'])),
  ),
  GoRoute(
    path: '/graduate/recruits/:id',
    builder: (_, state) => memberPage(
      session,
      GuestTab.community,
      PostPage(id: state.pathParameters['id']!, justPosted: state.extra == true),
    ),
  ),
  GoRoute(
    path: '/graduate/recruits/:id/edit',
    builder: (_, state) => memberPage(session, GuestTab.community, LabPostFormPage(postId: state.pathParameters['id'])),
  ),
  GoRoute(path: '/cafeteria', builder: (_, _) => memberPage(session, GuestTab.cafeteria, const CafeteriaPage())),
];
