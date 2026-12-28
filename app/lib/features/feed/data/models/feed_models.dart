import '../../../auth/data/models/me_model.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../community/data/models/community_models.dart';
import '../../../official/data/models/official_models.dart';
import '../../domain/entities/feed_comment.dart';
import '../../domain/entities/feed_member.dart';
import '../../domain/entities/feed_post.dart';
import '../../domain/entities/feed_profile.dart';
import '../../domain/entities/story.dart';
import '../../domain/entities/story_sticker.dart';

FeedMember feedMemberFromJson(Map<String, dynamic> json) => FeedMember(
  id: json['memberId'] as String,
  name: json['name'] as String,
  admissionYear: json['admissionYear'] as String? ?? '',
  major: json['major'] as String?,
  avatar: faceOf(json['avatar'], json['photoUrl']),
  official: switch (json['official']) {
    final Map<String, dynamic> official => (logoUrl: official['logoUrl'] as String?),
    _ => null,
  },
);

FeedPage feedPageFromJson(Map<String, dynamic> json) =>
    (posts: listFromJson(json['posts'] as List, feedPostFromJson), nextCursor: json['nextCursor'] as String?);

FeedPost feedPostFromJson(Map<String, dynamic> json) => FeedPost(
  id: json['id'] as String,
  author: feedMemberFromJson(json['author'] as Map<String, dynamic>),
  content: json['content'] as String,
  ratio: _byCode(FeedRatio.values, json['ratio']),
  audience: _byCode(FeedAudience.values, json['audience']),
  photos: listFromJson(json['photos'] as List, (photo) => photo['path'] as String),
  mine: json['mine'] as bool,
  liked: json['liked'] as bool,
  saved: json['saved'] as bool,
  likeCount: json['likeCount'] as int,
  commentCount: json['commentCount'] as int,
  createdAt: _time(json['createdAt']),
  uploader: uploaderFromJson(json['uploader']),
);

FeedComment feedCommentFromJson(Map<String, dynamic> json) => FeedComment(
  id: json['id'] as String,
  author: switch (json['author']) {
    final Map<String, dynamic> author when !(json['deleted'] as bool) => feedMemberFromJson(author),
    _ => null,
  },
  postAuthor: json['postAuthor'] as bool,
  content: json['content'] as String? ?? '',
  mine: json['mine'] as bool,
  liked: json['liked'] as bool,
  likeCount: json['likeCount'] as int,
  createdAt: _time(json['createdAt']),
  replies: listFromJson(json['replies'] as List, feedCommentFromJson),
  uploader: uploaderFromJson(json['uploader']),
);

StoryGroup storyGroupFromJson(Map<String, dynamic> json) => StoryGroup(
  author: feedMemberFromJson(json['author'] as Map<String, dynamic>),
  mine: json['mine'] as bool,
  friend: json['friend'] as bool,
  stories: listFromJson(
    json['stories'] as List,
    (story) => Story(
      id: story['id'] as String,
      photo: (story['photo'] as Map<String, dynamic>)['path'] as String,
      content: story['content'] as String,
      audience: _byCode(FeedAudience.values, story['audience']),
      seen: story['seen'] as bool,
      liked: story['liked'] as bool,
      createdAt: _time(story['createdAt']),
      uploader: uploaderFromJson(story['uploader']),
      stickers: [
        for (final sticker in story['stickers'] as List? ?? const [])
          ?storyStickerFromJson(sticker as Map<String, dynamic>),
      ],
    ),
  ),
);

/// 이 앱이 모르는 종류면 null이고 그리지 않는다.
StorySticker? storyStickerFromJson(Map<String, dynamic> json) {
  final type = StickerType.values.where((type) => type.name.toUpperCase() == json['type']).firstOrNull;
  if (type == null) return null;
  double number(String key) => (json[key] as num).toDouble();
  return StorySticker(
    id: json['id'] as String,
    type: type,
    place: (
      x: number('x'),
      y: number('y'),
      width: number('width'),
      height: number('height'),
      rotation: number('rotation'),
      style: json['style'] as int,
    ),
    mention: switch (json['mention']) {
      final Map<String, dynamic> mention => (
        memberId: mention['memberId'] as String,
        name: mention['name'] as String,
        me: mention['me'] as bool,
      ),
      _ => null,
    },
    text: json['text'] as String? ?? '',
    url: json['url'] as String?,
    emoji: json['emoji'] as String?,
    options: (json['options'] as List? ?? const []).cast<String>(),
    answered: json['answered'] as bool,
    myValue: json['myValue'] as int?,
    result: switch (json['result']) {
      final Map<String, dynamic> result => (
        count: result['count'] as int,
        optionCounts: (result['optionCounts'] as List? ?? const []).cast<int>(),
        average: (result['average'] as num?)?.toDouble(),
      ),
      _ => null,
    },
  );
}

Map<String, Object?> stickerToJson(StickerDraft sticker) => {
  'type': sticker.type.name.toUpperCase(),
  'x': sticker.place.x,
  'y': sticker.place.y,
  'width': sticker.place.width,
  'height': sticker.place.height,
  'rotation': sticker.place.rotation,
  'style': sticker.place.style,
  'text': sticker.text,
  'options': sticker.options,
  'emoji': sticker.emoji,
  'url': sticker.url,
  'memberId': sticker.memberId,
};

StickerAnswer stickerAnswerFromJson(Map<String, dynamic> json) => (
  id: json['id'] as String,
  member: feedMemberFromJson(json['member'] as Map<String, dynamic>),
  value: json['value'] as int?,
  content: json['content'] as String?,
  createdAt: _time(json['createdAt']),
);

StoryViewer storyViewerFromJson(Map<String, dynamic> json) => (
  member: feedMemberFromJson(json['member'] as Map<String, dynamic>),
  viewedAt: _time(json['viewedAt']),
  liked: json['liked'] as bool,
);

FeedProfile feedProfileFromJson(Map<String, dynamic> json) => FeedProfile(
  member: feedMemberFromJson(json['member'] as Map<String, dynamic>),
  mine: json['mine'] as bool,
  relation: _byCode(FriendRelation.values, json['relation']),
  introduction: switch (json['introduction']) {
    final Map<String, dynamic> introduction => introductionFromJson(introduction),
    _ => null,
  },
  interests: (json['interests'] as List).cast<String>(),
  postCount: json['postCount'] as int,
  hasStory: json['hasStory'] as bool,
  storySeen: json['storySeen'] as bool,
);

T _byCode<T extends Enum>(List<T> values, Object? code) => values.byName((code! as String).toLowerCase());

DateTime _time(Object? value) => DateTime.parse(value! as String);
