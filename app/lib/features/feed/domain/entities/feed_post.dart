import '../../../official/domain/entities/official.dart';
import 'feed_member.dart';

/// 누구에게 보이는지. 이름은 서버의 FeedAudience와 같다.
enum FeedAudience { all, friends }

/// 한 글의 사진에 똑같이 적용하는 비율(가로 ÷ 세로). 이름은 서버의 FeedRatio와 같다.
enum FeedRatio {
  portrait(4 / 5),
  square(1),
  landscape(5 / 4);

  const FeedRatio(this.value);

  final double value;
}

/// 사진 글 하나.
class FeedPost {
  const FeedPost({
    required this.id,
    required this.author,
    required this.content,
    required this.ratio,
    required this.audience,
    required this.photos,
    required this.mine,
    required this.liked,
    required this.saved,
    required this.likeCount,
    required this.commentCount,
    required this.createdAt,
    this.uploader,
  });

  final String id;
  final FeedMember author;
  final String content;
  final FeedRatio ratio;
  final FeedAudience audience;

  /// 볼 수 있는 학생만 받는 서버의 사진 주소.
  final List<String> photos;

  /// 내가 맡은 단체가 올린 것도 참이다.
  final bool mine;
  final bool liked;
  final bool saved;
  final int likeCount;
  final int commentCount;
  final DateTime createdAt;
  final Uploader? uploader;

  FeedPost copyWith({String? content, FeedAudience? audience, bool? liked, bool? saved, int? commentCount}) => FeedPost(
    id: id,
    author: author,
    content: content ?? this.content,
    ratio: ratio,
    audience: audience ?? this.audience,
    photos: photos,
    mine: mine,
    liked: liked ?? this.liked,
    saved: saved ?? this.saved,
    likeCount: likeCount + ((liked ?? this.liked) ? 1 : 0) - (this.liked ? 1 : 0),
    commentCount: commentCount ?? this.commentCount,
    createdAt: createdAt,
    uploader: uploader,
  );
}

/// 이어 받는 글 목록의 한 쪽. [nextCursor]가 없으면 끝이다.
typedef FeedPage = ({List<FeedPost> posts, String? nextCursor});
