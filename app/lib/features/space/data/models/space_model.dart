import '../../domain/entities/space.dart';

String kindToJson(SpaceKind kind) => switch (kind) {
  SpaceKind.study => 'STUDY',
  SpaceKind.lounge => 'LOUNGE',
};

String dateToJson(DateTime date) => date.toIso8601String().substring(0, 10);

/// "10:00"의 10
int _hourOf(String time) => int.parse(time.substring(0, 2));

SpaceDay spaceDayFromJson(Map<String, dynamic> json) {
  final start = json['start'] as String?, end = json['end'] as String?;
  return (
    date: DateTime.parse(json['date'] as String),
    state: switch (json['state']) {
      'OPEN' => SpaceDayState.open,
      'FREE_USE' => SpaceDayState.freeUse,
      _ => SpaceDayState.closed,
    },
    vacation: json['vacation'] as bool,
    opens: start == null ? null : _hourOf(start),
    closes: end == null ? null : _hourOf(end),
  );
}

SpaceRoom spaceRoomFromJson(Map<String, dynamic> json) => (
  id: json['id'] as String,
  name: json['name'] as String,
  minPeople: json['minPeople'] as int,
  maxPeople: json['maxPeople'] as int,
  free: {for (final time in json['free'] as List<dynamic>) _hourOf(time as String)},
  unread: json['unread'] as bool,
);

SpaceReservation spaceReservationFromJson(Map<String, dynamic> json) => SpaceReservation(
  id: json['id'] as String?,
  kind: json['kind'] == 'LOUNGE' ? SpaceKind.lounge : SpaceKind.study,
  room: json['room'] as String,
  date: DateTime.parse(json['date'] as String),
  start: json['start'] as String,
  end: json['end'] as String,
  status: switch (json['status']) {
    'USED' => SpaceStatus.used,
    'CANCELED' => SpaceStatus.canceled,
    'NO_SHOW' => SpaceStatus.noShow,
    _ => SpaceStatus.reserved,
  },
  cancelable: json['cancelable'] as bool,
);

MySpaces mySpacesFromJson(Map<String, dynamic> json) => (
  reservations: [
    for (final row in json['reservations'] as List<dynamic>) spaceReservationFromJson(row as Map<String, dynamic>),
  ],
  incomplete: json['incomplete'] as bool,
);

Companion companionFromJson(Map<String, dynamic> json) =>
    (studentId: json['studentId'] as String, name: json['name'] as String);

Map<String, dynamic> companionToJson(Companion companion) => {'studentId': companion.studentId, 'name': companion.name};

Map<String, dynamic> spaceRequestToJson(SpaceSlot slot, List<Companion> companions) => {
  'kind': kindToJson(slot.kind),
  'roomId': slot.room.id,
  'date': dateToJson(slot.date),
  'start': '${'${slot.start}'.padLeft(2, '0')}:00',
  'hours': slot.hours,
  'companions': [for (final companion in companions) companionToJson(companion)],
};
