import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/course/domain/entities/course.dart';
import '../../features/course/presentation/pages/course_connect_page.dart';
import '../../features/course/presentation/pages/course_page.dart';
import '../../features/course/presentation/pages/course_post_page.dart';
import '../../features/course/presentation/pages/course_posts_page.dart';
import '../../features/course/presentation/pages/course_settings_page.dart';
import '../../features/course/presentation/pages/courses_page.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../member_page.dart';

/// 내 과목의 주소. 서버(EcampusNotifier)가 알림에 넣는 주소와 같다.
List<RouteBase> courseRoutes(SessionStore session) => [
  GoRoute(path: '/courses', builder: (_, _) => memberPage(session, GuestTab.courses, const CoursesPage())),
  GoRoute(
    path: '/courses/connect',
    builder: (_, _) => memberPage(session, GuestTab.courses, const CourseConnectPage()),
  ),
  GoRoute(
    path: '/courses/settings',
    builder: (_, _) => memberPage(session, GuestTab.courses, const CourseSettingsPage()),
  ),
  GoRoute(
    path: '/courses/:id',
    builder: (_, state) => memberPage(session, GuestTab.courses, CoursePage(id: _courseId(state))),
  ),
  for (final (path, kind) in const [('notices', CoursePostKind.notice), ('materials', CoursePostKind.material)])
    GoRoute(
      path: '/courses/:id/$path',
      builder: (_, state) =>
          memberPage(session, GuestTab.courses, CoursePostsPage(courseId: _courseId(state), kind: kind)),
    ),
  GoRoute(
    path: '/courses/:id/posts/:post',
    builder: (_, state) => memberPage(session, GuestTab.courses, CoursePostPage(id: state.pathParameters['post']!)),
  ),
];

// 숫자가 아니면 없는 과목으로 안내한다
int _courseId(GoRouterState state) => int.tryParse(state.pathParameters['id']!) ?? 0;
