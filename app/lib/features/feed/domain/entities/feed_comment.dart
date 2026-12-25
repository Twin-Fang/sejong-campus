import 'feed_member.dart';

/// 사진 글의 댓글이나 답글.
class FeedComment {
  const FeedComment({
    required this.id,
    required this.author,
    required this.postAuthor,
    required this.content,
    required this.mine,
    required this.liked,
    required this.likeCount,
    required this.createdAt,
    required this.replies,
  });

  final String id;

  /// 지웠거나 볼 수 없어 답글만 남은 자리면 null이다.
  final FeedMember? author;
  final bool postAuthor;
  final String content;
  final bool mine;
  final bool liked;
  final int likeCount;
  final DateTime createdAt;
  final List<FeedComment> replies;
}
