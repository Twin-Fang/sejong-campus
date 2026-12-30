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

/// 운영진의 권한. 뒤로 갈수록 할 수 있는 일이 많다.
enum ClubGrade {
  staff('운영진', 'STAFF', '명부, 공지, 행사, 투표, 지원서를 관리해요'),
  vicePresident('부회장', 'VICE_PRESIDENT', '운영진을 정하고 뺄 수 있어요'),
  president('회장', 'PRESIDENT', '모든 일을 할 수 있어요');

  const ClubGrade(this.label, this.code, this.about);

  final String label;

  /// 서버가 쓰는 이름.
  final String code;
  final String about;
}

/// 모집 글이 지원을 받는 방법.
enum ClubApplyType {
  inApp('세종캠퍼스로 받기', 'IN_APP', '질문을 만들고 지원서와 결과를 여기에서 관리해요'),
  link('바깥 링크로 받기', 'LINK', '구글 폼 같은 주소로 보내요'),
  text('글에 적은 방법으로 받기', 'TEXT', '찾아올 곳이나 연락할 채널을 적어요');

  const ClubApplyType(this.label, this.code, this.about);

  final String label;

  /// 서버가 쓰는 이름.
  final String code;
  final String about;
}

enum RecruitQuestionKind {
  shortText('짧은 글', 'SHORT_TEXT'),
  longText('긴 글', 'LONG_TEXT'),
  singleChoice('하나 고르기', 'SINGLE_CHOICE'),
  multipleChoice('여러 개 고르기', 'MULTIPLE_CHOICE'),

  /// 행사의 참석 신청서에만 쓰고, 답은 올린 파일의 id다.
  photo('사진 올리기', 'PHOTO');

  const RecruitQuestionKind(this.label, this.code);

  final String label;

  /// 서버가 쓰는 이름.
  final String code;

  bool get isChoice => this == singleChoice || this == multipleChoice;
}

/// 지원서와 참석 신청서의 질문. [options]는 고르는 질문에만 있다. 새로 만드는 질문은 [id]가 비어 있다.
typedef RecruitQuestion = ({String id, String content, RecruitQuestionKind kind, List<String> options, bool required});

/// 부원을 뽑는 방식.
enum RecruitProcess {
  document('서류만 보고 뽑아요', '지원서를 보고 바로 최종 결과를 보내요', 'DOCUMENT', ['서류', '최종 발표']),
  documentInterview('서류를 본 뒤 면접해요', '서류에 합격한 학생만 면접해요', 'DOCUMENT_INTERVIEW', ['서류', '시간 정하기', '면접', '최종 발표']),
  interview('지원한 학생을 모두 면접해요', '서류 결과 없이 바로 면접 시간을 정해요', 'INTERVIEW', ['지원서', '시간 정하기', '면접', '최종 발표']);

  const RecruitProcess(this.label, this.about, this.code, this.steps);

  final String label;
  final String about;

  /// 서버가 쓰는 이름.
  final String code;
  final List<String> steps;
}

enum RecruitStatus { upcoming, open, closed }

typedef ClubImage = ({String id, String url});

/// 모집 기간. [endsOn]이 없으면 언제든 지원할 수 있다. 시각은 "18:30" 꼴이고, 없으면 하루 전체다.
class RecruitPeriod {
  const RecruitPeriod({required this.startsOn, required this.startsTime, required this.endsOn, required this.endsTime});

  final DateTime startsOn;
  final String? startsTime;
  final DateTime? endsOn;
  final String? endsTime;

  /// 시작과 마감을 견줄 때 쓰는 글.
  String get startKey => '${startsOn.toIso8601String().substring(0, 10)} ${startsTime ?? '00:00'}';
  String? get endKey => endsOn == null ? null : '${endsOn!.toIso8601String().substring(0, 10)} ${endsTime ?? '24:00'}';
}

class ClubRecruit extends RecruitPeriod {
  const ClubRecruit({
    required this.status,
    required super.startsOn,
    required super.startsTime,
    required super.endsOn,
    required super.endsTime,
  });

  final RecruitStatus status;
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
      ..sort((a, b) => a.recruit!.endKey!.compareTo(b.recruit!.endKey!)),
    anytime: where((it) => it?.status == RecruitStatus.open && it?.endsOn == null),
    upcoming: where((it) => it?.status == RecruitStatus.upcoming)
      ..sort((a, b) => a.recruit!.startKey.compareTo(b.recruit!.startKey)),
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
    required this.applyType,
    required this.questions,
    required this.process,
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

  /// 모집 글에만 있다.
  final ClubApplyType? applyType;

  /// 세종캠퍼스로 받는 글의 질문. 다른 글이면 비어 있다.
  final List<RecruitQuestion> questions;

  /// 세종캠퍼스로 받는 글이 아니면 서류로 본다.
  final RecruitProcess process;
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

/// 가입 승인을 기다리는 동아리.
typedef WaitingClub = ({String clubId, String name, DateTime requestedAt});

typedef ManagedClub = ({String clubId, String name, ClubGrade grade});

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
    required this.waiting,
    required this.managed,
    required this.applications,
    required this.transferCode,
  });

  final Set<String> saved;

  /// 내가 부원인 동아리.
  final List<JoinedClub> joined;
  final List<WaitingClub> waiting;
  final List<ManagedClub> managed;
  final List<ClubApplication> applications;

  /// 다른 운영진이 나에게 동아리를 넘길 때 적는 코드.
  final String transferCode;

  /// 그 동아리에서 내 권한. 운영진이 아니면 null이다.
  ClubGrade? gradeIn(String clubId) => managed.where((it) => it.clubId == clubId).firstOrNull?.grade;

  bool isJoined(String clubId) => joined.any((it) => it.clubId == clubId);
}

/// 명단의 한 줄. [id]는 회원이 아니라 명단의 줄이다.
class ClubPerson {
  const ClubPerson({
    required this.id,
    required this.name,
    required this.avatar,
    required this.grade,
    required this.studentId,
    required this.mine,
  });

  final String id;

  /// "24학번 컴퓨터공학과 가나다" 꼴이다.
  final String name;
  final ProfileFace avatar;

  /// 운영진의 권한. 부원이면 null이다.
  final ClubGrade? grade;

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
    required this.startsTime,
    required this.endsTime,
    required this.target,
    required this.applyMethod,
    required this.linkUrl,
    required this.imageId,
    required this.applyType,
    required this.questions,
    required this.process,
  });

  final ClubPostType type;
  final String title;
  final String content;
  final DateTime? startsOn;
  final DateTime? endsOn;

  /// "18:30" 꼴. 모집 글에만 있다.
  final String? startsTime;
  final String? endsTime;
  final String target;
  final String applyMethod;
  final String linkUrl;
  final String? imageId;

  /// 소식이면 null이다.
  final ClubApplyType? applyType;
  final List<RecruitQuestion> questions;

  /// 세종캠퍼스로 받는 글이 아니면 null이다.
  final RecruitProcess? process;
}
