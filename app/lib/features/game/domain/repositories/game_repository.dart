import '../entities/game.dart';

abstract interface class GameRepository {
  /// 잠시 쉬는 게임.
  Future<Set<GameType>> getResting();

  /// 고를 음식. [cafeteria]면 식당마다 묶은 오늘의 교내 식당 메뉴다.
  Future<List<FoodGroup>> getFoods({required bool cafeteria});

  /// 만든 방의 id를 준다. [nickname]은 방에서 쓸 이름이다.
  Future<String> create({
    required String name,
    required String nickname,
    required GameType game,
    required GameSetup setup,
  });

  /// 네 글자 코드로 방의 id를 찾는다.
  Future<String> findByCode(String code);

  /// [isMember]가 거짓이면 로그인하지 않고 구경하는 방이다.
  Future<GameRoom> getRoom(String id, {required bool isMember});

  /// 방이 바뀌었는지만 가볍게 묻는다. [watcherId]는 구경하는 화면만 보낸다.
  Future<GamePulse> getPulse(String id, {String? watcherId});

  Future<void> join(String id, String nickname);

  Future<void> leave(String id);

  Future<void> changeSetup(String id, GameType game, GameSetup setup);

  /// [spinCount]는 화면에 보이던 돌린 횟수다. 그사이 이미 돌렸으면 돌리지 않고 지금 방을 준다.
  Future<GameRoom> spin(String id, int spinCount);

  /// 채팅방에 방을, [number]가 있으면 그 번째 결과를 남긴다. 다시 보낼 때는 [messageId]가 같아야 두 번 남지 않는다.
  Future<void> share(String id, {required String chatRoomId, required String messageId, int? number});

  /// [reason]은 커뮤니티 신고와 같은 까닭의 값이다.
  Future<void> report(String id, String reason);
}
