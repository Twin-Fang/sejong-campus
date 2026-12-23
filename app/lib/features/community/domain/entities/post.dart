/// 글이나 댓글에 이름을 얼마나 보여 주는지.
enum AuthorDisplay { anonymous, partial, full }

class Board {
  const Board({required this.id, required this.name, required this.description});

  final String id;
  final String name;
  final String description;
}

/// 목록의 글 한 줄. [author]는 서버가 가려서 보낸 이름이고, 누구인지 알 수 있는 값은 오지 않는다.
class PostSummary {
  const PostSummary({
    required this.id,
    required this.boardName,
    required this.title,
    required this.preview,
    required this.author,
    required this.likeCount,
    required this.commentCount,
    required this.createdAt,
  });

  final String id;
  final String boardName;
  final String title;
  final String preview;
  final String author;
  final int likeCount;
  final int commentCount;
  final DateTime createdAt;
}

class Post {
  const Post({
    required this.id,
    required this.boardId,
    required this.boardName,
    required this.title,
    required this.content,
    required this.author,
    required this.authorDisplay,
    required this.mine,
    required this.liked,
    required this.likeCount,
    required this.createdAt,
  });

  final String id;
  final String boardId;
  final String boardName;
  final String title;
  final String content;
  final String author;
  final AuthorDisplay authorDisplay;
  final bool mine;
  final bool liked;
  final int likeCount;
  final DateTime createdAt;
}

/// 글쓰기 화면에서 적은 것.
typedef PostDraft = ({String boardId, String title, String content});
