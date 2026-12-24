import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../../features/registration/presentation/pages/registration_page.dart';
import '../../features/timetable/presentation/pages/timetable_page.dart';
import '../../features/timetable/presentation/pages/wizard_page.dart';
import '../member_page.dart';

/// 시간표와 수강신청 연습 화면의 주소. 로그인해야 보는 화면은 memberPage로 감싼다.
List<RouteBase> timetableRoutes(SessionStore session) => [
  GoRoute(
    path: '/timetable',
    builder: (_, state) =>
        memberPage(session, GuestTab.timetable, TimetablePage(query: state.uri.queryParameters['q'])),
  ),
  GoRoute(
    path: '/timetable/wizard',
    builder: (_, state) =>
        memberPage(session, GuestTab.timetable, WizardPage(termId: state.uri.queryParameters['term'])),
  ),
  GoRoute(
    path: '/registration',
    builder: (_, state) => memberPage(
      session,
      GuestTab.registration,
      RegistrationPage(timetableId: state.uri.queryParameters['timetable']),
    ),
  ),
];
