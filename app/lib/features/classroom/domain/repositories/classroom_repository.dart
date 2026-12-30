import 'dart:typed_data';

import '../entities/classroom.dart';

/// 학교의 강의실 예약. 실패하면 AppException을 던진다. 까닭이 SCHOOL_LOGIN_REQUIRED면 [connectSchool]로 이은 뒤 다시 부른다.
abstract interface class ClassroomRepository {
  Future<void> connectSchool(String password);

  Future<List<Classroom>> findFree(ClassroomSlot slot);

  Future<List<Reservation>> getReservations();

  /// 예약으로 채운 사용허가서 PDF. 확정된 예약만 된다.
  Future<Uint8List> getPermit(String number);

  /// 학교에 진짜 예약을 넣는다. 온라인으로 취소할 수 없으므로 실패해도 다시 부르지 않는다.
  Future<Reservation> reserve(Classroom room, ClassroomSlot slot, ReservationForm form);
}
