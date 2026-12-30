import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/club/domain/entities/club.dart';
import '../../features/club/presentation/club_service.dart';
import '../../features/club/presentation/pages/club_activity_pages.dart';
import '../../features/club/presentation/pages/club_apply_page.dart';
import '../../features/club/presentation/pages/club_detail_page.dart';
import '../../features/club/presentation/event_form_labels.dart' show PaymentFilter;
import '../../features/club/presentation/pages/club_event_applicant_page.dart';
import '../../features/club/presentation/pages/club_event_applicants_page.dart';
import '../../features/club/presentation/pages/club_event_apply_page.dart';
import '../../features/club/presentation/pages/club_event_form_page.dart';
import '../../features/club/presentation/pages/club_event_page.dart';
import '../../features/club/presentation/pages/club_guide_pages.dart';
import '../../features/club/presentation/pages/club_introduction_page.dart';
import '../../features/club/presentation/pages/club_invite_page.dart';
import '../../features/club/presentation/pages/club_join_page.dart';
import '../../features/club/presentation/pages/club_manage_page.dart';
import '../../features/club/presentation/pages/club_managers_page.dart';
import '../../features/club/presentation/pages/club_members_page.dart';
import '../../features/club/presentation/pages/club_notice_form_page.dart';
import '../../features/club/presentation/pages/club_notice_page.dart';
import '../../features/club/presentation/pages/club_poll_form_page.dart';
import '../../features/club/presentation/pages/club_poll_page.dart';
import '../../features/club/presentation/pages/club_post_page.dart';
import '../../features/club/presentation/pages/club_posts_pages.dart';
import '../../features/club/presentation/pages/club_recruit_page.dart';
import '../../features/club/presentation/pages/club_rooms_page.dart';
import '../../features/club/presentation/pages/club_roster_page.dart';
import '../../features/club/presentation/pages/club_transfer_page.dart';
import '../../features/club/presentation/pages/my_club_roster_page.dart';
import '../../features/club/presentation/pages/interview_form_page.dart';
import '../../features/club/presentation/pages/recruit_application_page.dart';
import '../../features/club/presentation/pages/recruit_applications_page.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../../features/meet/presentation/widgets/meet_gate.dart';
import '../member_page.dart';
import '../service_shell.dart';

