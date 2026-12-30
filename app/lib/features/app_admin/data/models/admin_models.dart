import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/domain/entities/introduction.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../review/domain/entities/course_review.dart' show Paged;
import '../../../search/domain/entities/answer_report_reason.dart';
import '../../../student_news/data/models/student_news_model.dart';
import '../../../student_news/presentation/student_news_labels.dart';
import '../../domain/entities/admin.dart';
import '../../domain/entities/admin_member.dart';
import '../../domain/entities/admin_permission.dart';
import '../../domain/entities/admin_report.dart';
import '../../domain/entities/admin_support.dart';

typedef Json = Map<String, dynamic>;

const adminRoot = '/api/app-admin';

DateTime? _at(Object? value) => value == null ? null : DateTime.parse(value as String);

List<Json> _list(Object? value) => (value as List<dynamic>? ?? const []).cast<Json>();

/// 서버의 PagedModel.
Paged<T> pagedFromJson<T>(Json json, T Function(Json json) read) {
  final page = json['page'] as Json;
  return Paged(
    items: [for (final item in _list(json['content'])) read(item)],
    total: page['totalElements'] as int,
    totalPages: page['totalPages'] as int,
  );
}

// 앱이 모르는 권한은 웹에서만 쓰거나 앱보다 늦게 생긴 것이라 뺀다
AdminMe adminMeFromJson(Json json) {
  final codes = (json['permissions'] as List<dynamic>).toSet();
  return AdminMe(
    isOwner: json['owner'] as bool,
    permissions: {
      for (final permission in AdminPermission.values)
        if (codes.contains(permission.code)) permission,
    },
  );
}

AdminPending pendingFromJson(Json json) {
  int sum(List<String> names) => names.fold(0, (total, name) => total + (json[name] as int));
  return (
    inquiries: sum(['inquiries']),
    reports: sum([
      'communityReports',
      'chatReports',
      'feedReports',
      'courseReviewReports',
      'examReports',
      'profileReports',
      'answerReports',
      'quizReports',
    ]),
    clubs: sum(['clubApplications']),
    showcases: sum(['showcaseApplications']),
    studentNews: sum(['studentNewsApplications']),
    replies: sum(['supportReplies']),
  );
}

SupportRoom supportRoomFromJson(Json json) {
  final studentId = json['studentId'] as String;
  final grade = json['grade'] as String?;
  return SupportRoom(
    memberId: json['memberId'] as String,
    studentId: studentId,
    name: json['name'] as String,
    about: [studentId, ?json['major'] as String?, if (grade != null) '$grade학년'].join(' · '),
    face: faceOf(json['avatar'], json['photoUrl']),
    hasLeft: json['left'] as bool,
    unreadCount: json['unreadCount'] as int,
    lastMessage: json['lastMessage'] as String? ?? '',
    isLastOfficial: json['lastOfficial'] as bool? ?? false,
    lastAt: _at(json['lastMessageAt']),
  );
}

SupportPage supportPageFromJson(String memberId, Json json) => (
  messages: [for (final message in _list(json['messages'])) _supportMessageFromJson(memberId, message)],
  hasMore: json['hasMore'] as bool,
);

SupportMessage _supportMessageFromJson(String memberId, Json json) {
  final id = json['id'] as String;
  final type = json['type'] as String;
  final emoticon = json['emoticon'] as Json?;
  final content = json['content'] as String;
  return (
    id: id,
    seq: json['seq'] as int,
    text: switch (type) {
      'JOINED' => '학생이 들어왔어요',
      'LEFT' => '학생이 나갔어요',
      // 그림을 보일 수 있으면 대신 적어 둔 글은 뺀다
      _ => emoticon?['url'] == null ? content : '',
    },
    by: json['adminName'] as String?,
    isNote: type != 'MESSAGE',
    isHidden: json['hidden'] as bool,
    at: DateTime.parse(json['createdAt'] as String),
    files: [
      for (final file in _list(json['files'])) _fileFromJson(file, '$adminRoot/support/$memberId/messages/$id/files'),
    ],
    emoticonUrl: emoticon?['url'] as String?,
  );
}

