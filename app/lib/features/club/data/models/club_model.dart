import '../../../auth/domain/entities/avatar.dart';
import '../../domain/entities/club.dart';

final _divisions = ClubDivision.values.asNameMap();
final _kinds = {for (final kind in ClubKind.values) kind.code: kind};
final _recruitStatuses = RecruitStatus.values.asNameMap();
final _applicationStatuses = ClubApplicationStatus.values.asNameMap();
final _postTypes = ClubPostType.values.asNameMap();
final _grades = {for (final grade in ClubGrade.values) grade.code: grade};
final _applyTypes = {for (final type in ClubApplyType.values) type.code: type};
final _processes = {for (final process in RecruitProcess.values) process.code: process};
final _questionKinds = {for (final kind in RecruitQuestionKind.values) kind.code: kind};

DateTime? dateFromJson(Object? value) => value == null ? null : DateTime.parse(value as String);

RecruitProcess processFromJson(Object? value) => _processes[value] ?? RecruitProcess.document;

RecruitStatus recruitStatusFromJson(Object? value) =>
    _recruitStatuses[(value as String).toLowerCase()] ?? RecruitStatus.closed;

/// 모집 상태와 기간. 상태의 이름은 응답마다 달라 따로 받는다.
ClubRecruit recruitFromJson(Object? status, Map<String, dynamic> json) => ClubRecruit(
  status: recruitStatusFromJson(status),
  startsOn: dateFromJson(json['startsOn'])!,
  startsTime: json['startsTime'] as String?,
  endsOn: dateFromJson(json['endsOn']),
  endsTime: json['endsTime'] as String?,
);

/// 없으면 부원이라 null이고, 모르는 권한이면 가장 적은 권한으로 본다.
ClubGrade? gradeFromJson(Object? value) => value == null ? null : _grades[value] ?? ClubGrade.staff;

/// 모르는 방법으로 묻는 질문이면 글로 답하게 한다.
RecruitQuestion questionFromJson(Map<String, dynamic> json) => (
  id: json['id'] as String,
  content: json['content'] as String,
  kind: _questionKinds[json['kind']] ?? RecruitQuestionKind.longText,
  options: (json['options'] as List? ?? const []).cast<String>(),
  required: json['required'] as bool,
);

ClubImage? imageFromJson(Object? json) =>
    json is Map<String, dynamic> ? (id: json['id'] as String, url: json['url'] as String) : null;

/// 서버의 ClubSummaryResponse. ClubResponse에도 같은 칸이 있다.
ClubSummary clubSummaryFromJson(Map<String, dynamic> json) {
  final recruit = json['recruit'] as Map<String, dynamic>?;
  return ClubSummary(
    id: json['id'] as String,
    name: json['name'] as String,
    division: _divisions[(json['division'] as String).toLowerCase()]!,
    kind: _kinds[json['kind']]!,
    activity: json['activity'] as String,
    room: json['room'] as String?,
    summary: json['summary'] as String?,
    logo: imageFromJson(json['logo']),
    recruit: recruit == null ? null : recruitFromJson(recruit['status'], recruit),
  );
}

/// 서버의 ClubResponse.
Club clubFromJson(Map<String, dynamic> json) => Club(
  basics: clubSummaryFromJson(json),
  description: json['description'] as String?,
  meeting: json['meeting'] as String?,
  fee: json['fee'] as String?,
  channelUrl: json['channelUrl'] as String?,
  sourceUrl: json['sourceUrl'] as String?,
  checkedOn: dateFromJson(json['checkedOn']),
  posts: [for (final post in json['posts'] as List) _postFromJson(post as Map<String, dynamic>)],
);

ClubPost _postFromJson(Map<String, dynamic> json) {
  final status = json['recruitStatus'] as String?;
  return ClubPost(
    id: json['id'] as String,
    type: _postTypes[(json['type'] as String).toLowerCase()]!,
    title: json['title'] as String,
    content: json['content'] as String,
    startsOn: dateFromJson(json['startsOn']),
    endsOn: dateFromJson(json['endsOn']),
    recruit: status == null ? null : recruitFromJson(status, json),
    target: json['target'] as String?,
    applyMethod: json['applyMethod'] as String?,
    linkUrl: json['linkUrl'] as String?,
    image: imageFromJson(json['image']),
    hidden: json['hidden'] as bool,
    createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    // 모르는 방법이면 글에 적은 방법만 보인다
    applyType: status == null ? null : _applyTypes[json['applyType']] ?? ClubApplyType.text,
    process: processFromJson(json['recruitProcess']),
    questions: [
      for (final row in json['questions'] as List? ?? const []) questionFromJson(row as Map<String, dynamic>),
    ],
  );
}

