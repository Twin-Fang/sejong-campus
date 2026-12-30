/// 앱의 관리 화면을 여는 권한. 서버의 AdminPermission 가운데 앱에서 쓰는 것만 있다.
enum AdminPermission {
  inquiry('INQUIRY'),
  support('SUPPORT'),
  communityReport('COMMUNITY_REPORT'),
  chatReport('CHAT_REPORT'),
  feedReport('FEED_REPORT'),
  answerReport('ANSWER_REPORT'),
  courseReview('COURSE_REVIEW'),
  examReport('EXAM_REPORT'),
  profileReport('PROFILE_REPORT'),
  quiz('QUIZ'),
  studentNews('STUDENT_NEWS'),
  club('CLUB'),
  showcase('SHOWCASE'),
  memberView('MEMBER_VIEW'),
  memberSuspend('MEMBER_SUSPEND'),
  memberPhoto('MEMBER_PHOTO'),
  memberActivity('MEMBER_ACTIVITY'),
  loginUnlock('LOGIN_UNLOCK'),
  popupNotice('POPUP_NOTICE'),
  appMaintenance('APP_MAINTENANCE'),
  appVersion('APP_VERSION'),
  dailyAnswers('DAILY_ANSWERS');

  const AdminPermission(this.code);

  final String code;
}

/// 지금 로그인한 관리자.
class AdminMe {
  const AdminMe({required this.isOwner, required this.permissions});

  /// 모든 일을 할 수 있는 최고 관리자.
  final bool isOwner;
  final Set<AdminPermission> permissions;

  bool can(AdminPermission permission) => permissions.contains(permission);

  bool canAny(Iterable<AdminPermission> any) => any.any(can);
}