AdminSettings settingsFromJson(Json json) => AdminSettings(
  values: {
    for (final setting in _list(json['settings']))
      setting['key'] as String: (
        value: setting['value'] as String? ?? '',
        updatedAt: _at(setting['updatedAt']),
        updatedBy: setting['updatedBy'] as String?,
      ),
  },
  answeredToday: json['answeredToday'] as int,
);

AdminPopup popupFromJson(Json json) => AdminPopup(
  id: json['id'] as String,
  title: json['title'] as String,
  body: json['body'] as String,
  url: json['url'] as String? ?? '',
  startsAt: DateTime.parse(json['startsAt'] as String),
  endsAt: DateTime.parse(json['endsAt'] as String),
  enabled: json['enabled'] as bool,
);

Json popupToJson({
  required String title,
  required String body,
  required DateTime startsAt,
  required DateTime endsAt,
  String url = '',
  bool enabled = true,
}) => {
  'title': title,
  'body': body,
  'url': url,
  'startsAt': startsAt.toUtc().toIso8601String(),
  'endsAt': endsAt.toUtc().toIso8601String(),
  'enabled': enabled,
};

AdminPerson _personFromJson(Json json) =>
    (name: json['name'] as String, studentId: json['studentId'] as String, major: json['major'] as String?);

// 학생이 지운 글에 남긴 파일은 웹 관리자의 주소로 온다. 앱에서는 앱 관리자의 주소로 받는다
AdminFile _fileFromJson(Json json, String root) {
  final url = json['url'] as String?;
  return (
    name: json['originalName'] as String,
    contentType: json['contentType'] as String,
    sizeBytes: json['sizeBytes'] as int,
    path: url == null ? '$root/${json['id']}/content' : url.replaceFirst('/api/admin/files/', '$adminRoot/files/'),
  );
}

AdminInquiry inquiryFromJson(Json json) {
  final inquiry = json['inquiry'] as Json, id = inquiry['id'] as String;
  return AdminInquiry(
    id: id,
    typeLabel: inquiry['type'] == 'BUG' ? '오류 제보' : '문의',
    content: inquiry['content'] as String,
    state: InquiryState.values.firstWhere((state) => state.code == inquiry['status']),
    images: [for (final file in _list(inquiry['images'])) _fileFromJson(file, '$adminRoot/inquiries/$id/images')],
    answer: inquiry['answer'] as String?,
    createdAt: DateTime.parse(inquiry['createdAt'] as String),
    sender: _personFromJson(json['sender'] as Json),
    environment: [?json['device'] as String?, ?json['client'] as String?].join(' · '),
    screen: json['screen'] as String?,
    handledBy: json['handledBy'] as String?,
    handledAt: _at(json['handledAt']),
    version: json['version'] as int,
  );
}

MemberCounts memberCountsFromJson(Json json) => (
  total: json['total'] as int,
  today: json['today'] as int,
  recent: json['recent'] as int,
  suspended: json['suspended'] as int,
  online: json['online'] as int,
  visited: json['visited'] as int,
);

MemberSummary memberSummaryFromJson(Json json) => (
  id: json['id'] as String,
  studentId: json['studentId'] as String,
  name: json['name'] as String,
  major: json['major'] as String?,
  joinedAt: DateTime.parse(json['joinedAt'] as String),
  lastSeenAt: _at(json['lastSeenAt']),
  suspended: [
    for (final scope in SuspensionScope.values)
      if (json['${scope.name}Suspended'] as bool) scope,
  ],
);

MemberDetail memberFromJson(Json json) => (
  id: json['id'] as String,
  studentId: json['studentId'] as String,
  name: json['name'] as String,
  major: json['major'] as String?,
  grade: json['grade'] as String?,
  enrollmentStatus: json['enrollmentStatus'] as String?,
  joinedAt: DateTime.parse(json['joinedAt'] as String),
  suspensions: [for (final suspension in _list(json['suspensions'])) _suspensionFromJson(suspension)],
  photo: json['photoUrl'] as String?,
);

Suspension _suspensionFromJson(Json json) => (
  id: json['id'] as int,
  scope: SuspensionScope.values.firstWhere((scope) => scope.code == json['scope']),
  reason: json['reason'] as String,
  by: json['suspendedBy'] as String,
  createdAt: DateTime.parse(json['createdAt'] as String),
  endsAt: _at(json['endsAt']),
  liftedAt: _at(json['liftedAt']),
  liftedBy: json['liftedBy'] as String?,
  isActive: json['active'] as bool,
);

