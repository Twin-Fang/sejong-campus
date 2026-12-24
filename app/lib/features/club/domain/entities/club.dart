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
  const MyClubs({required this.saved, required this.managed, required this.applications, required this.transferCode});

  final Set<String> saved;
  final List<ManagedClub> managed;
  final List<ClubApplication> applications;

  /// 다른 운영진이 나에게 동아리를 넘길 때 적는 코드.
  final String transferCode;
}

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
