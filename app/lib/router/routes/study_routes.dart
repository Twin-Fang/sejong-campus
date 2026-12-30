import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/classic/presentation/pages/classics_page.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../../core/widgets/back_scaffold.dart';
import '../../features/me/presentation/pages/credit_page.dart';
import '../../features/me/presentation/pages/my_invite_page.dart';
import '../../features/me/presentation/widgets/academic_view.dart';
import '../../features/me/presentation/widgets/me_view.dart';
import '../../features/study_timer/presentation/pages/study_ranking_page.dart';
import '../../features/study_timer/presentation/pages/study_records_page.dart';
import '../../features/study_timer/presentation/pages/study_timer_page.dart';
import '../../features/study_timer/presentation/study_timer_labels.dart';
import '../member_page.dart';

/// 수업 탭의 시간표와 성적, 공부 타이머, 졸업 계획, 고전독서 인증, 크레딧, 친구 초대, 공개 프로필 신고 화면의 주소. 로그인해야 보는 화면은 memberPage로 감싼다.
/// 졸업 계획은 내 정보의 "성적과 졸업 요건" 안에, 신고는 공개 프로필 안에 있어 따로 주소가 없다.
List<RouteBase> studyRoutes(SessionStore session) => [
  GoRoute(
    path: '/study/schedule',
    builder: (_, _) => memberPage(
      session,
      GuestTab.timetable,
      const BackScaffold(
        title: '시간표',
        body: AcademicView(view: MeView.time),
      ),
    ),
  ),
  GoRoute(
    path: '/study/grades',
    builder: (_, _) => memberPage(
      session,
      GuestTab.me,
      const BackScaffold(
        title: '성적과 졸업 요건',
        body: AcademicView(view: MeView.grades),
      ),
    ),
  ),
  GoRoute(path: studyTimerPath, builder: (_, _) => memberPage(session, GuestTab.studyTimer, const StudyTimerPage())),
  GoRoute(
    path: studyRankingPath,
    builder: (_, _) => memberPage(session, GuestTab.studyTimer, const StudyRankingPage()),
  ),
  GoRoute(
    path: studyRecordsPath,
    builder: (_, _) => memberPage(session, GuestTab.studyTimer, const StudyRecordsPage()),
  ),
  GoRoute(path: '/classics', builder: (_, _) => memberPage(session, GuestTab.classics, const ClassicsPage())),
  GoRoute(path: '/credit', builder: (_, _) => memberPage(session, GuestTab.me, const CreditPage())),
  GoRoute(path: '/credit/invite', builder: (_, _) => memberPage(session, GuestTab.me, const MyInvitePage())),
];
