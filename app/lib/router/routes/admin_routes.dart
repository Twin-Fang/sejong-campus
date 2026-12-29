import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/app_admin/domain/entities/admin.dart';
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
import '../../features/app_admin/presentation/widgets/admin_parts.dart';

/// 관리 화면의 주소. 모두 [adminHome]으로 시작해서 AdminCover가 덮는다. /admin과 /admin/inquiries/:id는 푸시로도 온다.
List<RouteBase> adminRoutes(AdminLock lock) {
  GoRoute route(String path, Widget Function(GoRouterState state) page) =>
      GoRoute(path: path, builder: (_, state) => adminPage(lock, () => lock.wasOpened, page(state)));
  // 목록에서 고른 것을 그대로 넘기는 화면. 주소만으로 열면 목록으로 보낸다
  GoRoute passed<T extends Object>(String path, String list, Widget Function(T passed) page) => GoRoute(
    path: path,
    redirect: (_, state) => state.extra is T ? null : list,
    builder: (_, state) => adminPage(lock, () => lock.wasOpened, page(state.extra! as T)),
  );
  return [
    route(adminHome, (_) => const AdminHomePage()),
    route('/admin/versions', (_) => const AdminVersionsPage()),
    for (final platform in AppPlatform.values) ...[
      route('/admin/versions/${platform.code}', (_) => AdminVersionPage(platform: platform)),
      route(
        '/admin/versions/${platform.code}/message',
        (_) => AdminMessagePage(
          title: '업데이트 안내 글',
          label: '${platform.label} 업데이트 화면에 보이는 글',
          settingKey: platform.messageKey,
        ),
      ),
    ],
    route('/admin/maintenance', (_) => const AdminMaintenancePage()),
    route(
      '/admin/maintenance/message',
      (_) => const AdminMessagePage(title: '점검 안내 글', label: '점검 화면에 보이는 글', settingKey: AdminKey.maintenanceMessage),
    ),
    route('/admin/maintenance/end', (_) => const AdminMaintenanceEndPage()),
    route('/admin/maintenance/preview', (_) => const AdminMaintenancePreviewPage()),
    route('/admin/popups', (_) => const AdminPopupsPage()),
    // new는 :id보다 먼저 둔다
    route('/admin/popups/new', (_) => const AdminPopupFormPage()),
    route('/admin/popups/:id', (state) => AdminPopupPage(id: state.pathParameters['id']!)),
    route('/admin/answers', (_) => const AdminAnswersPage()),
    route('/admin/login-unlock', (_) => const AdminUnlockPage()),
    route('/admin/members', (_) => const AdminMembersPage()),
    route('/admin/members/:id', (state) => AdminMemberPage(id: state.pathParameters['id']!)),
    route('/admin/members/:id/suspend', (state) => AdminSuspendPage(id: state.pathParameters['id']!)),
    route('/admin/inquiries', (_) => const AdminInquiriesPage()),
    route('/admin/inquiries/:id', (state) => AdminInquiryPage(id: state.pathParameters['id']!)),
    route('/admin/support', (_) => const AdminSupportPage()),
    route('/admin/support/:id', (state) => AdminSupportRoomPage(id: state.pathParameters['id']!)),
    route('/admin/reports', (_) => const AdminReportsPage()),
    passed<AdminReport>('/admin/report', '/admin/reports', (report) => AdminReportPage(report: report)),
    route('/admin/clubs', (_) => const AdminClubsPage()),
    passed<ClubApplication>(
      '/admin/club-application',
      '/admin/clubs',
      (application) => AdminClubPage(application: application),
    ),
    route('/admin/student-news', (_) => const AdminStudentNewsListPage()),
    passed<StudentNewsApplication>(
      '/admin/student-news-application',
      '/admin/student-news',
      (application) => AdminStudentNewsPage(application: application),
    ),
    route('/admin/showcases', (_) => const AdminShowcasesPage()),
    passed<ShowcaseApplication>(
      '/admin/showcase-application',
      '/admin/showcases',
      (application) => AdminShowcasePage(application: application),
    ),
  ];
}
