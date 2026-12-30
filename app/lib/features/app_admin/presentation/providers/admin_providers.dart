import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../app_status/presentation/providers/app_block_provider.dart';
import '../../../popup_notice/presentation/providers/popup_notices_provider.dart';
import '../../../review/domain/entities/course_review.dart' show Paged;
import '../../data/repositories/admin_repository.dart';
import '../../domain/entities/admin.dart';
import '../../domain/entities/admin_member.dart';
import '../../domain/entities/admin_permission.dart';
import '../../domain/entities/admin_report.dart';
import '../../domain/entities/admin_support.dart';
import '../admin_lock.dart';

final adminLockProvider = Provider<AdminLock>((ref) {
  final lock = AdminLock();
  ref.onDispose(lock.dispose);
  return lock;
});

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  final lock = ref.watch(adminLockProvider);
  return AdminRepository(ref.watch(dioProvider), onDenied: lock.deny);
});

/// 관리 화면의 값. 로그인이 바뀌면 다시 받아, 앞 관리자가 보던 것이 남지 않는다.
AdminRepository _repository(Ref ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(adminRepositoryProvider);
}

/// 내가 볼 수 있는 화면을 정한다. 본인을 확인해 관리 화면을 열 때마다 다시 받는다.
final adminMeProvider = FutureProvider.autoDispose<AdminMe>((ref) => _repository(ref).getMe());

final adminPendingProvider = FutureProvider.autoDispose<AdminPending>((ref) => _repository(ref).getPending());

final adminSettingsProvider = FutureProvider.autoDispose<AdminSettings>((ref) => _repository(ref).getSettings());

final adminPopupsProvider = FutureProvider.autoDispose<List<AdminPopup>>((ref) => _repository(ref).getPopups());

final adminInquiriesProvider = FutureProvider.autoDispose.family<Paged<AdminInquiry>, ({InquiryState state, int page})>(
  (ref, key) => _repository(ref).getInquiries(key.state, key.page),
);

final adminInquiryProvider = FutureProvider.autoDispose.family<AdminInquiry, String>(
  (ref, id) => _repository(ref).getInquiry(id),
);

final adminMemberCountsProvider = FutureProvider.autoDispose<MemberCounts>((ref) => _repository(ref).getMemberCounts());

typedef MembersKey = ({String query, MemberFilter filter, int page});

final adminMembersProvider = FutureProvider.autoDispose.family<Paged<MemberSummary>, MembersKey>(
  (ref, key) => _repository(ref).searchMembers(key.query, key.page, key.filter),
);

final adminMemberProvider = FutureProvider.autoDispose.family<MemberDetail, String>(
  (ref, id) => _repository(ref).getMember(id),
);

final adminMemberActivitiesProvider = FutureProvider.autoDispose.family<Paged<MemberActivity>, ({String id, int page})>(
  (ref, key) => _repository(ref).getMemberActivities(key.id, key.page),
);

final adminSupportRoomsProvider = FutureProvider.autoDispose.family<Paged<SupportRoom>, ({bool isUnread, int page})>(
  (ref, key) => _repository(ref).getSupportRooms(key.page, isUnread: key.isUnread),
);

final adminClubsProvider = FutureProvider.autoDispose<List<ClubApplication>>(
  (ref) => _repository(ref).getClubApplications(),
);

final adminShowcasesProvider = FutureProvider.autoDispose.family<Paged<ShowcaseApplication>, int>(
  (ref, page) => _repository(ref).getShowcases(page),
);

final adminStudentNewsProvider = FutureProvider.autoDispose.family<Paged<StudentNewsApplication>, int>(
  (ref, page) => _repository(ref).getStudentNews(page),
);

typedef ReportsKey = ({ReportKind kind, bool isHandled, int page});

final adminReportsProvider = FutureProvider.autoDispose.family<Paged<AdminReport>, ReportsKey>(
  (ref, key) => _repository(ref).getReports(key.kind, key.page, isHandled: key.isHandled),
);

final adminNearbyProvider = FutureProvider.autoDispose
    .family<({List<NearbyMessage> before, List<NearbyMessage> after}), String>(
      (ref, id) => _repository(ref).getNearby(id),
    );

final adminFileProvider = FutureProvider.autoDispose.family<Uint8List, String>(
  (ref, path) => _repository(ref).getFile(path),
);

/// 학생에게 메시지를 보냈거나 답장을 읽은 뒤에 부른다.
void refreshAdminSupport(ProviderContainer container) {
  container
    ..invalidate(adminPendingProvider)
    ..invalidate(adminSupportRoomsProvider);
}

/// 설정을 바꾼 뒤에 부른다. 이 휴대폰의 앱을 막거나 푸는 일도 함께 다시 본다.
void refreshAdminSettings(ProviderContainer container) {
  container
    ..invalidate(adminSettingsProvider)
    ..invalidate(appBlockProvider);
}

void refreshAdminPopups(ProviderContainer container) {
  container
    ..invalidate(adminPopupsProvider)
    ..invalidate(popupNoticesProvider);
}

/// 학생을 정지하거나 푼 뒤에 부른다. 회원 수와 목록, 상세를 다시 받는다.
void refreshAdminMembers(ProviderContainer container) {
  container
    ..invalidate(adminMemberCountsProvider)
    ..invalidate(adminMembersProvider)
    ..invalidate(adminMemberProvider);
}

/// 문의, 신고, 신청을 처리한 뒤에 부른다. 건수와 목록을 다시 받는다.
void refreshAdminWork(ProviderContainer container) {
  container
    ..invalidate(adminPendingProvider)
    ..invalidate(adminInquiriesProvider)
    ..invalidate(adminInquiryProvider)
    ..invalidate(adminReportsProvider)
    ..invalidate(adminClubsProvider)
    ..invalidate(adminShowcasesProvider)
    ..invalidate(adminStudentNewsProvider)
    ..invalidate(adminSupportRoomsProvider);
}