/// 서버의 MyClubsResponse.
MyClubs myClubsFromJson(Map<String, dynamic> json) => MyClubs(
  saved: {for (final id in json['saved'] as List) id as String},
  joined: [
    for (final row in (json['joined'] as List).cast<Map<String, dynamic>>())
      (clubId: row['clubId'] as String, name: row['name'] as String),
  ],
  waiting: [
    for (final row in (json['waiting'] as List).cast<Map<String, dynamic>>())
      (
        clubId: row['clubId'] as String,
        name: row['name'] as String,
        requestedAt: DateTime.parse(row['requestedAt'] as String),
      ),
  ],
  managed: [
    for (final row in (json['managed'] as List).cast<Map<String, dynamic>>())
      (clubId: row['clubId'] as String, name: row['name'] as String, grade: gradeFromJson(row['grade'])!),
  ],
  applications: [
    for (final row in (json['applications'] as List).cast<Map<String, dynamic>>())
      (
        clubId: row['clubId'] as String,
        role: row['role'] as String,
        status: _applicationStatuses[(row['status'] as String).toLowerCase()]!,
        rejectReason: row['rejectReason'] as String?,
      ),
  ],
  transferCode: json['transferCode'] as String,
);

/// 서버의 ClubMembersResponse.
ClubMembers clubMembersFromJson(Map<String, dynamic> json) =>
    (managers: _people(json['managers']), members: _people(json['members']));

List<ClubPerson> _people(Object? rows) => [
  for (final row in (rows as List).cast<Map<String, dynamic>>())
    ClubPerson(
      id: row['id'] as String,
      name: row['name'] as String,
      avatar: faceOf(row['avatar'], row['photoUrl']),
      grade: gradeFromJson(row['grade']),
      studentId: row['studentId'] as String?,
      mine: row['mine'] as bool,
    ),
];

/// 서버의 ClubMemberAddedResponse.
ClubMembersAdded clubMembersAddedFromJson(Map<String, dynamic> json) => (
  added: (json['added'] as List).cast<String>(),
  already: (json['already'] as List).cast<String>(),
  unknown: (json['unknown'] as List).cast<String>(),
);

/// 서버의 ClubChatRoomResponse.
ClubChatRoom clubChatRoomFromJson(Map<String, dynamic> json) => (
  id: json['id'] as String,
  name: json['name'] as String,
  memberCount: json['memberCount'] as int,
  chatRoomId: json['chatRoomId'] as String?,
);

String? filled(String text) => text.isEmpty ? null : text;

String? _day(DateTime? date) => date?.toIso8601String().substring(0, 10);

/// 서버의 ClubIntroductionRequest.
Map<String, dynamic> introductionJson(ClubIntroductionDraft draft) => {
  'summary': draft.summary,
  'description': filled(draft.description),
  'meeting': filled(draft.meeting),
  'fee': filled(draft.fee),
  'channelUrl': filled(draft.channelUrl),
  'logoFileId': draft.logoId,
};

/// 서버의 ClubPostRequest.
Map<String, dynamic> postJson(ClubPostDraft draft) => {
  'type': draft.type.name.toUpperCase(),
  'title': draft.title,
  'content': draft.content,
  'startsOn': _day(draft.startsOn),
  'startsTime': draft.startsTime,
  'endsOn': _day(draft.endsOn),
  'endsTime': draft.endsTime,
  'target': filled(draft.target),
  'applyMethod': filled(draft.applyMethod),
  'linkUrl': filled(draft.linkUrl),
  'imageFileId': draft.imageId,
  'applyType': draft.applyType?.code,
  'recruitProcess': draft.process?.code,
  'questions': questionsJson(draft.questions),
};

/// 서버의 RecruitQuestionRequest들.
List<Map<String, dynamic>> questionsJson(List<RecruitQuestion> questions) => [
  for (final it in questions)
    {'content': it.content, 'kind': it.kind.code, 'options': it.options, 'required': it.required},
];
