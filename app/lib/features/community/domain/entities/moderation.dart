/// 좋아요, 신고, 차단, 지우기를 하는 대상.
enum TargetKind { post, comment }

typedef CommunityTarget = ({TargetKind kind, String id});

enum ReportReason { abuse, spam, privacy, sexual, prohibitedTrade, other }

/// 내가 차단한 학생. 익명 글에서 차단했으면 [author]는 "익명"이다.
class BlockedStudent {
  const BlockedStudent({required this.id, required this.author, required this.createdAt});

  final String id;
  final String author;
  final DateTime createdAt;
}
