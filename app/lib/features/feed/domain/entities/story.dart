import 'feed_member.dart';
import 'feed_post.dart';

/// 올린 때부터 24시간만 보이는 사진 한 장.
class Story {
  const Story({
    required this.id,
    required this.photo,
    required this.content,
    required this.audience,
    required this.seen,
    required this.createdAt,
  });

  final String id;
  final String photo;
  final String content;
  final FeedAudience audience;

  /// 내 스토리는 늘 참이다.
  final bool seen;
  final DateTime createdAt;
}

/// 한 학생의 스토리. [stories]는 오래된 것부터이고 비어 있지 않다.
class StoryGroup {
  const StoryGroup({required this.author, required this.mine, required this.friend, required this.stories});

  final FeedMember author;
  final bool mine;

  /// 친구면 답장할 수 있다.
  final bool friend;
  final List<Story> stories;

  bool get seen => stories.every((story) => story.seen);
}

typedef StoryViewer = ({FeedMember member, DateTime viewedAt});
