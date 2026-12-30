import '../../../auth/domain/entities/avatar.dart';
import '../../domain/entities/study_timer.dart';

DateTime _time(Object? text) => DateTime.parse(text! as String);

/// "2026-12-31". 날짜끼리 견줄 수 있게 모두 UTC 자정으로 둔다.
DateTime _date(Object? text) => DateTime.parse('${text! as String}T00:00:00Z');

List<Map<String, dynamic>> _rows(Object? json) => (json! as List).cast<Map<String, dynamic>>();

StudyStatus studyStatusFromJson(Map<String, dynamic> json) {
  final left = json['left'] as Map<String, dynamic>?;
  final running = json['running'] as Map<String, dynamic>?;
  return (
    now: _time(json['now']),
    running: running == null
        ? null
        : (id: running['id'] as String, startedAt: _time(running['startedAt']), limitAt: _time(running['limitAt'])),
    todaySeconds: json['todaySeconds'] as int,
    today: _date(json['today']),
    left: left == null ? null : (endedAt: _time(left['endedAt']), seconds: left['seconds'] as int),
  );
}

StudySession studySessionFromJson(Map<String, dynamic> json) => (
  id: json['id'] as String,
  startedAt: _time(json['startedAt']),
  endedAt: json['endedAt'] == null ? null : _time(json['endedAt']),
  seconds: json['seconds'] as int,
  hasLeft: json['endReason'] == 'LEFT',
);

StudyRecords studyRecordsFromJson(Map<String, dynamic> json) => (
  days: {for (final row in _rows(json['days'])) _date(row['date']): row['seconds'] as int},
  sessions: [for (final row in _rows(json['sessions'])) studySessionFromJson(row)],
);

StudyRankEntry _entry(Map<String, dynamic> json) => (
  rank: json['rank'] as int,
  name: json['name'] as String,
  admissionYear: json['admissionYear'] as String? ?? '',
  major: json['major'] as String?,
  face: faceOf(json['avatar'], json['photoUrl']),
  isMine: json['mine'] as bool,
  seconds: json['seconds'] as int,
);

StudyRanking studyRankingFromJson(Map<String, dynamic> json) {
  final me = json['me'] as Map<String, dynamic>?;
  return (
    isJoined: json['joined'] as bool,
    isExcluded: json['excluded'] as bool,
    myMajor: json['myMajor'] as String?,
    myGrade: json['myGrade'] as String?,
    entries: [for (final row in _rows(json['entries'])) _entry(row)],
    me: me == null ? null : _entry(me),
  );
}

StudyGroupEntry _group(Map<String, dynamic> json) => (
  rank: json['rank'] as int?,
  name: json['name'] as String,
  averageSeconds: json['averageSeconds'] as int,
  studentCount: json['studentCount'] as int,
  isMine: json['mine'] as bool,
);

StudyGroupRanking studyGroupRankingFromJson(Map<String, dynamic> json) {
  final mine = json['mine'] as Map<String, dynamic>?;
  return (
    requiredCount: json['requiredCount'] as int,
    entries: [for (final row in _rows(json['entries'])) _group(row)],
    mine: mine == null ? null : _group(mine),
  );
}
