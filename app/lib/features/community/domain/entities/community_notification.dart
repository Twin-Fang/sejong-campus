/// 내 글의 댓글이나 내 댓글의 답글을 알리는 것 하나.
class CommunityNotification {
  const CommunityNotification({
    required this.id,
    required this.isReply,
    required this.postId,
    required this.postTitle,
    required this.author,
    required this.content,
    required this.read,
    required this.createdAt,
  });

  final String id;
  final bool isReply;
  final String postId;
  final String postTitle;
  final String author;
  final String content;
  final bool read;
  final DateTime createdAt;
}
