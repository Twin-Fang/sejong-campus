import '../entities/reading_room.dart';

/// 학술정보원 열람실. 실패하면 AppException을 던진다. [getMySeat]의 까닭이 SCHOOL_LOGIN_REQUIRED면 학교 접속을 다시 잇는다.
abstract interface class ReadingRoomRepository {
  Future<List<ReadingRoom>> getRooms();

  Future<ReadingRoomMap> getMap(int id);

  Future<MySeat> getMySeat();
}
