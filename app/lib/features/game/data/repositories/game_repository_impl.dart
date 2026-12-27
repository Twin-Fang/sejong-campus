import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/game.dart';
import '../../domain/repositories/game_repository.dart';
import '../datasources/game_remote_data_source.dart';
import '../models/game_models.dart';

class GameRepositoryImpl implements GameRepository {
  const GameRepositoryImpl(this._remote);

  final GameRemoteDataSource _remote;

  @override
  Future<Set<GameType>> getResting() => guardRequest(
    () async => {
      for (final row in await _remote.getList(''))
        if (row['enabled'] == false) ?GameType.of(row['game']),
    },
  );

  @override
  Future<List<FoodGroup>> getFoods({required bool cafeteria}) => guardRequest(
    () async => cafeteria
        ? cafeteriaGroupsFromJson(await _remote.getList('/cafeteria-menus'))
        : foodGroupsFromJson(await _remote.get('/foods')),
  );

  @override
  Future<String> create({
    required String name,
    required String nickname,
    required GameType game,
    required GameSetup setup,
  }) => guardRequest(
    () async =>
        (await _remote.post('/rooms', {
              'name': name,
              'nickname': nickname,
              'game': game.code,
              'setup': setupToJson(setup),
            }))['id']
            as String,
  );

  @override
  Future<String> findByCode(String code) =>
      guardRequest(() async => (await _remote.get('/room-codes/${Uri.encodeComponent(code)}'))['id'] as String);

  @override
  Future<GameRoom> getRoom(String id, {required bool isMember}) =>
      guardRequest(() async => gameRoomFromJson(await _remote.get('${_room(id)}${isMember ? '' : '/watch'}')));

  @override
  Future<GamePulse> getPulse(String id, {String? watcherId}) =>
      guardRequest(() async => pulseFromJson(await _remote.get('${_room(id)}/pulse', {'watcherId': ?watcherId})));

  @override
  Future<void> join(String id, String nickname) =>
      guardRequest(() => _remote.send('PUT', '${_room(id)}/participation', {'nickname': nickname}));

  @override
  Future<void> leave(String id) => guardRequest(() => _remote.send('DELETE', '${_room(id)}/participation'));

  @override
  Future<void> changeSetup(String id, GameType game, GameSetup setup) =>
      guardRequest(() => _remote.send('PUT', '${_room(id)}/setup', {'game': game.code, 'setup': setupToJson(setup)}));

  @override
  Future<GameRoom> spin(String id, int spinCount) =>
      guardRequest(() async => gameRoomFromJson(await _remote.post('${_room(id)}/spins', {'spinCount': spinCount})));

  @override
  Future<void> share(String id, {required String chatRoomId, required String messageId, int? number}) => guardRequest(
    () => _remote.send('POST', '${_room(id)}/shares', {
      'chatRoomId': chatRoomId,
      'clientMessageId': messageId,
      'number': ?number,
    }),
  );

  @override
  Future<void> report(String id, String reason) =>
      guardRequest(() => _remote.send('POST', '${_room(id)}/reports', {'reason': reason, 'detail': ''}));

  // 방의 id는 주소에서 올 수 있다
  String _room(String id) => '/rooms/${Uri.encodeComponent(id)}';
}
