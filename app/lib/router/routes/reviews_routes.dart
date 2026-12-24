import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/evaluation/presentation/pages/evaluation_page.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../../features/review/domain/entities/course_review.dart';
import '../../features/review/presentation/pages/course_reviews_page.dart';
import '../../features/review/presentation/pages/review_write_page.dart';
import '../../features/review/presentation/pages/reviews_page.dart';
import '../member_page.dart';

/// 강의평 화면의 주소. 로그인해야 보는 화면은 memberPage로 감싼다.
List<RouteBase> reviewRoutes(SessionStore session) => [
  GoRoute(path: '/reviews', builder: (_, _) => memberPage(session, GuestTab.reviews, const ReviewsPage())),
  GoRoute(
    path: '/reviews/write',
    builder: (_, state) =>
        memberPage(session, GuestTab.reviews, ReviewWritePage(editing: state.extra as CourseReview?)),
  ),
  GoRoute(
    path: '/reviews/evaluation',
    builder: (_, _) => memberPage(session, GuestTab.reviews, const EvaluationPage()),
  ),
  GoRoute(
    path: '/reviews/:course/:instructor',
    builder: (_, state) => memberPage(
      session,
      GuestTab.reviews,
      CourseReviewsPage(courseNumber: state.pathParameters['course']!, instructor: state.pathParameters['instructor']!),
    ),
  ),
];
