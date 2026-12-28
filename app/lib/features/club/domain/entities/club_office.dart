import '../../../auth/domain/entities/avatar.dart';
import 'club.dart';

/// 명부의 한 줄. [id]는 명단의 줄이고 [track]은 계열이다.
typedef ClubRosterEntry = ({
  String id,
  String studentId,
  String name,
  String? track,
  String? department,

  /// 운영진이 계열과 학과를 고쳤는지.
  bool edited,
  ClubGrade? grade,
  bool confirmed,

  /// 본인이 아직 적지 않았으면 없다.
  String? phone,

  /// 본인이 확인하기 전에는 없다.
  String? enrollmentStatus,

  /// 본인이 남긴 고칠 점.
  String? correction,
});

/// [excluded]는 확인한 뒤 휴학, 졸업, 수료로 빠진 사람이고, [askedOn]은 확인을 마지막으로 부탁한 날이다.
typedef ClubRoster = ({
  int unconfirmed,
  int corrections,
  List<ClubRosterEntry> entries,
  List<ClubRosterEntry> excluded,
  DateTime? askedOn,
});

/// 부원이 확인하는 내 명부.
typedef MyClubRoster = ({
  String clubName,
  String studentId,
  String name,
  String? track,
  String? department,
  String? enrollmentStatus,
  bool confirmed,
  String? correction,
  String? phone,

  /// 저장한 [phone]이 없을 때 미리 채울, 내가 다른 동아리 명부에 적은 번호.
  String? suggestedPhone,
});

enum RecruitDecision {
  accepted('합격', 'ACCEPTED'),
  rejected('불합격', 'REJECTED');

  const RecruitDecision(this.label, this.code);

  final String label;

  /// 서버가 쓰는 이름.
  final String code;
}

typedef RecruitAnswered = ({RecruitQuestion question, List<String> values});

/// 운영진이 보는 지원서. [answers]는 하나를 열 때만 채워진다.
typedef RecruitApplication = ({
  String id,
  String studentId,
  String name,
  String? major,
  String? grade,
  ProfileFace avatar,
  DateTime submittedAt,
  RecruitDecision? decision,
  String memo,
  DateTime? resultSentAt,
  List<RecruitAnswered> answers,
});

/// [readyAccepted]와 [readyRejected]는 정했지만 결과를 보내지 않은 수다.
typedef RecruitApplications = ({
  String postId,
  String title,
  RecruitPeriod period,
  int total,
  int undecided,
  int readyAccepted,
  int readyRejected,
  int sent,
  List<RecruitApplication> applications,
});

/// 내가 낸 지원서. [answers]는 질문의 id마다 고르거나 적은 것이다.
typedef MyApplication = ({
  Map<String, List<String>> answers,
  DateTime submittedAt,

  /// 결과를 보내기 전에는 늘 없다.
  RecruitDecision? result,
  bool canEdit,
  bool canCancel,
});

/// 지원하는 학생이 보는 지원서. [applicant]는 운영진에게 함께 보이는 내 정보다.
typedef RecruitForm = ({
  String clubName,
  String title,
  ClubRecruit recruit,
  List<RecruitQuestion> questions,
  ({String studentId, String name, String? major, String? grade}) applicant,
  bool joined,
  bool canApply,
  MyApplication? application,
});

/// 내가 낸 지원서 한 줄.
typedef MyRecruit = ({
  String clubId,
  String clubName,
  String postId,
  String title,
  bool isClosed,
  DateTime? endsOn,
  String? endsTime,
  DateTime submittedAt,
  RecruitDecision? result,
});

/// 초대 링크. 없으면 [path]가 null이다. [isEnded]는 열린 모집이 없어서 가입 신청 받기가 저절로 꺼졌는지,
/// [changesAt]은 모집에 맞춰 저절로 켜지거나 꺼질 때다.
typedef ClubInvite = ({String? path, bool isAccepting, bool isEnded, DateTime? changesAt});

typedef ClubJoinRequest = ({String id, String studentId, String name, String? major, DateTime requestedAt});

/// 승인을 기다리는 가입 신청. [isAccepting]은 링크가 있고 새 신청을 받는지, [rejectReason]은 거절할 때 미리 채울 글이다.
typedef ClubJoinRequests = ({bool isAccepting, String rejectReason, List<ClubJoinRequest> requests});

/// 운영진 페이지의 첫 화면이 보이는 할 일. [recruits]는 정하지 않은 지원서가 있는 모집 글이다.
typedef ClubManageTasks = ({
  String name,
  int memberCount,

  /// 기다리는 가입 신청.
  int joins,
  int corrections,
  int unconfirmed,
  List<RecruitApplications> recruits,
  List<({String id, String title})> guides,
  List<({String id, String title})> invitations,
});
