import '../../../auth/domain/entities/avatar.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_office.dart';
import 'club_event_form_model.dart';
import 'club_model.dart';

final _decisions = {for (final decision in RecruitDecision.values) decision.code: decision};

ClubRosterEntry _entryFromJson(Map<String, dynamic> json) => (
  id: json['id'] as String,
  studentId: json['studentId'] as String,
  name: json['name'] as String,
  track: json['track'] as String?,
  department: json['department'] as String?,
  edited: json['edited'] as bool,
  grade: gradeFromJson(json['grade']),
  confirmed: json['confirmed'] as bool,
  enrollmentStatus: json['enrollmentStatus'] as String?,
  correction: json['correction'] as String?,
  phone: json['phone'] as String?,
);

/// 서버의 ClubRosterResponse.
ClubRoster clubRosterFromJson(Map<String, dynamic> json) {
  final summary = json['summary'] as Map<String, dynamic>;
  List<ClubRosterEntry> entries(String key) => [
    for (final row in json[key] as List) _entryFromJson(row as Map<String, dynamic>),
  ];
  return (
    unconfirmed: summary['unconfirmed'] as int,
    corrections: summary['corrections'] as int,
    entries: entries('entries'),
    excluded: entries('excluded'),
    askedOn: dateFromJson(json['askedOn']),
  );
}

/// 서버의 MyClubRosterResponse.
MyClubRoster myClubRosterFromJson(Map<String, dynamic> json) => (
  clubName: json['clubName'] as String,
  studentId: json['studentId'] as String,
  name: json['name'] as String,
  track: json['track'] as String?,
  department: json['department'] as String?,
  enrollmentStatus: json['enrollmentStatus'] as String?,
  confirmed: json['confirmed'] as bool,
  correction: json['correction'] as String?,
  phone: json['phone'] as String?,
  suggestedPhone: json['suggestedPhone'] as String?,
);

List<DateTime> _times(Object? value) => [for (final it in value as List? ?? const []) DateTime.parse(it as String)];

/// 서버의 InterviewStateResponse.
InterviewState _interviewStateFromJson(Object? value) {
  final json = value as Map<String, dynamic>? ?? const {};
  return (
    available: json['available'] == null ? null : _times(json['available']),
    note: json['note'] as String?,
    at: dateFromJson(json['at']),
    sent: json['sent'] as bool? ?? false,
    changeReason: json['changeReason'] as String?,
    changeKept: json['changeKept'] as bool? ?? false,
  );
}

/// 서버의 RecruitInterviewResponse.
RecruitInterview? _interviewFromJson(Object? value) {
  if (value == null) return null;
  final json = value as Map<String, dynamic>;
  return (
    draft: (
      windows: [
        for (final it in (json['windows'] as List).cast<Map<String, dynamic>>())
          (day: dateFromJson(it['day'])!, startsTime: it['startsTime'] as String, endsTime: it['endsTime'] as String),
      ],
      minutes: json['minutes'] as int,
      capacity: json['capacity'] as int,
      place: json['place'] as String,
      answerUntil: dateFromJson(json['answerUntil'])!,
    ),
    answerOpen: json['answerOpen'] as bool,
    slots: _times(json['slots']),
  );
}

/// 서버의 RecruitInterviewRequest.
Map<String, dynamic> interviewJson(InterviewDraft draft) => {
  'windows': [
    for (final it in draft.windows)
      {'day': it.day.toIso8601String().substring(0, 10), 'startsTime': it.startsTime, 'endsTime': it.endsTime},
  ],
  'minutes': draft.minutes,
  'capacity': draft.capacity,
  'place': draft.place,
  'answerUntil': draft.answerUntil.toUtc().toIso8601String(),
};

/// 서버의 RecruitApplicationResponse.
RecruitApplication recruitApplicationFromJson(Map<String, dynamic> json) => (
  id: json['id'] as String,
  studentId: json['studentId'] as String,
  name: json['name'] as String,
  major: json['major'] as String?,
  grade: json['grade'] as String?,
  avatar: faceOf(json['avatar'], json['photoUrl']),
  submittedAt: DateTime.parse(json['submittedAt'] as String),
  decision: _decisions[json['decision']],
  memo: json['memo'] as String? ?? '',
  resultSentAt: dateFromJson(json['resultSentAt']),
  answers: [
    for (final row in (json['answers'] as List? ?? const []).cast<Map<String, dynamic>>())
      (
        question: questionFromJson(row['question'] as Map<String, dynamic>),
        values: (row['values'] as List).cast<String>(),
      ),
  ],
  documentPassed: json['documentPassed'] as bool? ?? false,
  withdrawn: json['withdrawn'] as bool? ?? false,
  interview: _interviewStateFromJson(json['interview']),
);

