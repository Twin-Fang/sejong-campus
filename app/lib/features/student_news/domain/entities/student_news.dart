import '../../../feed/domain/entities/feed_member.dart';
import '../../../official/domain/entities/official.dart';

/// 서버의 한도와 같다.
const maxPosters = 5;

enum StudentNewsKind {
  performance('공연'),
  exhibition('전시'),
  contest('대회'),
  gathering('행사와 모임'),
  etc('모집과 그 밖');

  const StudentNewsKind(this.label);

  final String label;
}

enum StudentNewsReportReason {
  ad('AD', '광고 같아요'),
  falseInfo('FALSE_INFO', '내용이 사실과 달라요'),
  copyright('COPYRIGHT', '다른 사람의 사진이나 그림이에요'),
  unpleasant('UNPLEASANT', '보기 불편한 내용이 있어요');

  const StudentNewsReportReason(this.code, this.label);

  final String code;
  final String label;
}

/// 올린 사람이 적은 내용. 첫 포스터가 목록에 보인다.
class StudentNewsContent {
  const StudentNewsContent({
    required this.kind,
    required this.title,
    required this.startsAt,
    required this.endsAt,
    required this.place,
    required this.description,
    required this.linkUrl,
    required this.posterIds,
  });

  final StudentNewsKind kind;
  final String title;
  final DateTime startsAt;
  final DateTime endsAt;
  final String? place;
  final String description;
  final String? linkUrl;
  final List<String> posterIds;

  bool get hasStarted => !startsAt.isAfter(DateTime.now());
  bool get hasEnded => !endsAt.isAfter(DateTime.now());
}

/// 올린 이름. 하나만 있고, 모두 없으면 세종캠퍼스다. [group]은 총학생회 같은 단체이고 kind는 "학생회"처럼 그대로 보인다.
typedef StudentNewsHost = ({
  ({String id, String name, String? logoUrl})? club,
  ({String id, String name, String kind, String? logoUrl})? group,
  FeedMember? member,
});

class StudentNews {
  const StudentNews({
    required this.id,
    required this.content,
    required this.host,
    required this.saved,
    required this.mine,
    required this.reported,
  });

  final String id;
  final StudentNewsContent content;
  final StudentNewsHost host;
  final bool saved;

  /// 고치고 내릴 수 있는지. 동아리나 단체의 이름으로 올렸으면 그곳을 맡은 학생은 모두 그렇다.
  final bool mine;
  final bool reported;
}

enum StudentNewsStatus { pending, approved, rejected, hidden }

/// 내가 올린 소식.
class MyStudentNews {
  const MyStudentNews({
    required this.news,
    required this.status,
    required this.reason,
    required this.edit,
    this.uploader,
  });

  final StudentNews news;
  final StudentNewsStatus status;

  /// 돌려보내거나 내린 까닭. 내렸는데 없으면 올린 사람이 내린 것이다.
  final String? reason;

  /// 올라간 소식을 고친 내용. 까닭이 있으면 돌려보낸 것이다.
  final ({StudentNewsContent content, String? reason})? edit;

  /// 단체의 이름으로 올린 소식에만 있다.
  final Uploader? uploader;

  /// 지금 목록에 보이는지.
  bool get isLive => status == StudentNewsStatus.approved && !news.content.hasEnded;

  /// 올린 사람이 이어서 고칠 내용. 고친 것이 있으면 그것이다.
  StudentNewsContent get latest => isLive ? edit?.content ?? news.content : news.content;
}

/// 새로 적은 소식. [clubId]와 [groupId]가 모두 없으면 내 이름으로 올린다. 고칠 때는 이름을 바꿀 수 없다.
typedef StudentNewsInput = ({String? clubId, String? groupId, StudentNewsContent content});
