import '../../domain/entities/classic.dart';

const _states = {
  'NEW': BookState.fresh,
  'RETRY': BookState.retry,
  'RESERVED': BookState.reserved,
  'CERTIFIED': BookState.certified,
  'USED_UP': BookState.usedUp,
};

ClassicBook classicBookFromJson(Map<String, dynamic> json) => (
  code: json['code'] as String,
  title: json['title'] as String,
  author: json['author'] as String?,
  area: json['area'] as String,
  state: _states[json['state']]!,
  lastScore: json['lastScore'] as int?,
);

ClassicExam classicExamFromJson(Map<String, dynamic> json) => (
  id: json['id'] as String?,
  date: DateTime.parse(json['date'] as String),
  start: json['start'] as String,
  place: json['place'] as String,
  applied: json['applied'] as int,
  capacity: json['capacity'] as int,
);

ClassicReservation classicReservationFromJson(Map<String, dynamic> json) => (
  id: json['id'] as String?,
  title: json['title'] as String,
  date: DateTime.parse(json['date'] as String),
  start: json['start'] as String,
  end: json['end'] as String,
  place: json['place'] as String,
  cancelable: json['cancelable'] as bool,
);

ClassicProgress classicProgressFromJson(Map<String, dynamic> json) => (
  areas: [
    for (final area in (json['areas'] as List).cast<Map<String, dynamic>>())
      (name: area['name'] as String, required: area['required'] as int, certified: area['certified'] as int),
  ],
  reservations: [
    for (final row in json['reservations'] as List) classicReservationFromJson(row as Map<String, dynamic>),
  ],
);

Map<String, dynamic> classicRequestToJson(ClassicBook book, ClassicExam exam) => {
  'bookCode': book.code,
  'examId': exam.id,
  'date': exam.date.toIso8601String().substring(0, 10),
};
