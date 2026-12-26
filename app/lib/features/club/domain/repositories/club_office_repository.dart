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

  /// 초대 링크에서 웹 주소 뒤에 붙는 것. 꺼져 있으면 null이다.
  Future<String?> getInvitePath(String clubId);

  /// 켜거나 새로 만든다. 전에 있던 링크는 못 쓰게 된다.
  Future<void> createInvite(String clubId);

  Future<void> deleteInvite(String clubId);

  Future<ClubInvitation> getInvitation(String code);

  /// 부원이 된 동아리의 id를 돌려준다.
  Future<String> join(String code);

  Future<RecruitApplications> getApplications(String clubId, String postId);

  Future<RecruitApplication> getApplication(String clubId, String postId, String id);

  Future<Uint8List> downloadApplications(String clubId, String postId);

  /// null이면 정한 것을 되돌린다.
  Future<void> decide(String clubId, String postId, String id, RecruitDecision? decision);

  Future<void> changeMemo(String clubId, String postId, String id, String memo);

  /// 정한 사람에게 결과를 보낸다. 이번에 보낸 수를 돌려준다.
  Future<({int accepted, int rejected})> sendResults(String clubId, String postId);

  Future<RecruitForm> getForm(String clubId, String postId);

  /// [edits]면 낸 지원서를 고친다.
  Future<void> sendForm(String clubId, String postId, Map<String, List<String>> answers, {required bool edits});

  Future<void> cancelForm(String clubId, String postId);

  Future<List<MyRecruit>> getMyRecruits();
}
