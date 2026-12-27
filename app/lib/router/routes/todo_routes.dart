import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../../features/meet/presentation/widgets/meet_gate.dart';
import '../../features/todo/presentation/pages/friend_todos_page.dart';
import '../../features/todo/presentation/pages/todo_categories_page.dart';
import '../../features/todo/presentation/pages/todos_page.dart';
import '../member_page.dart';

/// 할 일의 주소. /todos는 서버(FriendTodoService)가 응원 알림에 넣는 주소이고, day가 있으면 그 날을 연다.
List<RouteBase> todoRoutes(SessionStore session) => [
  GoRoute(
    path: '/todos',
    builder: (_, state) => memberPage(
      session,
      GuestTab.todos,
      MeetGate(
        title: '할 일',
        child: TodosPage(day: state.uri.queryParameters['day']),
      ),
    ),
  ),
  GoRoute(path: '/todos/friends', builder: (_, _) => memberPage(session, GuestTab.todos, const FriendTodosPage())),
  GoRoute(
    path: '/todos/categories',
    builder: (_, _) => memberPage(session, GuestTab.todos, const TodoCategoriesPage()),
  ),
];
