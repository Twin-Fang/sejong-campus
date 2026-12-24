/// 학술정보원 열람실 하나의 지금 자리 수.
class ReadingRoom {
  const ReadingRoom({required this.id, required this.name, required this.total, required this.free});

  final int id;
  final String name;
  final int total;
  final int free;
}

/// 좌석은 가로 35, 세로 36이고 x와 y는 왼쪽 위 모서리다.
typedef RoomSeat = ({int number, double x, double y, bool free});

/// 열람실의 좌석 배치도.
class ReadingRoomMap {
  const ReadingRoomMap({required this.name, required this.width, required this.height, required this.seats});

  final String name;
  final double width;
  final double height;
  final List<RoomSeat> seats;
}

/// 지금 쓰는 좌석. time은 학교가 적은 사용시간(14:00~20:00)이다.
typedef UsedSeat = ({String room, int number, String time, int extensions});

/// 쓰는 좌석이 없으면 seat가, 제재가 없으면 penalty가 null이다.
typedef MySeat = ({UsedSeat? seat, String? penalty});
