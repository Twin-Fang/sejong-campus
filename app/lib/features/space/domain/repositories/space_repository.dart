import '../entities/space.dart';

/// 학술정보원의 스터디룸과 S-Lounge 예약. 실패하면 AppException을 던진다.
/// 내 예약, 신청, 취소의 까닭이 SCHOOL_LOGIN_REQUIRED면 학교 접속을 다시 잇는다.
abstract interface class SpaceRepository {
  Future<List<SpaceDay>> getDays(SpaceKind kind);

  Future<List<SpaceRoom>> getRooms(SpaceKind kind, DateTime date);

  Future<MySpaces> getReservations();

  /// 학교에 진짜 예약을 넣는다. 두 번 예약될 수 있어 실패해도 다시 부르지 않는다.
  Future<SpaceReservation> reserve(SpaceSlot slot, List<Companion> companions);

  /// 학교의 예약을 진짜로 취소한다. 실패해도 다시 부르지 않는다.
  Future<void> cancel(String id);

  /// 이 기기에 남은, 전에 함께 쓴 사람. 기기를 같이 쓰는 학생끼리 섞이지 않게 [memberId]마다 둔다.
  Future<List<Companion>> getCompanions(String memberId);

  Future<void> saveCompanions(String memberId, List<Companion> companions);
}
