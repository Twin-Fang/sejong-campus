import '../../../auth/domain/entities/avatar.dart';

/// 서버의 GatherType. [code]는 서버 값, [label]은 화면 글이다.
enum GatherType {
  meal('MEAL', '같이 먹기', isMeeting: true),
  taxi('TAXI', '택시 같이 타기', isMeeting: true),
  project('PROJECT', '프로젝트', hasRoles: true),
  contest('CONTEST', '공모전', hasRoles: true),
  study('STUDY', '스터디'),
  course('COURSE', '강의 팀플'),
  hobby('HOBBY', '운동과 취미', isMeeting: true),
  etc('ETC', '기타');

  const GatherType(this.code, this.label, {this.isMeeting = false, this.hasRoles = false});

  final String code;
  final String label;

  /// 만나는 시각이 있어 그 시각이 지나면 모집이 끝난다. 아니면 [Gathering.deadline]은 모집을 마치는 때다.
  final bool isMeeting;

  /// 찾는 역할마다 인원을 정한다.
  final bool hasRoles;

  static GatherType? of(String? code) => values.where((type) => type.code == code).firstOrNull;
}

/// 찾는 역할. [count]는 이 역할을 맡은 학생의 수다.
typedef GatherRole = ({String id, String name, int capacity, int count});

/// 같이 할 사람을 모으는 글.
class Gathering {
  const Gathering({
    required this.id,
    required this.type,
    required this.title,
    required this.author,
    required this.createdAt,
    required this.isApproval,
    required this.capacity,
    required this.participantCount,
    required this.applicantCount,
    required this.deadline,
    required this.place,
    required this.isFinished,
    required this.isClosed,
    required this.isMine,
    required this.isJoined,
    required this.isApplied,
    required this.isRemoved,
    required this.isSectionOnly,
    required this.roles,
    this.departure,
    this.destination,
    this.fare,
    this.courseName,
    this.section,
  });

  final String id;
  final GatherType type;
  final String title;

  /// 서버가 이름을 가려서 보낸 글쓴이.
  final String author;
  final DateTime createdAt;

  /// 지원을 받아 글쓴이가 고른다. 아니면 누르는 대로 참여한다.
  final bool isApproval;

  /// 글쓴이까지 센 인원.
  final int capacity;
  final int participantCount;

  /// 지원하고 기다리는 학생의 수.
  final int applicantCount;
  final DateTime deadline;

  /// 만나는 곳. 정하지 않았으면 빈 글이다.
  final String place;

  /// 글쓴이나 관리자가 모집을 마쳤다.
  final bool isFinished;

  /// 마쳤거나, 인원이 찼거나, 때가 지났다.
  final bool isClosed;
  final bool isMine;

  /// 내가 함께한다. 글쓴이인 나는 아니다.
  final bool isJoined;

  /// 지원하고 기다린다.
  final bool isApplied;

  /// 글쓴이가 나를 내보내 다시 참여할 수 없다.
  final bool isRemoved;

  /// 택시에만 있다.
  final String? departure;
  final String? destination;
  final int? fare;

  /// 강의 팀플에만 있다.
  final String? courseName;
  final String? section;
  final bool isSectionOnly;

  /// 프로젝트와 공모전에만 있다.
  final List<GatherRole> roles;

  int get seatsLeft => capacity - participantCount;
  bool get isFull => seatsLeft <= 0;
  bool get isOver => !deadline.isAfter(DateTime.now());

  /// 만나는 시각이 지났다. 더 바꿀 것이 없다.
  bool get hasMet => type.isMeeting && isOver;
}

/// 함께하는 학생. [id]는 회원이 아니라 참여의 것이다.
typedef GatherMember = ({String id, String name, ProfileFace avatar, String? role, bool isMe});

/// 내보내서 다시 들어오지 못하는 학생. [id]는 회원이 아니라 내보낸 기록의 것이다.
typedef GatherRemoved = ({int id, String name, ProfileFace avatar, DateTime removedAt});

/// 지원하고 기다리는 학생. [profileId]는 프로필을 공개한 학생만 있다.
typedef GatherApplicant = ({
  String id,
  String name,
  ProfileFace avatar,
  String? roleId,
  String message,
  DateTime appliedAt,
  String? profileId,
});

class GatherDetail {
  const GatherDetail({
    required this.item,
    required this.content,
    required this.authorAvatar,
    required this.members,
    required this.applicants,
    required this.removedMembers,
    this.application,
  });

  final Gathering item;
  final String content;
  final ProfileFace authorAvatar;

  /// 글쓴이를 뺀 함께하는 학생. 지원받는 글이면 함께하는 학생에게만 온다.
  final List<GatherMember> members;

  /// 글쓴이에게만 온다.
  final List<GatherApplicant> applicants;

  /// 글쓴이에게만 온다. 최근에 내보낸 순서다.
  final List<GatherRemoved> removedMembers;

  /// 내가 지원하고 기다릴 때만 있다.
  final ({String? roleId, String message})? application;
}

/// 한 번에 받은 목록. [total]은 서버에 있는 전체 수다.
typedef Gatherings = ({List<Gathering> items, int total});

/// 택시로 자주 가는 곳. [isCampus]면 학교에서 떠날 때 고르는 곳이다.
typedef TaxiPlace = ({String name, bool isCampus});

/// 같은 곳으로 가는 글과, 가까운 곳으로 가는 글. 떠나는 시각이 가까운 순서다.
typedef TaxiList = ({List<Gathering> same, List<({Gathering item, int meters})> nearby});

/// 올리거나 고칠 내용. 종류에 없는 값은 서버가 버린다.
class GatherDraft {
  const GatherDraft({
    required this.type,
    required this.title,
    required this.content,
    required this.place,
    required this.isApproval,
    required this.capacity,
    required this.deadline,
    required this.roles,
    required this.departure,
    required this.destination,
    required this.isSectionOnly,
    this.fare,
    this.courseNumber,
    this.section,
  });

  final GatherType type;
  final String title;
  final String content;
  final String place;
  final bool isApproval;
  final int capacity;
  final DateTime deadline;
  final List<({String name, int capacity})> roles;
  final String departure;
  final String destination;
  final int? fare;
  final String? courseNumber;
  final String? section;
  final bool isSectionOnly;
}
