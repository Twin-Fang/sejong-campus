import '../../../feed/data/models/feed_models.dart';
import '../../../official/data/models/official_models.dart';
import '../../domain/entities/student_news.dart';

final _kinds = StudentNewsKind.values.asNameMap();

/// 앱이 모르는 종류는 그 밖으로 본다.
StudentNewsContent studentNewsContentFromJson(Map<String, dynamic> json) => StudentNewsContent(
  kind: _kinds[(json['kind'] as String).toLowerCase()] ?? StudentNewsKind.etc,
  title: json['title'] as String,
  startsAt: DateTime.parse(json['startsAt'] as String),
  endsAt: DateTime.parse(json['endsAt'] as String),
  place: json['place'] as String?,
  description: json['description'] as String,
  linkUrl: json['linkUrl'] as String?,
  posterIds: (json['posterIds'] as List).cast<String>(),
);

StudentNews studentNewsFromJson(Map<String, dynamic> json) {
  final host = json['host'] as Map<String, dynamic>,
      club = host['club'] as Map<String, dynamic>?,
      group = host['group'] as Map<String, dynamic>?,
      member = host['member'] as Map<String, dynamic>?;
  return StudentNews(
    id: json['id'] as String,
    content: studentNewsContentFromJson(json),
    host: (
      club: club == null
          ? null
          : (id: club['id'] as String, name: club['name'] as String, logoUrl: club['logoUrl'] as String?),
      group: group == null
          ? null
          : (
              id: group['id'] as String,
              name: group['name'] as String,
              kind: group['kind'] as String,
              logoUrl: group['logoUrl'] as String?,
            ),
      member: member == null ? null : feedMemberFromJson(member),
    ),
    saved: json['saved'] as bool,
    mine: json['mine'] as bool,
    reported: json['reported'] as bool,
  );
}

MyStudentNews myStudentNewsFromJson(Map<String, dynamic> json) {
  final edit = json['edit'] as Map<String, dynamic>?;
  return MyStudentNews(
    news: studentNewsFromJson(json['news'] as Map<String, dynamic>),
    status: StudentNewsStatus.values.byName((json['status'] as String).toLowerCase()),
    reason: json['reason'] as String?,
    edit: edit == null
        ? null
        : (
            content: studentNewsContentFromJson(edit['content'] as Map<String, dynamic>),
            reason: edit['reason'] as String?,
          ),
    uploader: uploaderFromJson(json['uploader']),
  );
}

/// 서버의 StudentNewsRequest.
Map<String, Object?> studentNewsRequestJson(StudentNewsInput input) {
  final content = input.content;
  return {
    'clubId': input.clubId,
    'groupId': input.groupId,
    'kind': content.kind.name.toUpperCase(),
    'title': content.title,
    'startsAt': content.startsAt.toUtc().toIso8601String(),
    'endsAt': content.endsAt.toUtc().toIso8601String(),
    'place': content.place,
    'description': content.description,
    'linkUrl': content.linkUrl,
    'posterIds': content.posterIds,
  };
}
