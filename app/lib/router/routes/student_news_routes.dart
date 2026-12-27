import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../../features/student_news/presentation/pages/my_student_news_pages.dart';
import '../../features/student_news/presentation/pages/student_news_form_page.dart';
import '../../features/student_news/presentation/pages/student_news_page.dart';
import '../member_page.dart';

/// 학생 소식의 주소. 목록은 공지 화면(/notices?tab=student)에 있다.
List<RouteBase> studentNewsRoutes(SessionStore session) => [
  // new와 mine은 :id보다 먼저 둔다
  GoRoute(
    path: '/student-news/new',
    builder: (_, state) {
      final query = state.uri.queryParameters;
      return memberPage(
        session,
        GuestTab.studentNews,
        StudentNewsFormPage(clubId: query['club'], eventId: query['event'], fromId: query['from']),
      );
    },
  ),
  GoRoute(
    path: '/student-news/mine',
    builder: (_, _) => memberPage(session, GuestTab.studentNews, const MyStudentNewsListPage()),
  ),
  GoRoute(
    path: '/student-news/mine/:id',
    builder: (_, state) =>
        memberPage(session, GuestTab.studentNews, MyStudentNewsPage(id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/student-news/mine/:id/edit',
    builder: (_, state) =>
        memberPage(session, GuestTab.studentNews, StudentNewsFormPage(editId: state.pathParameters['id'])),
  ),
  GoRoute(
    path: '/student-news/sent/:id',
    builder: (_, state) =>
        memberPage(session, GuestTab.studentNews, StudentNewsSentPage(id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/student-news/:id',
    builder: (_, state) => memberPage(session, GuestTab.studentNews, StudentNewsPage(id: state.pathParameters['id']!)),
  ),
];
