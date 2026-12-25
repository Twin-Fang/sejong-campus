import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/inquiry/presentation/pages/inquiry_form_page.dart';
import '../../features/inquiry/presentation/pages/inquiry_page.dart';
import '../../features/inquiry/presentation/pages/my_inquiries_page.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../member_page.dart';

/// 문의와 오류 제보의 주소. 답변 알림으로 오는 주소라 웹과 같다.
List<RouteBase> inquiryRoutes(SessionStore session) => [
  GoRoute(path: '/me/inquiries', builder: (_, _) => memberPage(session, GuestTab.inquiries, const MyInquiriesPage())),
  // new는 :id보다 먼저 둔다
  GoRoute(
    path: '/me/inquiries/new',
    builder: (_, _) => memberPage(session, GuestTab.inquiries, const InquiryFormPage()),
  ),
  GoRoute(
    path: '/me/inquiries/:id',
    builder: (_, state) => memberPage(session, GuestTab.inquiries, InquiryPage(id: state.pathParameters['id']!)),
  ),
];
