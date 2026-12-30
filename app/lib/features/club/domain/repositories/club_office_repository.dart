import 'dart:typed_data';

import '../entities/club.dart';
import '../entities/club_activity.dart';
import '../entities/club_office.dart';

/// 명부, 운영진, 초대 링크, 지원서의 약속. 실패하면 AppException을 던진다.
abstract interface class ClubOfficeRepository {
  Future<ClubRoster> getRoster(String clubId);

  Future<Uint8List> downloadRoster(String clubId);

  /// 확인하지 않은 부원에게 하루 한 번 알린다. 알린 사람 수를 돌려준다.
  Future<int> askRoster(String clubId);

  Future<void> editRoster(String clubId, String entryId, {required String track, required String department});

  /// 계열과 학과를 학교 정보로 되돌린다.
  Future<void> resetRoster(String clubId, String entryId);

  Future<void> resolveCorrection(String clubId, String entryId);

  Future<MyClubRoster> getMyRoster(String clubId);

  /// 확인한 뒤에 전화번호만 고칠 때도 부른다.
  Future<void> confirmRoster(String clubId, String phone);

  Future<void> requestCorrection(String clubId, String message);

  /// 회장으로 정하면 회장을 넘기는 것이다.
  Future<void> changeManager(String clubId, String rowId, ClubGrade grade);

  Future<void> removeManager(String clubId, String rowId);

  /// 스스로 운영진을 그만둔다.
  Future<void> resign(String clubId);

  Future<ClubInvite> getInvite(String clubId);

  /// 가입 신청 받기를 켜고 끈다. 링크는 그대로다.
  Future<void> changeAccepting(String clubId, {required bool accepting});

  Future<ClubJoinRequests> getJoinRequests(String clubId);

  /// 승인한 학생 수를 돌려준다. 그사이 취소한 신청은 빠진다.
  Future<int> approveJoin(String clubId, List<String> ids);

  /// [reason]을 비우면 기본 글을 보낸다. 거절한 학생 수를 돌려준다.
  Future<int> rejectJoin(String clubId, List<String> ids, String reason);

  /// 처음 만들거나 새로 만든다. 전에 있던 링크는 못 쓰게 된다.
  Future<void> createInvite(String clubId);

  Future<void> deleteInvite(String clubId);

  Future<ClubInvitation> getInvitation(String code);

  Future<ClubInvitation> requestJoin(String code);

  /// 링크 없이 보는 내 신청. 결과 알림에서 연다.
  Future<ClubInvitation> getMyJoin(String clubId);

  /// 거절된 뒤 링크 없이 다시 신청한다.
  Future<ClubInvitation> requestJoinAgain(String clubId);

  Future<void> cancelJoin(String clubId);

  Future<RecruitApplications> getApplications(String clubId, String postId);

  Future<RecruitApplication> getApplication(String clubId, String postId, String id);

  Future<Uint8List> downloadApplications(String clubId, String postId);

  /// null이면 정한 것을 되돌린다.
  Future<void> decide(String clubId, String postId, String id, RecruitDecision? decision);

  Future<void> changeMemo(String clubId, String postId, String id, String memo);

  /// 정한 사람에게 결과를 보낸다. [message]는 결과와 함께 보이는 말이다. 이번에 보낸 수를 돌려준다.
  Future<({int accepted, int rejected})> sendResults(String clubId, String postId, String message);

  /// 면접 시간을 열거나 고친다.
  Future<void> saveInterview(String clubId, String postId, InterviewDraft draft);

  /// 답하지 않은 학생에게 하루 한 번 다시 묻는다.
  Future<void> remindInterview(String clubId, String postId);

  /// 되는 시간에 맞춰 시간표를 짠다.
  Future<void> planInterview(String clubId, String postId);

  Future<void> confirmInterview(String clubId, String postId);

  /// 이미 알린 학생이면 바로 다시 알린다.
  Future<void> moveInterview(String clubId, String postId, String id, DateTime at);

  Future<void> keepInterview(String clubId, String postId, String id);

  Future<RecruitForm> getForm(String clubId, String postId);

  /// [edits]면 낸 지원서를 고친다.
  Future<void> sendForm(String clubId, String postId, Map<String, List<String>> answers, {required bool edits});

  Future<void> cancelForm(String clubId, String postId);

  /// 맞는 시간이 없으면 [slots]를 비우고 [note]에 언제가 괜찮은지 적는다.
  Future<void> answerInterview(String clubId, String postId, List<DateTime> slots, String? note);

  Future<void> askInterviewChange(String clubId, String postId, String reason);

  Future<void> withdrawForm(String clubId, String postId);

  Future<List<MyRecruit>> getMyRecruits();
}
