import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/event/presentation/pages/event_check_in_page.dart';
import '../../features/event/presentation/pages/event_form_page.dart';
import '../../features/event/presentation/pages/event_manage_page.dart';
import '../../features/event/presentation/pages/event_page.dart';
import '../../features/event/presentation/pages/events_page.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../member_page.dart';

/// 행사의 주소. /events/:id는 서버(EntryNotices)가 알림에 넣는 주소이고, 웹의 주소와 같다. 찍는 화면은 앱에만 있다.
List<RouteBase> eventRoutes(SessionStore session) => [
  GoRoute(path: '/events', builder: (_, _) => memberPage(session, GuestTab.events, const EventsPage())),
  // 아래의 /events/:id보다 먼저 있어야 행사의 id로 읽히지 않는다
  GoRoute(path: '/events/past', builder: (_, _) => memberPage(session, GuestTab.events, const PastEventsPage())),
  GoRoute(path: '/events/new', builder: (_, _) => memberPage(session, GuestTab.events, const EventFormPage())),
  GoRoute(
    path: '/events/:id',
    builder: (_, state) =>
        memberPage(session, GuestTab.events, EventPage(key: state.pageKey, id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/events/:id/edit',
    builder: (_, state) => memberPage(session, GuestTab.events, EventFormPage(id: state.pathParameters['id'])),
  ),
  GoRoute(
    path: '/events/:id/manage',
    builder: (_, state) =>
        memberPage(session, GuestTab.events, EventManagePage(key: state.pageKey, id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/events/:id/check-in',
    builder: (_, state) => memberPage(session, GuestTab.events, EventCheckInPage(id: state.pathParameters['id']!)),
  ),
];
