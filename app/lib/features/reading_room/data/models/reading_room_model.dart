import '../../domain/entities/reading_room.dart';

ReadingRoom readingRoomFromJson(Map<String, dynamic> json) => ReadingRoom(
  id: json['id'] as int,
  name: json['name'] as String,
  total: json['total'] as int,
  free: json['free'] as int,
);

ReadingRoomMap readingRoomMapFromJson(Map<String, dynamic> json) => ReadingRoomMap(
  name: json['name'] as String,
  width: (json['width'] as num).toDouble(),
  height: (json['height'] as num).toDouble(),
  seats: [
    for (final seat in (json['seats'] as List<dynamic>).cast<Map<String, dynamic>>())
      (
        number: seat['number'] as int,
        x: (seat['x'] as num).toDouble(),
        y: (seat['y'] as num).toDouble(),
        free: seat['free'] as bool,
      ),
  ],
);

MySeat mySeatFromJson(Map<String, dynamic> json) {
  final seat = json['seat'] as Map<String, dynamic>?;
  return (
    seat: seat == null
        ? null
        : (
            room: seat['room'] as String,
            number: seat['number'] as int,
            time: seat['time'] as String,
            extensions: seat['extensions'] as int,
          ),
    penalty: json['penalty'] as String?,
  );
}
