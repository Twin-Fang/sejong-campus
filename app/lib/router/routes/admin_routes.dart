import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/app_admin/domain/entities/admin.dart';
import '../../features/app_admin/domain/entities/admin_permission.dart';
import '../../features/app_admin/domain/entities/admin_report.dart';
import '../../features/app_admin/presentation/admin_lock.dart';
import '../../features/app_admin/presentation/pages/admin_answers_page.dart';
import '../../features/app_admin/presentation/pages/admin_applications_page.dart';
import '../../features/app_admin/presentation/pages/admin_home_page.dart';
import '../../features/app_admin/presentation/pages/admin_inquiries_page.dart';
import '../../features/app_admin/presentation/pages/admin_maintenance_page.dart';
import '../../features/app_admin/presentation/pages/admin_members_page.dart';
import '../../features/app_admin/presentation/pages/admin_message_page.dart';
import '../../features/app_admin/presentation/pages/admin_popups_page.dart';
import '../../features/app_admin/presentation/pages/admin_report_page.dart';
import '../../features/app_admin/presentation/pages/admin_reports_page.dart';
import '../../features/app_admin/presentation/pages/admin_student_news_pages.dart';
import '../../features/app_admin/presentation/pages/admin_support_page.dart';
import '../../features/app_admin/presentation/pages/admin_unlock_page.dart';
import '../../features/app_admin/presentation/pages/admin_versions_page.dart';
import '../../features/app_admin/presentation/widgets/admin_guard.dart';
import '../../features/app_admin/presentation/widgets/admin_parts.dart';

/// 관리 화면의 주소. 모두 [adminHome]으로 시작해서 AdminCover가 덮는다. /admin과 /admin/inquiries/:id는 푸시로도 온다.
List<RouteBase> adminRoutes(AdminLock lock) {
  Widget guarded(Set<AdminPermission> needs, Widget page) =>
      adminPage(lock, () => lock.wasOpened, AdminGuard(needs: needs, child: page));
  GoRoute route(String path, Set<AdminPermission> needs, Widget Function(GoRouterState state) page) =>
      GoRoute(path: path, builder: (_, state) => guarded(needs, page(state)));
  // 목록에서 고른 것을 그대로 넘기는 화면. 주소만으로 열면 목록으로 보낸다
  GoRoute passed<T extends Object>(
    String path,
    String list,
    Set<AdminPermission> needs,
    Widget Function(T passed) page,
  ) => GoRoute(
    path: path,
    redirect: (_, state) => state.extra is T ? null : list,
    builder: (_, state) => guarded(needs, page(state.extra! as T)),
  );
  final reports = {for (final kind in ReportKind.values) kind.permission};
  return [
    GoRoute(path: adminHome, builder: (_, _) => adminPage(lock, () => lock.wasOpened, const AdminHomePage())),
    route('/admin/versions', const {AdminPermission.appVersion}, (_) => const AdminVersionsPage()),
    for (final platform in AppPlatform.values) ...[
      route('/admin/versions/${platform.code}', const {
        AdminPermission.appVersion,
      }, (_) => AdminVersionPage(platform: platform)),
      route(
        '/admin/versions/${platform.code}/message',
        const {AdminPermission.appVersion},
        (_) => AdminMessagePage(
          title: '업데이트 안내 글',
          label: '${platform.label} 업데이트 화면에 보이는 글',
          settingKey: platform.messageKey,
        ),
      ),
    ],
    route('/admin/maintenance', const {AdminPermission.appMaintenance}, (_) => const AdminMaintenancePage()),
    route('/admin/maintenance/message', const {
      AdminPermission.appMaintenance,
    }, (_) => const AdminMessagePage(title: '점검 안내 글', label: '점검 화면에 보이는 글', settingKey: AdminKey.maintenanceMessage)),
    route('/admin/maintenance/end', const {AdminPermission.appMaintenance}, (_) => const AdminMaintenanceEndPage()),
    route('/admin/maintenance/preview', const {
      AdminPermission.appMaintenance,
    }, (_) => const AdminMaintenancePreviewPage()),
    route('/admin/popups', const {AdminPermission.popupNotice}, (_) => const AdminPopupsPage()),
    // new는 :id보다 먼저 둔다
    route('/admin/popups/new', const {AdminPermission.popupNotice}, (_) => const AdminPopupFormPage()),
    route('/admin/popups/:id', const {
      AdminPermission.popupNotice,
    }, (state) => AdminPopupPage(id: state.pathParameters['id']!)),
    route('/admin/answers', const {AdminPermission.dailyAnswers}, (_) => const AdminAnswersPage()),
    route('/admin/login-unlock', const {AdminPermission.loginUnlock}, (_) => const AdminUnlockPage()),
    route('/admin/members', const {AdminPermission.memberView}, (_) => const AdminMembersPage()),
    route('/admin/members/:id', const {
      AdminPermission.memberView,
    }, (state) => AdminMemberPage(id: state.pathParameters['id']!)),
    route('/admin/members/:id/suspend', const {
      AdminPermission.memberSuspend,
    }, (state) => AdminSuspendPage(id: state.pathParameters['id']!)),
    route('/admin/inquiries', const {AdminPermission.inquiry}, (_) => const AdminInquiriesPage()),
    route('/admin/inquiries/:id', const {
      AdminPermission.inquiry,
    }, (state) => AdminInquiryPage(id: state.pathParameters['id']!)),
    route('/admin/support', const {AdminPermission.support}, (_) => const AdminSupportPage()),
    route('/admin/support/:id', const {
      AdminPermission.support,
    }, (state) => AdminSupportRoomPage(id: state.pathParameters['id']!)),
    route('/admin/reports', reports, (_) => const AdminReportsPage()),
    passed<AdminReport>('/admin/report', '/admin/reports', reports, (report) => AdminReportPage(report: report)),
    route('/admin/clubs', const {AdminPermission.club}, (_) => const AdminClubsPage()),
    passed<ClubApplication>('/admin/club-application', '/admin/clubs', const {
      AdminPermission.club,
    }, (application) => AdminClubPage(application: application)),
    route('/admin/student-news', const {AdminPermission.studentNews}, (_) => const AdminStudentNewsListPage()),
    passed<StudentNewsApplication>('/admin/student-news-application', '/admin/student-news', const {
      AdminPermission.studentNews,
    }, (application) => AdminStudentNewsPage(application: application)),
    route('/admin/showcases', const {AdminPermission.showcase}, (_) => const AdminShowcasesPage()),
    passed<ShowcaseApplication>('/admin/showcase-application', '/admin/showcases', const {
      AdminPermission.showcase,
    }, (application) => AdminShowcasePage(application: application)),
  ];
}
