import '../../../auth/domain/entities/avatar.dart';
import '../../domain/entities/event.dart';

DateTime _time(Object? value) => DateTime.parse(value! as String);

DateTime? _timeOrNull(Object? value) => value == null ? null : _time(value);

EntryState _state(Object? value) => EntryState.values.byName((value! as String).toLowerCase());

List<T> _list<T>(Object? rows, T Function(Map<String, dynamic> json) read) => [
  for (final row in (rows! as List).cast<Map<String, dynamic>>()) read(row),
];

MyEntry? _entryFromJson(Object? value) {
  if (value == null) return null;
  final json = value as Map<String, dynamic>;
  return (
    state: _state(json['state']),
    number: json['number'] as int,
    waitingOrder: json['waitingOrder'] as int?,
    receiveBy: _timeOrNull(json['receiveBy']),
    receivedAt: _timeOrNull(json['receivedAt']),
  );
}

/// 서버의 EventSummaryResponse.
EventSummary eventSummaryFromJson(Map<String, dynamic> json) => EventSummary(
  id: json['id'] as String,
  hostName: json['hostName'] as String,
  name: json['name'] as String,
  method: json['method'] as String,
  methodLabel: json['methodLabel'] as String,
  capacity: json['capacity'] as int,
  place: json['place'] as String,
  times: (
    opensAt: _time(json['opensAt']),
    closesAt: _time(json['closesAt']),
    receiveStartsAt: _time(json['receiveStartsAt']),
    receiveEndsAt: _time(json['receiveEndsAt']),
  ),
  canceled: json['canceled'] as bool,
  entry: _entryFromJson(json['entry']),
);

/// 서버의 EventsResponse.
Events eventsFromJson(Map<String, dynamic> json) => (
  serverTime: _time(json['serverTime']),
  available: _list(json['available'], eventSummaryFromJson),
  mine: _list(json['mine'], eventSummaryFromJson),
);

/// 서버의 EventResponse.
CampusEvent eventFromJson(Map<String, dynamic> json) => CampusEvent(
  summary: eventSummaryFromJson(json),
  serverTime: _time(json['serverTime']),
  host: (type: json['hostType'] as String, id: json['hostId'] as String),
  leaveAllowed: json['leaveAllowed'] as bool,
  departments: (json['departments'] as List).cast<String>(),
  eligibility: Eligibility.values.byName((json['eligibility'] as String).toLowerCase()),
  alarm: json['alarm'] as bool,
  entry: _entryFromJson(json['entry']),
  description: json['description'] as String?,
  lateMinutes: json['lateMinutes'] as int?,
  receiveBy: _timeOrNull(json['receiveBy']),
  resultAt: _timeOrNull(json['resultAt']),
  applicantCount: json['applicantCount'] as int?,
);

/// 서버의 EntryResponse.
EntryResult entryResultFromJson(Map<String, dynamic> json) => (
  state: json['state'] == null ? null : _state(json['state']),
  number: json['number'] as int,
  waitingOrder: json['waitingOrder'] as int?,
);

/// 서버의 EventTicketResponse.
EventTicket ticketFromJson(Map<String, dynamic> json) => (
  code: json['code'] as String,
  life: _time(json['expiresAt']).difference(_time(json['serverTime'])),
  name: json['name'] as String,
  department: json['department'] as String,
);

/// 서버의 EventOptionsResponse.
EventOptions optionsFromJson(Map<String, dynamic> json) => (
  hosts: _list(json['hosts'], (it) => (type: it['type'] as String, id: it['id'] as String, name: it['name'] as String)),
  methods: _list(
    json['methods'],
    (it) => (code: it['code'] as String, label: it['label'] as String, immediate: it['immediate'] as bool),
  ),
);

/// 서버의 EventStatusResponse.
EventStatus statusFromJson(Map<String, dynamic> json) => (
  serverTime: _time(json['serverTime']),
  event: eventSummaryFromJson(json['event'] as Map<String, dynamic>),
  applied: json['applied'] as int,
  received: json['received'] as int,
  notArrived: json['notArrived'] as int,
  waiting: json['waiting'] as int,
  late: json['late'] as int,
  openSeats: json['openSeats'] as int,
  passable: json['passable'] as int,
);

/// 서버의 EventPersonResponse.
EventPerson personFromJson(Map<String, dynamic> json) => (
  id: json['id'] as String,
  name: json['name'] as String,
  department: json['department'] as String? ?? '',
  admissionYear: json['admissionYear'] as String? ?? '',
  avatar: faceOf(json['avatar'], json['photoUrl']),
  number: json['number'] as int,
  state: _state(json['state']),
  receivedAt: _timeOrNull(json['receivedAt']),
);

/// 서버의 EventCheckInResponse.
EventCheckIn checkInFromJson(Map<String, dynamic> json) => (
  alreadyReceived: json['alreadyReceived'] as bool,
  person: personFromJson(json['person'] as Map<String, dynamic>),
  received: json['received'] as int,
  capacity: json['capacity'] as int,
);

Paged<T> pagedFromJson<T>(Map<String, dynamic> json, T Function(Map<String, dynamic> json) read) {
  final page = json['page'] as Map<String, dynamic>;
  return (rows: _list(json['content'], read), hasMore: (page['number'] as int) + 1 < (page['totalPages'] as int));
}

/// 서버의 EventRequest. 고치지 않은 시각은 받은 값 그대로라 서버가 바꾼 것으로 보지 않는다.
Map<String, Object?> eventToJson(EventInput input) => {
  'hostType': input.host.type,
  'hostId': input.host.id,
  'name': input.name,
  'description': input.description,
  'place': input.place,
  'capacity': input.capacity,
  'method': input.method,
  'opensAt': input.times.opensAt.toUtc().toIso8601String(),
  'closesAt': input.times.closesAt.toUtc().toIso8601String(),
  'receiveStartsAt': input.times.receiveStartsAt.toUtc().toIso8601String(),
  'receiveEndsAt': input.times.receiveEndsAt.toUtc().toIso8601String(),
  'lateMinutes': input.lateMinutes,
  'leaveAllowed': input.leaveAllowed,
  'departments': input.departments,
};
