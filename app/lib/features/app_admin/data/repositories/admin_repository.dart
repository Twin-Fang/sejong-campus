import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/get_bytes.dart';
import '../../../notice/data/repositories/guard_request.dart';
import '../../../review/domain/entities/course_review.dart' show Paged;
import '../../domain/entities/admin.dart';
import '../../domain/entities/admin_member.dart';
import '../../domain/entities/admin_permission.dart';
import '../../domain/entities/admin_report.dart';
import '../../domain/entities/admin_support.dart';
import '../models/admin_models.dart';

const _pageSize = 20;

/// 관리자 명단에 없을 때 서버가 주는 까닭.
const notAdminReason = 'APP_ADMIN_ONLY';

/// 앱 관리 화면의 서버. 권한은 요청마다 서버가 확인하고, 명단에서 빠졌다고 답하면 [onDenied]를 부른다.
/// 실패하면 AppException을 던진다.
class AdminRepository {
  const AdminRepository(this._dio, {required this.onDenied});

  final Dio _dio;
  final void Function() onDenied;

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await guardRequest(request);
    } on AppException catch (error) {
      if (error.reason == notAdminReason) onDenied();
      rethrow;
    }
  }

  Future<Json> _getJson(String path, [Json? query]) async =>
      (await _dio.get<Json>('$adminRoot$path', queryParameters: query)).data!;

  Future<List<Json>> _getList(String path) async =>
      (await _dio.get<List<dynamic>>('$adminRoot$path')).data!.cast<Json>();

  /// 본인을 확인하고 관리 화면을 열 때마다 알린다.
  Future<void> visit() => _guard(() => _dio.post<void>('$adminRoot/visits'));

  Future<AdminMe> getMe() => _guard(() async => adminMeFromJson(await _getJson('/me')));

  Future<AdminPending> getPending() => _guard(() async => pendingFromJson(await _getJson('/pending')));

  Future<AdminSettings> getSettings() => _guard(() async => settingsFromJson(await _getJson('/settings')));

  /// 함께 보낸 것은 모두 바뀌거나 모두 그대로다.
  Future<AdminSettings> saveSettings(Map<String, String> values) => _guard(
    () async => settingsFromJson((await _dio.put<Json>('$adminRoot/settings', data: {'values': values})).data!),
  );

  /// 스토어에 나온 우리 앱의 주소. 등록하지 않았으면 null이다.
  Future<String?> getStoreUrl(AppPlatform platform) => _guard(() async {
    final status = (await _dio.get<Json>('/api/app/status')).data!;
    return (status[platform.code] as Json)['storeUrl'] as String?;
  });

  Future<List<AdminPopup>> getPopups() =>
      _guard(() async => [for (final popup in await _getList('/popup-notices')) popupFromJson(popup)]);

  Future<void> createPopup({required String title, required String body, required DateTime endsAt}) => _guard(
    () => _dio.post<void>(
      '$adminRoot/popup-notices',
      data: popupToJson(title: title, body: body, startsAt: DateTime.now(), endsAt: endsAt),
    ),
  );

  Future<void> takeDownPopup(AdminPopup popup) => _guard(
    () => _dio.put<void>(
      '$adminRoot/popup-notices/${popup.id}',
      data: popupToJson(
        title: popup.title,
        body: popup.body,
        url: popup.url,
        startsAt: popup.startsAt,
        endsAt: popup.endsAt,
        enabled: false,
      ),
    ),
  );

  /// 오늘 틀린 기록을 지웠으면 true, 지울 기록이 없었으면 false다.
  Future<bool> unlockLogin(String studentId) => _guard(
    () async =>
        (await _dio.post<Json>('$adminRoot/login-unlock', data: {'studentId': studentId})).data!['unlocked'] as bool,
  );

  Future<MemberCounts> getMemberCounts() => _guard(() async => memberCountsFromJson(await _getJson('/members/counts')));

  /// 학번과 이름이 서버의 접속 로그에 남지 않게 검색어를 본문으로 보낸다.
  Future<Paged<MemberSummary>> searchMembers(String query, int page, MemberFilter filter) => _guard(
    () async => pagedFromJson(
      (await _dio.post<Json>(
        '$adminRoot/members/search',
        data: {'query': query, 'suspendedOnly': filter == MemberFilter.suspended, 'seen': filter.seen, 'page': page},
      )).data!,
      memberSummaryFromJson,
    ),
  );

  Future<MemberDetail> getMember(String id) => _guard(() async => memberFromJson(await _getJson('/members/$id')));

  Future<Paged<MemberActivity>> getMemberActivities(String id, int page) => _guard(
    () async => pagedFromJson(await _getJson('/members/$id/activities', {'page': page}), memberActivityFromJson),
  );

  /// [days]가 null이면 기한이 없다.
  Future<void> suspendMember(String id, SuspensionScope scope, int? days, String reason) => _guard(
    () => _dio.post<void>(
      '$adminRoot/members/$id/suspensions',
      data: {'scope': scope.code, 'days': days, 'reason': reason},
    ),
  );

  Future<void> deleteMemberPhoto(String id) => _guard(() => _dio.delete<void>('$adminRoot/members/$id/photo'));

  Future<void> liftSuspension(int id) => _guard(() => _dio.post<void>('$adminRoot/members/suspensions/$id/lift'));

  Future<Paged<AdminInquiry>> getInquiries(InquiryState state, int page) => _guard(
    () async => pagedFromJson(
      await _getJson('/inquiries', {'status': state.code, 'page': page, 'size': _pageSize}),
      inquiryFromJson,
    ),
  );

  Future<AdminInquiry> getInquiry(String id) => _guard(() async => inquiryFromJson(await _getJson('/inquiries/$id')));

  Future<void> changeInquiry(AdminInquiry inquiry, InquiryState state) => _guard(
    () => _dio.put<void>(
      '$adminRoot/inquiries/${inquiry.id}/status',
      data: {'status': state.code, 'version': inquiry.version},
    ),
  );

  Future<void> answerInquiry(AdminInquiry inquiry, String answer) => _guard(
    () => _dio.put<void>(
      '$adminRoot/inquiries/${inquiry.id}/answer',
      data: {'answer': answer, 'version': inquiry.version},
    ),
  );

  Future<Paged<SupportRoom>> getSupportRooms(int page, {required bool isUnread}) => _guard(
    () async => pagedFromJson(await _getJson('/support', {'unread': isUnread, 'page': page}), supportRoomFromJson),
  );

  /// 아직 메시지를 보낸 적이 없는 학생도 준다.
  Future<SupportRoom> getSupportRoom(String memberId) =>
      _guard(() async => supportRoomFromJson(await _getJson('/support/$memberId')));

  /// [beforeSeq]보다 앞의 메시지. 없으면 가장 최근 것부터다.
  Future<SupportPage> getSupportMessages(String memberId, {int? beforeSeq}) => _guard(
    () async => supportPageFromJson(memberId, await _getJson('/support/$memberId/messages', {'beforeSeq': ?beforeSeq})),
  );

  /// 같은 [clientMessageId]로 다시 보내면 한 번만 남는다.
  Future<void> sendSupport(String memberId, String clientMessageId, String content) => _guard(
    () => _dio.post<void>(
      '$adminRoot/support/$memberId/messages',
      data: {'clientMessageId': clientMessageId, 'content': content},
    ),
  );

  Future<void> readSupport(String memberId, int seq) =>
      _guard(() => _dio.put<void>('$adminRoot/support/$memberId/read', data: {'seq': seq}));

  Future<List<ClubApplication>> getClubApplications() => _guard(
    () async => [for (final application in await _getList('/club-applications')) clubApplicationFromJson(application)],
  );

  Future<void> approveClub(String id, String gradeCode) =>
      _handle('/club-applications/$id/status', {'status': 'APPROVED', 'grade': gradeCode});

  Future<void> rejectClub(String id, String reason) =>
      _handle('/club-applications/$id/status', {'status': 'REJECTED', 'rejectReason': reason});

  Future<Paged<ShowcaseApplication>> getShowcases(int page) => _guard(
    () async => pagedFromJson(await _getJson('/showcases', {'page': page, 'size': _pageSize}), showcaseFromJson),
  );

  /// [reason]이 있으면 돌려보내고, 없으면 공개한다.
  Future<void> handleShowcase(ShowcaseApplication application, {String? reason}) => _handle(
    '/showcases/${application.id}/status',
    {'status': reason == null ? 'APPROVED' : 'REJECTED', 'rejectReason': reason, 'version': application.version},
  );

  Future<Paged<StudentNewsApplication>> getStudentNews(int page) => _guard(
    () async => pagedFromJson(
      await _getJson('/student-news', {'page': page, 'size': _pageSize}),
      studentNewsApplicationFromJson,
    ),
  );

  /// [reason]이 있으면 돌려보내고, 없으면 승인한다.
  Future<void> handleStudentNews(StudentNewsApplication application, {String? reason}) => _handle(
    '/student-news/${application.id}/status',
    {'action': reason == null ? 'APPROVE' : 'REJECT', 'reason': reason, 'version': application.version},
  );

  Future<void> _handle(String path, Json data) => _guard(() => _dio.put<void>('$adminRoot$path', data: data));

  Future<Paged<AdminReport>> getReports(ReportKind kind, int page, {required bool isHandled}) => _guard(() async {
    final (path, query) = switch (kind) {
      ReportKind.community => ('community', {'open': !isHandled}),
      ReportKind.chat => ('chat', {'open': !isHandled}),
      ReportKind.feed => ('feed', {'open': !isHandled}),
      ReportKind.courseReview => ('course-reviews', {'hidden': isHandled}),
      ReportKind.exam => ('exams', {'removed': isHandled}),
      ReportKind.profile => ('profiles', {'open': !isHandled}),
      ReportKind.answer => ('answers', {'open': !isHandled}),
      ReportKind.quiz => ('quizzes', {'open': !isHandled}),
    };
    return pagedFromJson(
      await _getJson('/reports/$path', {...query, 'page': page}),
      (json) => reportFromJson(kind, json, isHandled: isHandled),
    );
  });

  /// [reason]은 퀴즈를 숨기거나 방을 닫을 때만 적는다.
  Future<void> handleReport(AdminReport report, ReportAction action, {String? reason}) => _guard(
    () => _dio.put<void>(
      report.handlePath,
      data: report.kind == ReportKind.answer
          ? {
              'status': switch (action) {
                ReportAction.hide => 'RESOLVED',
                ReportAction.dismiss => 'DISMISSED',
                ReportAction.restore => 'OPEN',
              },
            }
          // 족보는 다시 보이기가 문제없음이다
          : {
              'action': report.kind == ReportKind.exam && action == ReportAction.dismiss
                  ? 'RESTORE'
                  : action.name.toUpperCase(),
              'reason': ?reason,
            },
    ),
  );

  /// 신고된 메시지의 앞뒤 대화. 부를 때마다 관리 기록에 남는다.
  Future<({List<NearbyMessage> before, List<NearbyMessage> after})> getNearby(String messageId) =>
      _guard(() async => nearbyFromJson(await _getJson('/reports/chat/$messageId/context')));

  Future<Uint8List> getFile(String path) => _guard(() => getBytes(_dio, path));
}
