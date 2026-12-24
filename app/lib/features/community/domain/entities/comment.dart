class Comment {
  const Comment({
    required this.id,
    required this.author,
    required this.authorProfileId,
    required this.postAuthor,
    required this.content,
    required this.deleted,
    required this.mine,
    required this.liked,
    required this.likeCount,
    required this.createdAt,
    required this.replies,
  });

  final String id;

  /// [deleted]면 답글만 남은 자리라 [author]와 [content]가 비어 있다.
  final String author;
  final String content;
  final bool deleted;

  /// 이름을 공개하고 쓴 학생이 프로필도 공개했을 때만 있다.
  final String? authorProfileId;

  /// 이 글을 쓴 학생의 댓글이다.
  final bool postAuthor;
  final bool mine;
  final bool liked;
  final int likeCount;
  final DateTime createdAt;
  final List<Comment> replies;
}

/// 내 정보에서 다시 보는 내 댓글.
class MyComment {
  const MyComment({
    required this.id,
    required this.postId,
    required this.postTitle,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final String postId;
  final String postTitle;
  final String content;
  final DateTime createdAt;
}
