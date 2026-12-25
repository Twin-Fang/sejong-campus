import '../../domain/entities/cafeteria.dart';
import '../../domain/entities/graduate_school.dart';
import '../../domain/entities/professor.dart';

// 서버의 GraduateSchoolResponse, ProfessorResponse, CafeteriaResponse.

const _states = {'OPEN': RecruitmentState.open, 'NOT_YET': RecruitmentState.notYet, 'CLOSED': RecruitmentState.closed};

DateTime? _date(Object? value) => value == null ? null : DateTime.parse(value as String);

List<T> _rows<T>(Object? rows, T Function(Map<String, dynamic>) fromJson) => [
  for (final row in rows as List<dynamic>) fromJson(row as Map<String, dynamic>),
];

GraduateSchool graduateSchoolFromJson(Map<String, dynamic> json) => GraduateSchool(
  name: json['name'] as String,
  introduction: json['introduction'] as String?,
  departments: (json['departments'] as List<dynamic>).cast<String>(),
  introductionUrl: json['introductionUrl'] as String?,
  admissionUrl: json['admissionUrl'] as String?,
  recruitments: _rows(json['recruitments'], _recruitmentFromJson),
  checkedAt: _date(json['checkedAt']),
);

Recruitment _recruitmentFromJson(Map<String, dynamic> json) => Recruitment(
  name: json['name'] as String,
  state: _states[json['state']] ?? RecruitmentState.unknown,
  applyStart: _date(json['applyStart']),
  applyEnd: _date(json['applyEnd']),
  applyEndTime: json['applyEndTime'] as String?,
  examDate: _date(json['examDate']),
  resultDate: _date(json['resultDate']),
);

Professor professorFromJson(Map<String, dynamic> json) => Professor(
  id: json['id'] as String,
  name: json['name'] as String,
  position: json['position'] as String,
  departments: (json['departments'] as List<dynamic>).cast<String>(),
  major: json['major'] as String,
  researchField: json['researchField'] as String,
  office: json['office'] as String,
  homepageUrl: json['homepageUrl'] as String?,
  phdkimUrl: json['phdkimUrl'] as String?,
  sourceUrl: json['sourceUrl'] as String,
);

Cafeteria cafeteriaFromJson(Map<String, dynamic> json) => Cafeteria(
  name: json['name'] as String,
  building: json['building'] as String,
  floor: json['floor'] as String,
  semesterHours: json['semesterHours'] as String,
  vacationHours: json['vacationHours'] as String,
  menus: _rows(json['menus'], _menuFromJson),
);

CafeteriaMenu _menuFromJson(Map<String, dynamic> json) => CafeteriaMenu(
  date: _date(json['date']),
  meal: json['meal'] as String?,
  name: json['name'] as String,
  price: json['price'] as String,
);
