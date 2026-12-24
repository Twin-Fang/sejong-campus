import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/reading_room.dart';
import '../../domain/repositories/reading_room_repository.dart';
import '../datasources/reading_room_remote_data_source.dart';
import '../models/reading_room_model.dart';

class ReadingRoomRepositoryImpl implements ReadingRoomRepository {
  const ReadingRoomRepositoryImpl(this._remote);

  final ReadingRoomRemoteDataSource _remote;

  @override
  Future<List<ReadingRoom>> getRooms() => guardRequest(
    () async => [for (final row in await _remote.getRooms()) readingRoomFromJson(row as Map<String, dynamic>)],
  );

  @override
  Future<ReadingRoomMap> getMap(int id) => guardRequest(() async => readingRoomMapFromJson(await _remote.getMap(id)));

  @override
  Future<MySeat> getMySeat() => guardRequest(() async => mySeatFromJson(await _remote.getMySeat()));
}