/// 서버의 RecruitApplicationsResponse.
RecruitApplications recruitApplicationsFromJson(Map<String, dynamic> json) {
  final summary = json['summary'] as Map<String, dynamic>;
  return (
    postId: json['postId'] as String,
    title: json['title'] as String,
    period: RecruitPeriod(
      startsOn: dateFromJson(json['startsOn'])!,
      startsTime: json['startsTime'] as String?,
      endsOn: dateFromJson(json['endsOn']),
      endsTime: json['endsTime'] as String?,
    ),
    total: summary['total'] as int,
    undecided: summary['undecided'] as int,
    readyAccepted: summary['readyAccepted'] as int,
    readyRejected: summary['readyRejected'] as int,
    sent: summary['sent'] as int,
    applications: [
      for (final row in json['applications'] as List) recruitApplicationFromJson(row as Map<String, dynamic>),
    ],
    process: processFromJson(json['process']),
    interview: _interviewFromJson(json['interview']),
  );
}

/// 서버의 RecruitFormResponse.
RecruitForm recruitFormFromJson(Map<String, dynamic> json) {
  final applicant = json['applicant'] as Map<String, dynamic>;
  final application = json['application'] as Map<String, dynamic>?;
  return (
    clubName: json['clubName'] as String,
    title: json['title'] as String,
    recruit: recruitFromJson(json['recruitStatus'], json),
    questions: [for (final row in json['questions'] as List) questionFromJson(row as Map<String, dynamic>)],
    applicant: (
      studentId: applicant['studentId'] as String,
      name: applicant['name'] as String,
      major: applicant['major'] as String?,
      grade: applicant['grade'] as String?,
    ),
    joined: json['joined'] as bool,
    canApply: json['canApply'] as bool,
    application: application == null
        ? null
        : (
            answers: answersFromJson(application['answers']),
            submittedAt: DateTime.parse(application['submittedAt'] as String),
            result: _decisions[application['result']],
            canEdit: application['canEdit'] as bool,
            canCancel: application['canCancel'] as bool,
            documentPassed: application['documentPassed'] as bool? ?? false,
            withdrawn: application['withdrawn'] as bool? ?? false,
            canWithdraw: application['canWithdraw'] as bool? ?? false,
            message: application['message'] as String?,
            interview: _interviewStateFromJson(application['interview']),
            schedule: _interviewFromJson(application['schedule']),
          ),
    process: processFromJson(json['process']),
  );
}

/// 서버의 ClubInviteResponse.
ClubInvite clubInviteFromJson(Map<String, dynamic> json) => (
  path: json['path'] as String?,
  isAccepting: json['closedBy'] == null,
  isEnded: json['closedBy'] == 'RECRUIT_END',
  changesAt: dateFromJson(json['changesAt']),
);

/// 서버의 ClubJoinRequestsResponse.
ClubJoinRequests clubJoinRequestsFromJson(Map<String, dynamic> json) => (
  isAccepting: json['accepting'] as bool,
  rejectReason: json['rejectReason'] as String,
  requests: [
    for (final row in (json['requests'] as List).cast<Map<String, dynamic>>())
      (
        id: row['id'] as String,
        studentId: row['studentId'] as String,
        name: row['name'] as String,
        major: row['major'] as String?,
        requestedAt: DateTime.parse(row['requestedAt'] as String),
      ),
  ],
);

/// 서버의 MyRecruitResponse.
MyRecruit myRecruitFromJson(Map<String, dynamic> json) => (
  clubId: json['clubId'] as String,
  clubName: json['clubName'] as String,
  postId: json['postId'] as String,
  title: json['title'] as String,
  isClosed: recruitStatusFromJson(json['recruitStatus']) == RecruitStatus.closed,
  endsOn: dateFromJson(json['endsOn']),
  endsTime: json['endsTime'] as String?,
  submittedAt: DateTime.parse(json['submittedAt'] as String),
  result: _decisions[json['result']],
  documentPassed: json['documentPassed'] as bool? ?? false,
  withdrawn: json['withdrawn'] as bool? ?? false,
  answerNeeded: json['answerNeeded'] as bool? ?? false,
  interviewAt: dateFromJson(json['interviewAt']),
);
