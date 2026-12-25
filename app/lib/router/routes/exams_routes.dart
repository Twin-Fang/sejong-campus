import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/exam/presentation/pages/exam_detail_page.dart';
import '../../features/exam/presentation/pages/exam_list_page.dart';
import '../../features/exam/presentation/pages/exam_upload_page.dart';
import '../../features/exam/presentation/pages/takedown_page.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../member_page.dart';

/// 족보 화면의 주소. 로그인해야 보는 화면은 memberPage로 감싼다.
List<RouteBase> examRoutes(SessionStore session) => [
  GoRoute(
    path: '/exams',
    builder: (_, state) =>
        memberPage(session, GuestTab.exams, ExamListPage(query: state.uri.queryParameters['q'] ?? '')),
  ),
  GoRoute(path: '/exams/upload', builder: (_, _) => memberPage(session, GuestTab.exams, const ExamUploadPage())),
  GoRoute(
    path: '/exams/:id',
    builder: (_, state) => memberPage(session, GuestTab.exams, ExamDetailPage(id: state.pathParameters['id']!)),
  ),
  // 학교 계정이 없는 저작권자도 쓴다
  GoRoute(path: '/takedown', builder: (_, _) => const TakedownPage()),
];
