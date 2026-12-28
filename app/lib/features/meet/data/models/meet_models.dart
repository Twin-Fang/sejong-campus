import '../../../auth/domain/entities/avatar.dart';
import '../../domain/entities/meet.dart';

Meets meetsFromJson(Map<String, dynamic> json) =>
    (created: _summaries(json['created']), joined: _summaries(json['joined']));

Meet meetFromJson(Map<String, dynamic> json) => Meet(
  id: json['id'] as String,
  name: json['name'] as String,
  isCreator: json['creator'] as bool,
  table: MeetTable(
    dates: _dates(json['dates']),
    startTime: json['startTime'] as String,
    endTime: json['endTime'] as String,
  ),
  invitePath: json['invitePath'] as String,
  confirmed: _confirmed(json['confirmed']),
  participants: [
    for (final row in _rows(json['participants']))
      MeetParticipant(
        memberId: row['memberId'] as String,
        name: row['name'] as String,
        avatar: faceOf(row['avatar'], row['photoUrl']),
        isMe: row['me'] as bool,
        responded: row['responded'] as bool,
        slots: _slots(row['slots']),
      ),
  ],
  busySlots: _slots(json['busySlots']),
  recommendations: [
    for (final row in _rows(json['recommendations'])) (time: _time(row), count: (row['memberIds'] as List).length),
  ],
);

MeetInvitation meetInvitationFromJson(Map<String, dynamic> json) => (
  name: json['name'] as String,
  creatorName: json['creatorName'] as String,
  participantCount: json['participantCount'] as int,
  meetId: json['meetId'] as String?,
);

List<MeetSummary> _summaries(Object? rows) => [
  for (final row in _rows(rows))
    MeetSummary(
      id: row['id'] as String,
      name: row['name'] as String,
      creatorName: row['creatorName'] as String,
      dates: _dates(row['dates']),
      participantCount: row['participantCount'] as int,
      respondedCount: row['respondedCount'] as int,
      responded: row['responded'] as bool,
      confirmed: _confirmed(row['confirmed']),
    ),
];

Iterable<Map<String, dynamic>> _rows(Object? rows) => (rows! as List).cast<Map<String, dynamic>>();

List<String> _dates(Object? dates) => (dates! as List).cast<String>();

// 서버는 초까지 줄 수 있어 분까지만 쓴다
Set<String> _slots(Object? slots) => {for (final slot in (slots! as List).cast<String>()) slot.substring(0, 16)};

MeetTime? _confirmed(Object? json) => json == null ? null : _time(json as Map<String, dynamic>);

MeetTime _time(Map<String, dynamic> json) =>
    (date: json['date'] as String, startTime: json['startTime'] as String, endTime: json['endTime'] as String);
