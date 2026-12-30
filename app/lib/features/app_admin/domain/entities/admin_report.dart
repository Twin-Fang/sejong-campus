import '../../../auth/domain/entities/avatar.dart';
import 'admin.dart';
import 'admin_permission.dart';

enum ReportKind {
  community('커뮤니티', AdminPermission.communityReport),
  chat('채팅', AdminPermission.chatReport),
  feed('피드', AdminPermission.feedReport),
  courseReview('강의평', AdminPermission.courseReview),
  exam('족보', AdminPermission.examReport),
  profile('프로필', AdminPermission.profileReport),
  answer('AI 답변', AdminPermission.answerReport),
  quiz('퀴즈', AdminPermission.quiz);

  const ReportKind(this.label, this.permission);

  final String label;

  /// 이 신고를 보고 처리하는 권한.
  final AdminPermission permission;
}

enum ReportAction { hide, restore, dismiss }

/// 신고 하나하나의 까닭. [by]는 신고한 학생이고, 탈퇴했으면 null이다.
typedef ReportReason = ({String label, String detail, DateTime at, String? by});

/// 신고된 글, 메시지, 강의평, 족보, 프로필, AI 답변, 퀴즈나 퀴즈 방 하나. 종류마다 다른 서버의 모양을 화면에 보일 것으로 모았다.
class AdminReport {
  const AdminReport({
    required this.kind,
    required this.id,
    required this.handlePath,
    required this.place,
    required this.title,
    required this.content,
    required this.files,
    required this.author,
    required this.authorNote,
    required this.suspension,
    required this.reasons,
    required this.isHidden,
    required this.isDeleted,
    required this.createdAt,
    required this.handledBy,
    required this.handledAt,
    this.avatar,
    this.account,
    this.isHandled = false,
    this.isDismissed = false,
    this.isQuizRoom = false,
  });

  final ReportKind kind;
  final String id;

  /// 처리할 때 부르는 주소.
  final String handlePath;

  /// 어디에 쓴 무엇인지: "자유게시판 · 글".
  final String place;
  final String title;
  final String content;
  final List<AdminFile> files;

  /// 탈퇴했으면 null이다.
  final AdminPerson? author;

  /// 단체의 이름으로 올렸으면 그 이름이다. 그때 [author]는 실제로 올린 학생이다.
  final String? account;

  /// 이름을 어떻게 보이고 썼는지. 없으면 비어 있다.
  final String authorNote;

  /// 이용 제한의 상태와 지난 횟수. 서버가 주지 않는 종류면 null이다.
  final ({String now, String past})? suspension;
  final List<ReportReason> reasons;
  final bool isHidden;

  /// 학생이 스스로 지웠다. 숨기거나 다시 보일 것이 없다.
  final bool isDeleted;
  final DateTime createdAt;
  final String? handledBy;
  final DateTime? handledAt;

  /// 프로필 신고에만 있다.
  final ProfileFace? avatar;

  /// 처리한 신고의 목록에서 왔다.
  final bool isHandled;

  /// AI 답변의 신고를 문제없음으로 뒀다.
  final bool isDismissed;

  /// 퀴즈 방의 신고. 숨기는 대신 방을 닫고, 닫은 방은 되돌릴 수 없다.
  final bool isQuizRoom;
}

/// 신고된 메시지의 앞뒤 대화. [isReported]는 신고된 학생이 보낸 것이다.
typedef NearbyMessage = ({String text, bool isReported});
