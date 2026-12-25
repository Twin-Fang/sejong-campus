/// 좋아요, 신고, 차단, 지우기를 하는 대상.
enum TargetKind { post, comment }

typedef CommunityTarget = ({TargetKind kind, String id});

enum ReportReason {
  abuse,
  spam,
  privacy,
  sexual,
  prohibitedTrade,
  other;

  /// 서버의 값: prohibitedTrade → PROHIBITED_TRADE
  String get code => name.replaceAllMapped(RegExp('[A-Z]'), (match) => '_${match[0]}').toUpperCase();
}

/// 내가 차단한 학생. 익명 글에서 차단했으면 [author]는 "22학번 컴퓨터공학과 익명"처럼 이름을 가린다.
class BlockedStudent {
  const BlockedStudent({required this.id, required this.author, required this.createdAt});

  final String id;
  final String author;
  final DateTime createdAt;
}
