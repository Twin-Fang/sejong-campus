import '../../../auth/domain/entities/avatar.dart';
import 'club.dart';
import 'club_event_form.dart';

/// 이름으로 보이는 한 사람. [name]은 "24학번 컴퓨터공학과 가나다" 꼴이다.
typedef ClubName = ({String name, ProfileFace avatar});

/// 부원에게만 보이는 공지. [content]는 하나를 열 때만 있고 목록에서는 비어 있다.
typedef ClubNotice = ({
  String id,
  String title,
  String content,
  String? author,
  DateTime createdAt,
  bool edited,
  bool read,

  /// 읽은 사람과 모든 사람의 수. 운영진에게만 온다.
  ({int read, int total})? counts,
  DateTime? remindedOn,

  /// 안 읽은 사람. 운영진이 하나를 열 때만 있다.
  List<ClubName>? unread,
});

/// 세종캠퍼스가 회장과 부회장에게 보낸 안내. [content]는 하나를 열 때만 있다.
typedef ClubGuide = ({String id, String title, String content, DateTime createdAt, bool read});

/// 행사와 보고 있는 동아리의 사이. 여는 곳이거나, 초대받아 답하기 전이거나, 함께하거나, 거절했다.
enum ClubEventStatus {
  host('여는 동아리예요'),
  pending('답을 기다리고 있어요'),
  accepted('함께해요'),
  declined('함께하지 않아요');

  const ClubEventStatus(this.label);

  final String label;

  bool get isJoined => this == host || this == accepted;
}

/// 함께하는 동아리. [attending]은 아직 셀 수 없으면 null이다.
typedef ClubEventClub = ({String clubId, String name, ClubEventStatus status, int? attending});

typedef ClubAttendee = ({ClubName person, String clubName});

class ClubEvent {
  const ClubEvent({
    required this.id,
    required this.name,
    required this.place,
    required this.startsAt,
    required this.endsAt,
    required this.description,
    required this.canceled,
    required this.answerable,
    required this.answerUntil,
    required this.answerOpen,
    required this.myAttending,
    required this.status,
    required this.clubs,
    required this.counts,
    required this.remindedOn,
    required this.people,
    required this.form,
    required this.myApplication,
    required this.review,
  });

  final String id;
  final String name;
  final String? place;
  final DateTime startsAt;
  final DateTime? endsAt;
  final String? description;
  final bool canceled;

  /// 참석하는지 묻는 행사인지.
  final bool answerable;

  /// 없으면 시작할 때까지 답을 받는다.
  final DateTime? answerUntil;

  /// 지금 답할 수 있는지.
  final bool answerOpen;

  /// 답하기 전이면 null이다.
  final bool? myAttending;
  final ClubEventStatus status;

  /// 여는 동아리가 맨 앞이다.
  final List<ClubEventClub> clubs;
  final ({int total, int attending, int absent})? counts;
  final DateTime? remindedOn;

  /// 운영진이 하나를 열 때만 있다.
  final ({List<ClubAttendee> attending, List<ClubAttendee> absent, List<ClubAttendee> unanswered})? people;

  /// 있으면 신청서로 참석을 받는 행사다.
  final ClubEventForm? form;
  final MyEventApplication? myApplication;

  /// 여는 동아리의 운영진이 하나를 열 때만 있다. locked면 신청한 사람이 있어 질문과 금액을 바꿀 수 없다.
  final ({int applied, int waiting, bool locked})? review;

  /// 신청서를 낸 채인지.
  bool get isApplied => myApplication?.submittedAt != null;

  bool get isOver => !(endsAt ?? startsAt).isAfter(DateTime.now());

  /// 두 곳 이상이 함께 여는지.
  bool get isTogether => clubs.where((it) => it.status.isJoined).length > 1;
}

/// 투표의 보기. [count]는 아직 결과를 볼 수 없으면, [voters]는 익명이거나 목록이면 null이다.
typedef ClubPollOption = ({String id, String content, bool mine, int? count, List<ClubName>? voters});

class ClubPoll {
  const ClubPoll({
    required this.id,
    required this.question,
    required this.multiple,
    required this.anonymous,
    required this.closesAt,
    required this.closed,
    required this.total,
    required this.answered,
    required this.resultVisible,
    required this.options,
    required this.remindedOn,
    required this.unanswered,
  });

  final String id;
  final String question;
  final bool multiple;
  final bool anonymous;
  final DateTime? closesAt;
  final bool closed;
  final int total;
  final int answered;
  final bool resultVisible;
  final List<ClubPollOption> options;
  final DateTime? remindedOn;

  /// 답하지 않은 사람. 익명이 아닌 투표를 운영진이 하나 열 때만 있다.
  final List<ClubName>? unanswered;

  bool get isAnswered => options.any((it) => it.mine);
}

/// guide는 회장과 부회장에게만 온다.
enum ClubTaskType { guide, rosterConfirm, eventInvitation, eventAnswer, pollAnswer }

/// 동아리에서 내가 할 일. 명부 확인이면 [id]와 [title]이 없다.
typedef ClubTask = ({ClubTaskType type, String? id, String? title});

/// 부원이 보는 첫머리. 공지는 최근 것, 행사는 다가오는 것, 투표는 진행 중인 것 몇 개만 온다.
typedef ClubHome = ({
  String clubId,
  String name,
  int memberCount,
  int unreadNotices,
  List<ClubTask> tasks,
  List<ClubNotice> notices,
  List<ClubEvent> events,
  List<ClubPoll> polls,
});

typedef ClubNoticeDraft = ({String title, String content});

typedef ClubEventDraft = ({
  String name,
  String place,
  DateTime startsAt,
  DateTime? endsAt,
  String description,
  bool answerable,
  DateTime? answerUntil,

  /// 새로 만드는 질문은 id가 비어 있다.
  ClubEventForm? form,
});

typedef ClubPollDraft = ({String question, List<String> options, bool multiple, bool anonymous, DateTime? closesAt});

/// 내 가입 신청. [rejectReason]은 거절됐을 때만 있고, 없으면 승인을 기다리고 있다.
typedef MyJoinRequest = ({DateTime requestedAt, String? rejectReason});

/// 초대 링크를 연 학생이 보는 동아리. [joined]는 이미 부원이거나 운영진인지, [isAccepting]은 지금 가입 신청을 받는지,
/// [opensAt]은 모집에 맞춰 다시 받기 시작할 때다.
typedef ClubInvitation = ({
  String clubId,
  String name,
  ClubImage? logo,
  bool joined,
  bool isAccepting,
  DateTime? opensAt,
  MyJoinRequest? request,
});

/// 읽지 않았거나 답하지 않은 사람에게 다시 알릴 수 있는 것. 서버 주소의 이름과 같다.
enum ClubActivity { notices, events, polls }
