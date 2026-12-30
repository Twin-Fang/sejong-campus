import 'dart:typed_data';

import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/classroom.dart';
import '../../domain/repositories/classroom_repository.dart';
import '../datasources/classroom_remote_data_source.dart';
import '../models/classroom_model.dart';

class ClassroomRepositoryImpl implements ClassroomRepository {
  const ClassroomRepositoryImpl(this._remote);

  final ClassroomRemoteDataSource _remote;

  @override
  Future<void> connectSchool(String password) => guardRequest(() => _remote.connectSchool(password));

  @override
  Future<List<Classroom>> findFree(ClassroomSlot slot) => guardRequest(
    () async => [
      for (final row in await _remote.findFree(slotToJson(slot))) classroomFromJson(row as Map<String, dynamic>),
    ],
  );

  @override
  Future<List<Reservation>> getReservations() => guardRequest(
    () async => [for (final row in await _remote.getReservations()) reservationFromJson(row as Map<String, dynamic>)],
  );

  @override
  Future<Uint8List> getPermit(String number) => guardRequest(() => _remote.getPermit(number));

  @override
  Future<Reservation> reserve(Classroom room, ClassroomSlot slot, ReservationForm form) =>
      guardRequest(() async => reservationFromJson(await _remote.reserve(applicationToJson(room, slot, form))));
}