/// 동아리 화면의 주소. 로그인해야 보는 화면은 memberPage로 감싼다.
/// 공지, 행사, 투표, 명부, 지원 화면의 주소는 서버가 알림에 넣는 주소와 같고, /clubs/join은 초대 링크와 QR의 주소다.
List<RouteBase> clubRoutes(SessionStore session) {
  GoRoute route(String path, Widget Function(String id, GoRouterState state) page) => GoRoute(
    path: '/clubs/:id$path',
    builder: (_, state) => memberPage(session, GuestTab.clubs, page(state.pathParameters['id']!, state)),
  );
  // 적는 화면은 내가 누구인지 안 뒤에 열어야 적던 것을 되찾는다
  GoRoute writing(String path, Widget Function(String id, GoRouterState state) page) =>
      route(path, (id, state) => MeetGate(key: state.pageKey, title: '동아리', child: page(id, state)));
  return [
    // 서비스의 탭과 apply, join은 :id보다 먼저 둔다
    ...serviceRoutes(session, clubService),
    GoRoute(
      path: '/clubs/apply',
      builder: (_, state) => memberPage(
        session,
        GuestTab.clubs,
        MeetGate(
          title: '동아리',
          child: ClubApplyPage(clubId: state.uri.queryParameters['club']),
        ),
      ),
    ),
    GoRoute(
      path: '/clubs/join',
      builder: (_, state) {
        final query = state.uri.queryParameters;
        return memberPage(session, GuestTab.clubs, ClubJoinPage(code: query['code'], clubId: query['club']));
      },
    ),
    GoRoute(
      path: '/clubs/:id',
      builder: (_, state) => ClubDetailPage(id: state.pathParameters['id']!),
    ),
    route('/members', (id, _) => ClubMembersPage(id: id)),
    route('/rooms', (id, _) => ClubRoomsPage(id: id)),
    writing('/roster/me', (id, _) => MyClubRosterPage(id: id)),
    // new는 :itemId보다 먼저 둔다
    route('/notices', (id, _) => ClubNoticesPage(id: id)),
    writing('/notices/new', (id, _) => ClubNoticeFormPage(id: id)),
    route('/notices/:itemId', (id, state) => ClubNoticePage(id: id, noticeId: state.pathParameters['itemId']!)),
    writing(
      '/notices/:itemId/edit',
      (id, state) => ClubNoticeFormPage(id: id, noticeId: state.pathParameters['itemId']),
    ),
    route('/events', (id, _) => ClubEventsPage(id: id)),
    writing('/events/new', (id, _) => ClubEventFormPage(id: id)),
    route('/events/:itemId', (id, state) => ClubEventPage(id: id, eventId: state.pathParameters['itemId']!)),
    writing('/events/:itemId/edit', (id, state) => ClubEventFormPage(id: id, eventId: state.pathParameters['itemId'])),
    writing(
      '/events/:itemId/apply',
      (id, state) => ClubEventApplyPage(id: id, eventId: state.pathParameters['itemId']!),
    ),
    route(
      '/events/:itemId/applications',
      (id, state) => ClubEventApplicantsPage(id: id, eventId: state.pathParameters['itemId']!),
    ),
    route(
      '/events/:itemId/applications/:applicantId',
      (id, state) => ClubEventApplicantPage(
        // 다음 사람으로 바꿔 열 때 앞사람의 화면을 이어 쓰지 않는다
        key: state.pageKey,
        id: id,
        eventId: state.pathParameters['itemId']!,
        applicantId: state.pathParameters['applicantId']!,
        filter: PaymentFilter.of(state.uri.queryParameters['state']),
      ),
    ),
    route('/polls', (id, _) => ClubPollsPage(id: id)),
    writing('/polls/new', (id, _) => ClubPollFormPage(id: id)),
    route('/polls/:itemId', (id, state) => ClubPollPage(id: id, pollId: state.pathParameters['itemId']!)),
    writing('/polls/:itemId/edit', (id, state) => ClubPollFormPage(id: id, pollId: state.pathParameters['itemId'])),
    writing('/recruits/:postId', (id, state) => ClubRecruitPage(id: id, postId: state.pathParameters['postId']!)),
    writing(
      '/recruits/:postId/edit',
      (id, state) => ClubRecruitEditPage(id: id, postId: state.pathParameters['postId']!),
    ),
    route('/manage', (id, _) => ClubManagePage(id: id)),
    route('/manage/roster', (id, _) => ClubRosterPage(id: id)),
    route('/manage/managers', (id, _) => ClubManagersPage(id: id)),
    route('/manage/invite', (id, _) => ClubInvitePage(id: id)),
    route('/manage/guides', (id, _) => ClubGuidesPage(id: id)),
    route('/manage/guides/:itemId', (id, state) => ClubGuidePage(id: id, guideId: state.pathParameters['itemId']!)),
    route('/manage/transfer', (id, _) => ClubTransferPage(id: id)),
    route('/manage/recruits', (id, _) => ClubRecruitsPage(id: id)),
    route(
      '/manage/recruits/:postId',
      (id, state) => RecruitApplicationsPage(id: id, postId: state.pathParameters['postId']!),
    ),
    // 지원서의 id로 읽히지 않게 먼저 둔다
    writing(
      '/manage/recruits/:postId/interview',
      (id, state) => InterviewFormPage(id: id, postId: state.pathParameters['postId']!),
    ),
    writing(
      '/manage/recruits/:postId/:applicationId',
      (id, state) => RecruitApplicationPage(
        id: id,
        postId: state.pathParameters['postId']!,
        applicationId: state.pathParameters['applicationId']!,
      ),
    ),
    route('/manage/posts', (id, _) => ClubPublicPage(id: id)),
    writing('/manage/introduction', (id, _) => ClubIntroductionPage(id: id)),
    writing(
      '/manage/posts/:postId',
      (id, state) => ClubPostPage(
        id: id,
        postId: state.pathParameters['postId']!,
        type: state.uri.queryParameters['type'] == ClubPostType.news.name ? ClubPostType.news : ClubPostType.recruit,
      ),
    ),
  ];
}
