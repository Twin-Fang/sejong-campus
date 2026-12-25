import 'dart:convert';

import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/space.dart';
import '../../domain/repositories/space_repository.dart';
import '../datasources/companion_data_source.dart';
import '../datasources/space_remote_data_source.dart';
import '../models/space_model.dart';

class SpaceRepositoryImpl implements SpaceRepository {
  const SpaceRepositoryImpl(this._remote, this._companions);

  final SpaceRemoteDataSource _remote;
  final CompanionDataSource _companions;

  @override
  Future<List<SpaceDay>> getDays(SpaceKind kind) => guardRequest(
    () async => [
      for (final row in await _remote.getDays(kindToJson(kind))) spaceDayFromJson(row as Map<String, dynamic>),
    ],
  );

  @override
  Future<List<SpaceRoom>> getRooms(SpaceKind kind, DateTime date) => guardRequest(
    () async => [
      for (final row in await _remote.getRooms(kindToJson(kind), dateToJson(date)))
        spaceRoomFromJson(row as Map<String, dynamic>),
    ],
  );

  @override
  Future<MySpaces> getReservations() => guardRequest(() async => mySpacesFromJson(await _remote.getReservations()));

  @override
  Future<SpaceReservation> reserve(SpaceSlot slot, List<Companion> companions) =>
      guardRequest(() async => spaceReservationFromJson(await _remote.reserve(spaceRequestToJson(slot, companions))));

  @override
  Future<void> cancel(String id) => guardRequest(() => _remote.cancel(id));

  @override
  Future<List<Companion>> getCompanions(String memberId) async {
    final saved = await _companions.read(memberId);
    if (saved == null) return const [];
    return [for (final row in jsonDecode(saved) as List<dynamic>) companionFromJson(row as Map<String, dynamic>)];
  }

  @override
  Future<void> saveCompanions(String memberId, List<Companion> companions) =>
      _companions.write(memberId, jsonEncode([for (final companion in companions) companionToJson(companion)]));
}
