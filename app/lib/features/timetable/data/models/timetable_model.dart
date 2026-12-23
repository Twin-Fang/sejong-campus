import '../../domain/entities/timetable.dart';

List<T> _list<T>(Object? rows, T Function(Map<String, dynamic>) convert) => [
  for (final row in rows as List<dynamic>) convert(row as Map<String, dynamic>),
];

Term _term(Map<String, dynamic> json) =>
    (year: json['year'] as int, code: json['code'] as String, name: json['name'] as String);

Lecture _lecture(Map<String, dynamic> json) => (
  key: json['key'] as String,
  courseNumber: json['courseNumber'] as String,
  section: json['section'] as String,
  name: json['name'] as String,
  category: json['category'] as String,
  credits: json['credits'] as num,
  department: json['department'] as String,
  instructor: json['instructor'] as String,
  room: json['room'] as String,
  slots: _list(
    json['slots'],
    (slot) => (day: slot['day'] as String, start: slot['start'] as String, end: slot['end'] as String),
  ),
);

/// 서버의 TimetableResponse.
Timetable timetableFromJson(Map<String, dynamic> json) => (
  id: json['id'] as String,
  year: json['year'] as int,
  termCode: json['termCode'] as String,
  name: json['name'] as String,
  lectures: _list(json['lectures'], _lecture),
  missingCount: json['missingCount'] as int,
);

/// 서버의 TimetablesResponse.
Timetables timetablesFromJson(Map<String, dynamic> json) =>
    (terms: _list(json['terms'], _term), timetables: _list(json['timetables'], timetableFromJson));

/// 서버의 LectureSearchResponse.
LectureSearchResult lectureSearchFromJson(Map<String, dynamic> json) => (
  total: json['total'] as int,
  lectures: _list(json['lectures'], _lecture),
  reviews: _list(
    json['reviews'],
    (row) => (
      courseNumber: row['courseNumber'] as String,
      instructor: row['instructor'] as String,
      averageRating: row['averageRating'] as num,
      reviewCount: row['reviewCount'] as int,
    ),
  ),
);
