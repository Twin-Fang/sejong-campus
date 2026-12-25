import '../../../auth/domain/entities/avatar.dart';

enum ClubDivision {
  performance('공연'),
  culture('문화'),
  volunteer('봉사'),
  religion('종교'),
  sports('체육'),
  academic('학술');

  const ClubDivision(this.label);

  final String label;
}

enum ClubKind {
  central('중앙동아리', 'CENTRAL'),
  certified('정인준', 'CERTIFIED'),
  provisional('가인준', 'PROVISIONAL'),
  smallGroup('소모임', 'SMALL_GROUP');

  const ClubKind(this.label, this.code);

  final String label;

  /// 서버가 쓰는 이름.
  final String code;
}

enum ClubPostType { recruit, news }

enum RecruitStatus { upcoming, open, closed }

typedef ClubImage = ({String id, String url});

/// 모집 기간. [endsOn]이 없으면 언제든 지원할 수 있다.
class ClubRecruit {
  const ClubRecruit({required this.status, required this.startsOn, required this.endsOn});

  final RecruitStatus status;
  final DateTime startsOn;
  final DateTime? endsOn;
}

/// 목록의 동아리 하나. [recruit]는 지금 모집하거나 곧 시작하는 모집이다.
class ClubSummary {
  const ClubSummary({
    required this.id,
    required this.name,
    required this.division,
    required this.kind,
    required this.activity,
    required this.room,
    required this.summary,
    required this.logo,
    this.recruit,
  });

  final String id;
  final String name;
  final ClubDivision division;
  final ClubKind kind;
  final String activity;
  final String? room;
  final String? summary;
  final ClubImage? logo;
  final ClubRecruit? recruit;
}

/// 모집에 따라 나눈 동아리: 마감이 있는 모집(가까운 순), 언제든 지원, 곧 시작(가까운 순), 나머지.
({List<ClubSummary> dated, List<ClubSummary> anytime, List<ClubSummary> upcoming, List<ClubSummary> others}) byRecruit(
  Iterable<ClubSummary> clubs,
) {
  List<ClubSummary> where(bool Function(ClubRecruit? recruit) matches) =>
      clubs.where((club) => matches(club.recruit)).toList();
  return (
    dated: where((it) => it?.status == RecruitStatus.open && it?.endsOn != null)
      ..sort((a, b) => a.recruit!.endsOn!.compareTo(b.recruit!.endsOn!)),
    anytime: where((it) => it?.status == RecruitStatus.open && it?.endsOn == null),
    upcoming: where((it) => it?.status == RecruitStatus.upcoming)
      ..sort((a, b) => a.recruit!.startsOn.compareTo(b.recruit!.startsOn)),
    others: where((it) => it?.status != RecruitStatus.open && it?.status != RecruitStatus.upcoming),
  );
}

/// 모집 글이나 소식. [recruit]는 모집 글에만 있다.
class ClubPost {
  const ClubPost({
    required this.id,
    required this.type,
    required this.title,
    required this.content,
    required this.startsOn,
    required this.endsOn,
    required this.recruit,
    required this.target,
    required this.applyMethod,
    required this.linkUrl,
    required this.image,
    required this.hidden,
    required this.createdAt,
  });

  final String id;
  final ClubPostType type;
  final String title;
  final String content;
  final DateTime? startsOn;
  final DateTime? endsOn;
  final ClubRecruit? recruit;
  final String? target;
  final String? applyMethod;
  final String? linkUrl;
  final ClubImage? image;

  /// 관리자가 숨긴 글. 운영진에게만 온다.
  final bool hidden;
  final DateTime createdAt;
}

class Club {
  const Club({
    required this.basics,
    required this.description,
    required this.meeting,
    required this.fee,
    required this.channelUrl,
    required this.sourceUrl,
    required this.checkedOn,
    required this.posts,
  });

  final ClubSummary basics;
  final String? description;
  final String? meeting;
  final String? fee;
  final String? channelUrl;
  final String? sourceUrl;
  final DateTime? checkedOn;
  final List<ClubPost> posts;
}

typedef JoinedClub = ({String clubId, String name});

typedef ManagedClub = ({String clubId, String name, String role});

enum ClubApplicationStatus {
  pending('확인하고 있어요'),
  approved('승인했어요'),
  rejected('돌려보냈어요');

  const ClubApplicationStatus(this.label);

  final String label;
}

typedef ClubApplication = ({String clubId, String role, ClubApplicationStatus status, String? rejectReason});

class MyClubs {
  const MyClubs({
    required this.saved,
    required this.joined,
    required this.managed,
    required this.applications,
    required this.transferCode,
  });

  final Set<String> saved;

  /// 내가 부원인 동아리.
  final List<JoinedClub> joined;
  final List<ManagedClub> managed;
  final List<ClubApplication> applications;

  /// 다른 운영진이 나에게 동아리를 넘길 때 적는 코드.
  final String transferCode;
}

/// 명단의 한 줄. [id]는 회원이 아니라 명단의 줄이다.
class ClubPerson {
  const ClubPerson({
    required this.id,
    required this.name,
    required this.avatar,
    required this.role,
    required this.studentId,
    required this.mine,
  });

  final String id;

  /// "24학번 컴퓨터공학과 가나다" 꼴이다.
  final String name;
  final Avatar avatar;

  /// 운영진이 맡은 일. 부원이면 null이다.
  final String? role;

  /// 운영진이 볼 때만 있다.
  final String? studentId;
  final bool mine;
}

/// 운영진이면서 부원인 학생은 양쪽에 모두 있다.
typedef ClubMembers = ({List<ClubPerson> managers, List<ClubPerson> members});

/// 부원으로 넣은 학번, 이미 부원인 학번, 가입하지 않은 학번.
typedef ClubMembersAdded = ({List<String> added, List<String> already, List<String> unknown});

/// 동아리의 채팅방. [chatRoomId]는 대화할 방이고, 내가 들어가 있지 않으면 null이다.
typedef ClubChatRoom = ({String id, String name, int memberCount, String? chatRoomId});

class ClubIntroductionDraft {
  const ClubIntroductionDraft({
    required this.summary,
    required this.description,
    required this.meeting,
    required this.fee,
    required this.channelUrl,
    required this.logoId,
  });

  final String summary;
  final String description;
  final String meeting;
  final String fee;
  final String channelUrl;
  final String? logoId;
}

class ClubPostDraft {
  const ClubPostDraft({
    required this.type,
    required this.title,
    required this.content,
    required this.startsOn,
    required this.endsOn,
    required this.target,
    required this.applyMethod,
    required this.linkUrl,
    required this.imageId,
  });

  final ClubPostType type;
  final String title;
  final String content;
  final DateTime? startsOn;
  final DateTime? endsOn;
  final String target;
  final String applyMethod;
  final String linkUrl;
  final String? imageId;
}
