/// 앱에서 관리하는 학생의 값들. 서버의 `/api/app-admin/members/**`에서 온다.
library;

/// 가입한 회원 수. [recent]는 오늘을 넣은 최근 7일에 가입한 회원이다.
typedef MemberCounts = ({int total, int today, int recent, int suspended});

/// 정지가 막는 범위. 웹의 회원 관리와 같다.
enum SuspensionScope {
  community('COMMUNITY', '커뮤니티 글쓰기', '글, 댓글, 채팅을 쓸 수 없어요. 읽거나 쓴 글을 지울 수는 있어요.'),
  service('SERVICE', '서비스 전체', '바로 로그아웃되고, 정지가 끝날 때까지 로그인할 수 없어요.'),
  exam('EXAM', '족보 판매', '새 족보를 팔 수 없어요. 산 자료는 계속 받을 수 있어요.');

  const SuspensionScope(this.code, this.label, this.effect);

  final String code;
  final String label;

  /// 정지한 학생에게 생기는 일.
  final String effect;
}

/// 학생 목록의 한 줄.
typedef MemberSummary = ({
  String id,
  String studentId,
  String name,
  String? major,
  DateTime joinedAt,
  List<SuspensionScope> suspended,
});

/// 정지 하나. [endsAt]이 null이면 기한이 없다.
typedef Suspension = ({
  int id,
  SuspensionScope scope,
  String reason,
  String by,
  DateTime createdAt,
  DateTime? endsAt,
  DateTime? liftedAt,
  String? liftedBy,
  bool isActive,
});

typedef MemberDetail = ({
  String id,
  String studentId,
  String name,
  String? major,
  String? grade,
  String? enrollmentStatus,
  DateTime joinedAt,
  List<Suspension> suspensions,
  String? photo,
});

/// 학생이 한 일 하나. [deletedAt]은 학생이 지운 것에만 있다.
typedef MemberActivity = ({
  DateTime at,
  String action,
  String title,
  String? detail,
  String? content,
  DateTime? deletedAt,
});