MemberActivity memberActivityFromJson(Json json) => (
  at: DateTime.parse(json['at'] as String),
  action: json['action'] as String,
  title: json['title'] as String? ?? '',
  detail: json['detail'] as String?,
  content: json['content'] as String?,
  deletedAt: _at(json['deletedAt']),
);

ClubApplication clubApplicationFromJson(Json json) => ClubApplication(
  id: json['id'] as String,
  clubName: json['clubName'] as String,
  student: (
    name: json['memberName'] as String,
    studentId: json['studentId'] as String,
    major: json['major'] as String?,
  ),
  gradeCode: json['grade'] as String?,
  role: json['role'] as String? ?? '',
  president: json['presidentName'] as String?,
  evidence: json['evidence'] as String,
  createdAt: DateTime.parse(json['createdAt'] as String),
);

ShowcaseApplication showcaseFromJson(Json json) {
  final showcase = json['showcase'] as Json;
  return ShowcaseApplication(
    id: showcase['id'] as String,
    name: showcase['name'] as String,
    categoryCode: showcase['category'] as String,
    summary: showcase['summary'] as String,
    description: showcase['description'] as String,
    maker: showcase['maker'] as String,
    urls: [?showcase['webUrl'] as String?, ?showcase['appUrl'] as String?],
    imageUrl: (showcase['image'] as Json?)?['url'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
    version: json['version'] as int,
  );
}

StudentNewsApplication studentNewsApplicationFromJson(Json json) {
  final mine = myStudentNewsFromJson(json['detail'] as Json), edit = mine.edit, applicant = json['applicant'] as Json?;
  final isEdit = edit != null && edit.reason == null, content = isEdit ? edit.content : mine.news.content;
  return StudentNewsApplication(
    id: mine.news.id,
    content: content,
    hostName: hostName(mine.news.host),
    isHostOpen: json['hostOpen'] as bool,
    student: applicant == null ? null : '${applicant['studentId']} ${applicant['name']}',
    posterPaths: [
      for (final posterId in content.posterIds) '$adminRoot/student-news/${mine.news.id}/posters/$posterId',
    ],
    isEdit: isEdit,
    appliedAt: DateTime.parse(json['appliedAt'] as String),
    version: json['version'] as int,
  );
}

const _reasons = {
  'ABUSE': '욕설이나 비방',
  'SEXUAL': '음란한 내용',
  'SPAM': '광고나 도배',
  'PRIVACY': '개인정보 노출',
  'PROHIBITED_TRADE': '금지된 거래',
  'OTHER': '다른 이유',
};
const _displays = {'ANONYMOUS': '익명으로 썼어요', 'PARTIAL': '이름을 가리고 썼어요', 'FULL': '이름을 공개하고 썼어요'};
const _rooms = {
  'MARKET_DIRECT': '장터 1:1 채팅',
  'MARKET_GROUP': '장터 단체 채팅',
  'GATHER_GROUP': '같이 하기 단체 채팅',
  'CLUB_GROUP': '동아리 채팅',
  'CLUB_LEADER_GROUP': '동아리 회장단 채팅',
  'FRIEND_DIRECT': '친구 1:1 채팅',
  'COURSE_GROUP': '과목 채팅',
  'TEAM_GROUP': '팀 채팅',
  'SUPPORT_GROUP': '세종캠퍼스 메시지',
};
const _feedTargets = {'FEED_POST': '글', 'FEED_COMMENT': '댓글', 'STORY': '스토리', 'STORY_ANSWER': '스토리 질문의 답'};

/// 신고 목록의 한 줄. [isHandled]는 처리한 목록에서 받았는지다.
AdminReport reportFromJson(ReportKind kind, Json json, {required bool isHandled}) => switch (kind) {
  ReportKind.community => _communityReport(json, isHandled),
  ReportKind.chat => _chatReport(json, isHandled),
  ReportKind.feed => _feedReport(json, isHandled),
  ReportKind.courseReview => _courseReviewReport(json, isHandled),
  ReportKind.exam => _examReport(json, isHandled),
  ReportKind.profile => _profileReport(json, isHandled),
  ReportKind.answer => _answerReport(json, isHandled),
  ReportKind.quiz => _quizReport(json, isHandled),
};

String? _reporter(Object? json) => json == null ? null : _nameAndNumber(_personFromJson(json as Json));

String _nameAndNumber(AdminPerson person) => '${person.name} · ${person.studentId}';

// 강의평과 족보는 까닭을 이미 글로 준다
List<ReportReason> _reasonsFrom(Json json) => [
  for (final report in _list(json['reports']))
    (
      label: _reasons[report['reason']] ?? report['reason'] as String,
      detail: report['detail'] as String? ?? '',
      at: DateTime.parse(report['createdAt'] as String),
      by: _reporter(report['reporter']),
    ),
];

({AdminPerson? person, String note, ({String now, String past})? suspension}) _authorFrom(Object? value) {
  if (value == null) return (person: null, note: '', suspension: null);
  final json = value as Json;
  final until = _at(json['suspendedUntil']), past = json['pastSuspensions'] as int;
  return (
    person: _personFromJson(json),
    note: _displays[json['display']] ?? '',
    suspension: (
      now: json['suspended'] != true
          ? '지금은 없어요'
          : until == null
          ? '기한 없이 글, 댓글, 채팅을 쓸 수 없어요'
          : '${monthDay(seoulTime(until))}까지 글, 댓글, 채팅을 쓸 수 없어요',
      past: past == 0 ? '' : '전에 $past번 받았어요',
    ),
  );
}

AdminReport _communityReport(Json json, bool isHandled) {
  final id = json['id'] as String, target = json['target'] as String, author = _authorFrom(json['author']);
  final path = '$adminRoot/reports/community/$target/$id';
  return AdminReport(
    kind: ReportKind.community,
    id: id,
    handlePath: path,
    place: '${json['boardName']} · ${target == 'POST' ? '글' : '댓글'}',
    title: json['title'] as String? ?? '',
    content: json['content'] as String? ?? '',
    files: [for (final file in _list(json['files'])) _fileFromJson(file, '$path/files')],
    author: author.person,
    authorNote: author.note,
    suspension: author.suspension,
    reasons: _reasonsFrom(json),
    isHidden: json['hidden'] as bool,
    isDeleted: json['deletedAt'] != null,
    createdAt: DateTime.parse(json['createdAt'] as String),
    handledBy: json['handledBy'] as String?,
    handledAt: _at(json['handledAt']),
    isHandled: isHandled,
  );
}

AdminReport _chatReport(Json json, bool isHandled) {
  final id = json['id'] as String, author = _authorFrom(json['author']), path = '$adminRoot/reports/chat/$id';
  return AdminReport(
    kind: ReportKind.chat,
    id: id,
    handlePath: path,
    place: '${_rooms[json['kind']] ?? '채팅'} · ${json['title'] ?? '메시지'}',
    title: '',
    content: json['content'] as String? ?? '',
    files: [for (final file in _list(json['files'])) _fileFromJson(file, '$path/files')],
    author: author.person,
    authorNote: author.note,
    suspension: author.suspension,
    reasons: _reasonsFrom(json),
    isHidden: json['hidden'] as bool,
    isDeleted: false,
    createdAt: DateTime.parse(json['createdAt'] as String),
    handledBy: json['handledBy'] as String?,
    handledAt: _at(json['handledAt']),
    isHandled: isHandled,
  );
}

AdminReport _feedReport(Json json, bool isHandled) {
  final id = json['id'] as String, target = json['target'] as String, author = _authorFrom(json['author']);
  final path = '$adminRoot/reports/feed/$target/$id', account = json['account'] as Json?;
  return AdminReport(
    kind: ReportKind.feed,
    id: id,
    handlePath: path,
    place: '피드 · ${_feedTargets[target]}${json['audience'] == 'FRIENDS' ? ' · 친구에게만' : ''}',
    title: '',
    content: json['content'] as String? ?? '',
    files: [for (final file in _list(json['files'])) _fileFromJson(file, '$path/files')],
    author: author.person,
    account: account?['name'] as String?,
    authorNote: account == null ? '' : '단체 이름으로 올렸어요',
    suspension: author.suspension,
    reasons: _reasonsFrom(json),
    isHidden: json['hidden'] as bool,
    isDeleted: json['deletedAt'] != null,
    createdAt: DateTime.parse(json['createdAt'] as String),
    handledBy: json['handledBy'] as String?,
    handledAt: _at(json['handledAt']),
    isHandled: isHandled,
  );
}

AdminReport _courseReviewReport(Json json, bool isHandled) {
  final hiddenAt = _at(json['hiddenAt']), id = json['id'] as String;
  return AdminReport(
    kind: ReportKind.courseReview,
    id: id,
    handlePath: '$adminRoot/reports/course-reviews/$id',
    place: '${json['courseName']} · ${json['instructor']} · ${json['rating']}점',
    title: '',
    content: json['content'] as String? ?? '',
    files: const [],
    author: (name: json['name'] as String, studentId: json['studentId'] as String, major: null),
    authorNote: '',
    suspension: null,
    reasons: _reasonsFrom(json),
    isHidden: hiddenAt != null,
    isDeleted: json['deletedAt'] != null,
    createdAt: DateTime.parse(json['createdAt'] as String),
    handledBy: json['hiddenBy'] as String?,
    handledAt: hiddenAt,
    isHandled: isHandled,
  );
}

AdminReport _examReport(Json json, bool isHandled) {
  final exam = json['exam'] as Json, id = exam['id'] as String, path = '$adminRoot/reports/exams/$id';
  // 판매자는 "이름 · 학번"으로 온다
  final seller = (json['seller'] as String?)?.split(' · ');
  return AdminReport(
    kind: ReportKind.exam,
    id: id,
    handlePath: path,
    place: '${exam['instructor']} · ${exam['termName']} · ${exam['salesCount']}명이 샀어요',
    title: exam['courseName'] as String,
    content: json['description'] as String? ?? '',
    files: [for (final file in _list(json['files'])) _fileFromJson(file, '$path/files')],
    author: seller == null ? null : (name: seller.first, studentId: seller.last, major: null),
    authorNote: '',
    suspension: null,
    reasons: [
      for (final takedown in _list(json['takedowns']))
        (
          label: '저작권 삭제 요청',
          detail: takedown['reason'] as String,
          at: DateTime.parse(takedown['createdAt'] as String),
          by: takedown['name'] as String,
        ),
      ..._reasonsFrom(json),
    ],
    isHidden: exam['hidden'] as bool,
    isDeleted: false,
    createdAt: DateTime.parse(exam['createdAt'] as String),
    handledBy: json['handledBy'] as String?,
    handledAt: _at(json['removedAt']),
    isHandled: isHandled,
  );
}

AdminReport _profileReport(Json json, bool isHandled) {
  final introduction = json['introduction'] as Json?, id = json['memberId'] as String;
  final reasons = _reasonsFrom(json);
  return AdminReport(
    kind: ReportKind.profile,
    id: id,
    handlePath: '$adminRoot/reports/profiles/$id',
    place: '프로필',
    title: introduction?['headline'] as String? ?? '',
    content: [
      introduction?['about'] as String? ?? '',
      for (final link in ProfileLink.values) ?introduction?[link.name] as String?,
    ].where((line) => line.isNotEmpty).join('\n'),
    files: const [],
    author: _personFromJson(json),
    authorNote: '',
    suspension: null,
    reasons: reasons,
    isHidden: json['hidden'] as bool,
    isDeleted: false,
    // 프로필은 쓴 때가 따로 없어 신고한 때로 줄을 세운다
    createdAt: reasons.isEmpty ? _at(json['handledAt']) ?? DateTime.now() : reasons.last.at,
    handledBy: json['handledBy'] as String?,
    handledAt: _at(json['handledAt']),
    avatar: faceOf(json['avatar'], json['photoUrl']),
    isHandled: isHandled,
  );
}

AdminReport _answerReport(Json json, bool isHandled) {
  final question = json['question'] as Json, id = question['id'] as String;
  final reported = DateTime.parse(json['reportedAt'] as String);
  final reason = AnswerReportReason.values.asNameMap()[(json['reason'] as String).toLowerCase()];
  return AdminReport(
    kind: ReportKind.answer,
    id: id,
    handlePath: '$adminRoot/reports/answers/$id',
    place: 'AI 답변',
    title: question['question'] as String,
    content: [for (final sentence in _list((question['response'] as Json?)?['sentences'])) sentence['text'] as String]
        .join('\n'),
    files: const [],
    author: (name: question['name'] as String, studentId: question['studentId'] as String, major: null),
    authorNote: '',
    suspension: null,
    reasons: [(label: reason?.label ?? '다른 이유예요', detail: '', at: reported, by: null)],
    isHidden: false,
    isDeleted: false,
    createdAt: DateTime.parse(question['askedAt'] as String),
    handledBy: json['handledBy'] as String?,
    handledAt: _at(json['handledAt']),
    isHandled: isHandled,
    isDismissed: json['status'] == 'DISMISSED',
  );
}

AdminPerson? _quizPerson(Json json) => json['studentId'] == null
    ? null
    : (name: json['studentName'] as String, studentId: json['studentId'] as String, major: null);

/// 퀴즈([quiz])나 방([room]) 가운데 하나가 있다. 방에는 방 이름과 사람 이름도 신고 대상이라 함께 보인다.
AdminReport _quizReport(Json json, bool isHandled) {
  final room = json['room'] as Json?, detail = room ?? json['quiz'] as Json, isRoom = room != null;
  final target = detail[isRoom ? 'room' : 'quiz'] as Json, id = target['id'] as String;
  final path = '$adminRoot/reports/quizzes/${isRoom ? 'ROOM' : 'QUIZ'}/$id';
  final reports = _list(detail['reports']), questions = _list(detail['questions']).indexed;
  final handled = reports.where((report) => report['handledAt'] != null).firstOrNull;
  final names = {for (final player in _list(detail['players'])) player['name'] as String};
  return AdminReport(
    kind: ReportKind.quiz,
    id: id,
    handlePath: path,
    place: isRoom ? '퀴즈 방' : '퀴즈',
    title: target[isRoom ? 'name' : 'title'] as String,
    content: [
      if (names.isNotEmpty) '함께한 사람: ${names.join(', ')}',
      for (final (index, question) in questions)
        [
          '${index + 1}. ${question['text']}',
          for (final choice in (question['choices'] as List? ?? const [])) '- $choice',
          '정답: ${(question['answers'] as List).join(', ')}',
          if ((question['explanation'] as String? ?? '').isNotEmpty) '해설: ${question['explanation']}',
        ].join('\n'),
    ].join('\n\n'),
    files: [
      for (final (index, question) in questions)
        if (question['imageId'] != null)
          (
            name: '${index + 1}번 문제 사진',
            contentType: 'image/jpeg',
            sizeBytes: 0,
            path: '$path/questions/${index + 1}/image',
          ),
    ],
    author: _quizPerson(target),
    authorNote: '',
    suspension: null,
    reasons: [
      for (final report in reports)
        (
          label: _reasons[report['reason']] ?? report['reason'] as String,
          detail: report['detail'] as String? ?? '',
          at: DateTime.parse(report['createdAt'] as String),
          by: switch (_quizPerson(report)) {
            final person? => _nameAndNumber(person),
            null => null,
          },
        ),
    ],
    isHidden: target[isRoom ? 'closeReason' : 'hiddenReason'] != null,
    isDeleted: false,
    createdAt: DateTime.parse(target['createdAt'] as String),
    handledBy: handled?['handledBy'] as String?,
    handledAt: _at(handled?['handledAt']),
    isHandled: isHandled,
    isQuizRoom: isRoom,
  );
}

List<NearbyMessage> _messagesFrom(Object? json) => [
  for (final message in _list(json))
    (
      text: [
        if ((message['content'] as String? ?? '').isNotEmpty) message['content'] as String,
        if (message['photoCount'] case final int count when count > 0) '사진 $count장',
        if (message['documentCount'] case final int count when count > 0) '파일 $count개',
      ].join('\n'),
      isReported: message['sender'] == 'REPORTED',
    ),
];

({List<NearbyMessage> before, List<NearbyMessage> after}) nearbyFromJson(Json json) =>
    (before: _messagesFrom(json['before']), after: _messagesFrom(json['after']));
