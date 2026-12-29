import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../../features/quiz/presentation/pages/quiz_edit_page.dart';
import '../../features/quiz/presentation/pages/quiz_open_page.dart';
import '../../features/quiz/presentation/pages/quiz_result_page.dart';
import '../../features/quiz/presentation/pages/quiz_results_page.dart';
import '../../features/quiz/presentation/pages/quiz_room_page.dart';
import '../../features/quiz/presentation/pages/quizzes_page.dart';
import '../member_page.dart';

/// 퀴즈의 주소. 웹과 같고, /quizzes/rooms/:id는 초대 링크와 QR, 채팅 카드의 주소다. 방은 로그인하지 않아도 구경할 수 있다.
List<RouteBase> quizRoutes(SessionStore session) => [
  GoRoute(path: '/quizzes', builder: (_, _) => memberPage(session, GuestTab.quizzes, const QuizzesPage())),
  GoRoute(
    path: '/quizzes/rooms/:id',
    builder: (_, state) => QuizRoomPage(key: state.pageKey, id: state.pathParameters['id']!),
  ),
  GoRoute(path: '/quizzes/results', builder: (_, _) => memberPage(session, GuestTab.quizzes, const QuizResultsPage())),
  GoRoute(
    path: '/quizzes/results/:roomId/:round',
    builder: (_, state) => memberPage(
      session,
      GuestTab.quizzes,
      QuizResultPage(roomId: state.pathParameters['roomId']!, round: state.pathParameters['round']!),
    ),
  ),
  GoRoute(
    path: '/quizzes/:id',
    builder: (_, state) => memberPage(
      session,
      GuestTab.quizzes,
      // AI가 준 초안의 주소에는 from=ai가 붙는다
      QuizEditPage(id: state.pathParameters['id']!, isFromAi: state.uri.queryParameters['from'] == 'ai'),
    ),
  ),
  GoRoute(
    path: '/quizzes/:id/open',
    builder: (_, state) => memberPage(session, GuestTab.quizzes, QuizOpenPage(id: state.pathParameters['id']!)),
  ),
];
