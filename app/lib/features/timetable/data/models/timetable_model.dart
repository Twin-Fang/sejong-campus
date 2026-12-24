import '../../domain/entities/timetable.dart';
import '../../domain/entities/wizard.dart';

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
  // 앱을 먼저 배포하면 서버가 아직 주지 않는다
  main: json['main'] as bool? ?? false,
);

/// 서버의 TimetablesResponse.
Timetables timetablesFromJson(Map<String, dynamic> json) => (
  terms: _list(json['terms'], _term),
  timetables: _list(json['timetables'], timetableFromJson),
  attending: switch (json['attending']) {
    final Map<String, dynamic> row => (name: row['name'] as String, until: DateTime.parse(row['until'] as String)),
    _ => null,
  },
);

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

WizardCourse _wizardCourse(Map<String, dynamic> json) => (
  courseNumber: json['courseNumber'] as String,
  name: json['name'] as String,
  credits: json['credits'] as num,
  reason: json['reason'] as String,
);

List<String> _strings(Object? rows) => (rows as List<dynamic>).cast<String>();

/// 서버의 WizardCondition.
Map<String, dynamic> wizardConditionToJson(WizardCondition condition) => {
  'freeDays': condition.freeDays,
  'startAfter': condition.startAfter,
  'endBefore': condition.endBefore,
  'blocks': [
    for (final block in condition.blocks) {'day': block.day, 'start': block.start, 'end': block.end},
  ],
  'minCredits': condition.minCredits,
  'maxCredits': condition.maxCredits,
  'excludeOnline': condition.excludeOnline,
  'avoidBackToBack': condition.avoidBackToBack,
  'excludeInstructors': condition.excludeInstructors,
};

WizardCondition _wizardCondition(Map<String, dynamic> json) => WizardCondition(
  freeDays: _strings(json['freeDays']),
  startAfter: json['startAfter'] as String?,
  endBefore: json['endBefore'] as String?,
  blocks: _list(
    json['blocks'],
    (row) => (day: row['day'] as String?, start: row['start'] as String, end: row['end'] as String),
  ),
  minCredits: json['minCredits'] as int,
  maxCredits: json['maxCredits'] as int,
  excludeOnline: json['excludeOnline'] as bool,
  avoidBackToBack: json['avoidBackToBack'] as bool,
  excludeInstructors: _strings(json['excludeInstructors']),
);

/// 서버의 WizardResponse.
WizardStart wizardStartFromJson(Map<String, dynamic> json) => (
  grade: json['grade'] as int,
  known: json['known'] as bool,
  verified: json['verified'] as bool,
  scheduled: json['scheduled'] as bool,
  price: json['price'] as int,
  required: _list(json['required'], _wizardCourse),
  suggested: _list(json['suggested'], _wizardCourse),
);

/// 서버의 WizardConditionResponse.
WizardWish wizardWishFromJson(Map<String, dynamic> json) => (
  condition: _wizardCondition(json['condition'] as Map<String, dynamic>),
  add: _list(json['add'], _wizardCourse),
  remove: _strings(json['remove']),
  unsupported: _strings(json['unsupported']),
);

/// 서버의 WizardPlansResponse.
WizardPlans wizardPlansFromJson(Map<String, dynamic> json) => (
  plans: _list(
    json['plans'],
    (row) => (
      lectures: _list(row['lectures'], _lecture),
      credits: row['credits'] as num,
      title: row['title'] as String,
      description: row['description'] as String,
      firstClass: row['firstClass'] as String?,
      rating: row['rating'] as num?,
    ),
  ),
  problems: _strings(json['problems']),
);
