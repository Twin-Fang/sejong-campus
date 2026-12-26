import '../../../community/domain/entities/moderation.dart';
import '../../../event/domain/entities/event.dart';
import '../entities/official.dart';

/// 총학생회와 동아리 같은 단체의 공식 계정. 실패하면 AppException을 던진다.
abstract interface class OfficialRepository {
  /// 내가 맡은 계정. 멈춘 것도 온다.
  Future<List<OfficialAccount>> getMine();

  /// 멈췄거나 차단한 계정과 없는 계정은 모두 404다.
  Future<OfficialProfile> getProfile(String id);

  /// 로고를 바꾸지 않으면 [logoFileId]가 null이다.
  Future<void> update(String id, String introduction, String? logoFileId);

  /// 지금이나 앞으로 신청할 수 있는 행사.
  Future<List<EventSummary>> getEvents(String id);

  Future<void> setFollowing(String id, {required bool following});

  Future<void> setNotified(String id, {required bool notified});

  Future<void> report(String id, ReportReason reason);

  Future<void> block(String id);

  Future<List<OfficialOperator>> getOperators(String id);

  Future<OfficialCandidate> findCandidate(String id, String studentId);

  Future<void> addOperator(String id, String studentId);

  Future<void> removeOperator(String id, String memberId);

  /// 스스로 그만둔다. 대표는 먼저 넘겨야 한다.
  Future<void> resign(String id);

  Future<void> changeLeader(String id, String memberId);
}
