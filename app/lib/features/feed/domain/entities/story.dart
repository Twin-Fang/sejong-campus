import '../../../official/domain/entities/official.dart';
import 'feed_member.dart';
import 'feed_post.dart';
import 'story_sticker.dart';

/// 올린 때부터 24시간만 보이는 사진 한 장.
class Story {
  const Story({
    required this.id,
    required this.photo,
    required this.content,
    required this.audience,
    required this.seen,
    required this.liked,
    required this.createdAt,
    this.uploader,
    this.stickers = const [],
  });

  final String id;
  final String photo;
  final String content;
  final FeedAudience audience;

  /// 내 스토리는 늘 참이다.
  final bool seen;

  /// 내가 하트를 눌렀다.
  final bool liked;
  final DateTime createdAt;
  final Uploader? uploader;

  /// 아래에 놓인 것부터다.
  final List<StorySticker> stickers;

  Story copyWith({bool? seen, bool? liked, List<StorySticker>? stickers}) => Story(
    id: id,
    photo: photo,
    content: content,
    audience: audience,
    seen: seen ?? this.seen,
    liked: liked ?? this.liked,
    createdAt: createdAt,
    uploader: uploader,
    stickers: stickers ?? this.stickers,
  );
}

/// 한 학생이나 단체의 스토리. [stories]는 오래된 것부터이고 비어 있지 않다.
class StoryGroup {
  const StoryGroup({required this.author, required this.mine, required this.friend, required this.stories});

  final FeedMember author;

  /// 내가 맡은 단체의 것도 참이다.
  final bool mine;

  /// 친구면 답장할 수 있다.
  final bool friend;
  final List<Story> stories;

  /// 단체의 것이 아닌 내 스토리.
  bool get isMyOwn => mine && author.official == null;

  bool get seen => stories.every((story) => story.seen);
}

/// 내 스토리를 본 사람. [liked]면 하트도 눌렀다.
typedef StoryViewer = ({FeedMember member, DateTime viewedAt, bool liked});
