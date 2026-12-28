import '../../../auth/domain/entities/avatar.dart';
import '../../domain/entities/club_activity.dart';
import 'club_event_form_model.dart';
import 'club_model.dart';

const _taskTypes = {
  'GUIDE': ClubTaskType.guide,
  'ROSTER_CONFIRM': ClubTaskType.rosterConfirm,
  'EVENT_INVITATION': ClubTaskType.eventInvitation,
  'EVENT_ANSWER': ClubTaskType.eventAnswer,
  'POLL_ANSWER': ClubTaskType.pollAnswer,
};
final _eventStatuses = ClubEventStatus.values.asNameMap();

List<T> _list<T>(Object? rows, T Function(Map<String, dynamic> row) item) => [
  for (final row in rows as List? ?? const []) item(row as Map<String, dynamic>),
];

ClubName _nameFromJson(Map<String, dynamic> json) =>
    (name: json['name'] as String, avatar: faceOf(json['avatar'], json['photoUrl']));

/// 서버의 ClubNoticeResponse.
ClubNotice clubNoticeFromJson(Map<String, dynamic> json) {
  final read = json['readCount'] as int?, total = json['total'] as int?;
  return (
    id: json['id'] as String,
    title: json['title'] as String,
    content: json['content'] as String? ?? '',
    author: json['author'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
    edited: json['updatedAt'] != null,
    read: json['read'] as bool,
    counts: read == null || total == null ? null : (read: read, total: total),
    remindedOn: dateFromJson(json['remindedOn']),
    unread: json['unread'] == null ? null : _list(json['unread'], _nameFromJson),
  );
}

/// 서버의 ClubGuideResponse.
ClubGuide clubGuideFromJson(Map<String, dynamic> json) => (
  id: json['id'] as String,
  title: json['title'] as String,
  content: json['content'] as String? ?? '',
  createdAt: DateTime.parse(json['createdAt'] as String),
  read: json['read'] as bool,
);

// 모르는 상태면 할 수 있는 일이 없는 쪽으로 본다
ClubEventStatus _eventStatus(Object? value) =>
    _eventStatuses[(value as String).toLowerCase()] ?? ClubEventStatus.declined;

ClubAttendee _attendeeFromJson(Map<String, dynamic> json) =>
    (person: _nameFromJson(json['person'] as Map<String, dynamic>), clubName: json['clubName'] as String);

/// 서버의 ClubEventResponse.
ClubEvent clubEventFromJson(Map<String, dynamic> json) {
  final counts = json['counts'] as Map<String, dynamic>?, people = json['people'] as Map<String, dynamic>?;
  final form = json['form'] as Map<String, dynamic>?, review = json['review'] as Map<String, dynamic>?;
  final application = json['myApplication'] as Map<String, dynamic>?;
  return ClubEvent(
    id: json['id'] as String,
    name: json['name'] as String,
    place: json['place'] as String?,
    startsAt: DateTime.parse(json['startsAt'] as String),
    endsAt: dateFromJson(json['endsAt']),
    description: json['description'] as String?,
    canceled: json['canceled'] as bool,
    answerable: json['answerable'] as bool,
    answerUntil: dateFromJson(json['answerUntil']),
    answerOpen: json['answerOpen'] as bool,
    myAttending: json['myAttending'] as bool?,
    status: _eventStatus(json['status']),
    clubs: _list(
      json['clubs'],
      (row) => (
        clubId: row['clubId'] as String,
        name: row['name'] as String,
        status: _eventStatus(row['status']),
        attending: row['attending'] as int?,
      ),
    ),
    counts: counts == null
        ? null
        : (total: counts['total'] as int, attending: counts['attending'] as int, absent: counts['absent'] as int),
    remindedOn: dateFromJson(json['remindedOn']),
    people: people == null
        ? null
        : (
            attending: _list(people['attending'], _attendeeFromJson),
            absent: _list(people['absent'], _attendeeFromJson),
            unanswered: _list(people['unanswered'], _attendeeFromJson),
          ),
    form: form == null ? null : clubEventFormFromJson(form),
    myApplication: application == null ? null : myEventApplicationFromJson(application),
    review: review == null
        ? null
        : (applied: review['applied'] as int, waiting: review['waiting'] as int, locked: review['locked'] as bool),
  );
}

/// 서버의 ClubPollResponse.
ClubPoll clubPollFromJson(Map<String, dynamic> json) {
  final people = json['people'] as Map<String, dynamic>?;
  return ClubPoll(
    id: json['id'] as String,
    question: json['question'] as String,
    multiple: json['multiple'] as bool,
    anonymous: json['anonymous'] as bool,
    closesAt: dateFromJson(json['closesAt']),
    closed: json['closed'] as bool,
    total: json['total'] as int,
    answered: json['answered'] as int,
    resultVisible: json['resultVisible'] as bool,
    options: _list(
      json['options'],
      (row) => (
        id: row['id'] as String,
        content: row['content'] as String,
        mine: row['mine'] as bool,
        count: row['count'] as int?,
        voters: row['voters'] == null ? null : _list(row['voters'], _nameFromJson),
      ),
    ),
    remindedOn: dateFromJson(json['remindedOn']),
    unanswered: people == null ? null : _list(people['unanswered'], _nameFromJson),
  );
}

/// 서버의 ClubHomeResponse. 이 버전의 앱이 모르는 할 일은 뺀다.
ClubHome clubHomeFromJson(Map<String, dynamic> json) => (
  clubId: json['clubId'] as String,
  name: json['name'] as String,
  memberCount: json['memberCount'] as int,
  unreadNotices: json['unreadNotices'] as int,
  tasks: [
    for (final row in (json['tasks'] as List).cast<Map<String, dynamic>>())
      if (_taskTypes[row['type']] case final type?)
        (type: type, id: row['id'] as String?, title: row['title'] as String?),
  ],
  notices: _list(json['notices'], clubNoticeFromJson),
  events: _list(json['events'], clubEventFromJson),
  polls: _list(json['polls'], clubPollFromJson),
);

/// 서버의 ClubInvitationResponse.
ClubInvitation clubInvitationFromJson(Map<String, dynamic> json) => (
  clubId: json['clubId'] as String,
  name: json['name'] as String,
  logo: imageFromJson(json['logo']),
  joined: json['joined'] as bool,
  isAccepting: json['accepting'] as bool,
  opensAt: dateFromJson(json['opensAt']),
  request: switch (json['request']) {
    final Map<String, dynamic> request => (
      requestedAt: DateTime.parse(request['requestedAt'] as String),
      rejectReason: request['rejectReason'] as String?,
    ),
    _ => null,
  },
);

String? _instant(DateTime? at) => at?.toUtc().toIso8601String();

/// 서버의 ClubEventRequest.
Map<String, dynamic> eventJson(ClubEventDraft draft) => {
  'name': draft.name,
  'place': filled(draft.place),
  'startsAt': _instant(draft.startsAt),
  'endsAt': _instant(draft.endsAt),
  'description': filled(draft.description),
  'answerable': draft.answerable,
  'answerUntil': _instant(draft.answerUntil),
  'form': eventFormJson(draft.form),
};

/// 서버의 ClubPollRequest.
Map<String, dynamic> pollJson(ClubPollDraft draft) => {
  'question': draft.question,
  'options': draft.options,
  'multiple': draft.multiple,
  'anonymous': draft.anonymous,
  'closesAt': _instant(draft.closesAt),
};
