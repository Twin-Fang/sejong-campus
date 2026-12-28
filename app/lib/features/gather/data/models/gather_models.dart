import '../../../auth/domain/entities/avatar.dart';
import '../../domain/entities/gathering.dart';

/// 서버의 GatherSummaryResponse.
Gathering gatheringFromJson(Map<String, dynamic> json) => Gathering(
  id: json['id'] as String,
  type: GatherType.values.firstWhere((type) => type.code == json['type']),
  title: json['title'] as String,
  author: json['author'] as String,
  createdAt: DateTime.parse(json['createdAt'] as String),
  isApproval: json['approval'] as bool,
  capacity: json['capacity'] as int,
  participantCount: json['participantCount'] as int,
  applicantCount: json['applicantCount'] as int,
  deadline: DateTime.parse(json['deadline'] as String),
  place: json['place'] as String,
  isFinished: json['finished'] as bool,
  isClosed: json['closed'] as bool,
  isMine: json['mine'] as bool,
  isJoined: json['joined'] as bool,
  isApplied: json['applied'] as bool,
  isRemoved: json['removed'] as bool,
  departure: json['departure'] as String?,
  destination: json['destination'] as String?,
  fare: json['fare'] as int?,
  courseName: json['courseName'] as String?,
  section: json['section'] as String?,
  isSectionOnly: json['sectionOnly'] as bool,
  roles: [
    for (final row in (json['roles'] as List).cast<Map<String, dynamic>>())
      (
        id: row['id'] as String,
        name: row['name'] as String,
        capacity: row['capacity'] as int,
        count: row['count'] as int,
      ),
  ],
);

List<Gathering> gatheringListFromJson(List<dynamic> rows) => [
  for (final row in rows) gatheringFromJson(row as Map<String, dynamic>),
];

/// 서버의 PagedModel.
Gatherings gatheringsFromJson(Map<String, dynamic> json) => (
  items: gatheringListFromJson(json['content'] as List),
  total: (json['page'] as Map<String, dynamic>)['totalElements'] as int,
);

/// 서버의 GatherResponse.
GatherDetail gatherDetailFromJson(Map<String, dynamic> json) => GatherDetail(
  item: gatheringFromJson(json['item'] as Map<String, dynamic>),
  content: json['content'] as String,
  authorAvatar: faceOf(json['authorAvatar'], json['authorPhotoUrl']),
  members: [
    for (final row in (json['members'] as List).cast<Map<String, dynamic>>())
      (
        id: row['id'] as String,
        name: row['name'] as String,
        avatar: faceOf(row['avatar'], row['photoUrl']),
        role: row['role'] as String?,
        isMe: row['me'] as bool,
      ),
  ],
  applicants: [
    for (final row in (json['applicants'] as List).cast<Map<String, dynamic>>())
      (
        id: row['id'] as String,
        name: row['name'] as String,
        avatar: faceOf(row['avatar'], row['photoUrl']),
        roleId: row['roleId'] as String?,
        message: row['message'] as String,
        appliedAt: DateTime.parse(row['appliedAt'] as String),
        profileId: row['profileId'] as String?,
      ),
  ],
  removedMembers: [
    for (final row in (json['removedMembers'] as List).cast<Map<String, dynamic>>())
      (
        id: row['id'] as int,
        name: row['name'] as String,
        avatar: faceOf(row['avatar'], row['photoUrl']),
        removedAt: DateTime.parse(row['removedAt'] as String),
      ),
  ],
  application: switch (json['application']) {
    final Map<String, dynamic> it => (roleId: it['roleId'] as String?, message: it['message'] as String),
    _ => null,
  },
);

/// 서버의 TaxiListResponse.
TaxiList taxiListFromJson(Map<String, dynamic> json) => (
  same: gatheringListFromJson(json['same'] as List),
  nearby: [
    for (final row in (json['nearby'] as List).cast<Map<String, dynamic>>())
      (item: gatheringFromJson(row['item'] as Map<String, dynamic>), meters: row['distanceMeters'] as int),
  ],
);

/// 서버의 GatherRequest.
Map<String, Object?> gatherDraftToJson(GatherDraft draft) => {
  'type': draft.type.code,
  'title': draft.title,
  'content': draft.content,
  'place': draft.place,
  'approval': draft.isApproval,
  'capacity': draft.capacity,
  'deadline': draft.deadline.toUtc().toIso8601String(),
  'roles': [
    for (final role in draft.roles) {'name': role.name, 'capacity': role.capacity},
  ],
  'departure': draft.departure,
  'destination': draft.destination,
  'fare': draft.fare,
  'courseNumber': draft.courseNumber,
  'section': draft.section,
  'sectionOnly': draft.isSectionOnly,
};
