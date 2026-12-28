import 'dart:typed_data';

import '../../../community/domain/entities/moderation.dart';
import '../entities/feed_comment.dart';
import '../entities/feed_post.dart';
import '../entities/feed_profile.dart';
import '../entities/story.dart';
import '../entities/story_sticker.dart';

/// 신고하거나 차단하거나 지우는 대상. answer는 스토리의 질문에 온 답이다.
enum FeedTargetKind { post, comment, story, answer }

typedef FeedTarget = ({FeedTargetKind kind, String id});

/// 고른 곳([placeId]는 채팅방이나 친구의 id)마다 보냈는지와, 보내지 못한 까닭.
typedef ShareResult = ({String placeId, bool sent, String? message});

/// 사진 피드와 스토리. 실패하면 AppException을 던진다.
abstract interface class FeedRepository {
  Future<FeedPage> getPosts({String? cursor, int size});

  Future<FeedPage> getMemberPosts(String memberId, {String? cursor, int size});

  Future<FeedPage> getSavedPosts({String? cursor, int size});

  Future<FeedPost> getPost(String id);

  /// 피드나 스토리의 사진. [path]는 서버가 준 주소다.
  Future<Uint8List> getPhoto(String path);

  /// 글에 붙이려고 먼저 올린다. 붙이지 않은 사진은 서버가 하루 뒤에 지운다. 사진의 id를 돌려준다.
  Future<String> uploadPhoto(Uint8List bytes, {required bool story});

  /// [accountId]가 있으면 그 단체의 이름으로 올린다. 댓글과 스토리도 같다.
  Future<void> createPost(
    List<String> photoIds,
    String content,
    FeedRatio ratio,
    FeedAudience audience, {
    String? accountId,
  });

  Future<void> updatePost(String id, String content, FeedAudience audience);

  Future<void> setLike(FeedTarget target, {required bool liked});

  Future<void> setSaved(String postId, {required bool saved});

  Future<List<FeedComment>> getComments(String postId);

  /// [parentId]가 있으면 그 댓글의 답글이다.
  Future<void> createComment(String postId, String content, {String? parentId, String? accountId});

  Future<void> updateComment(String id, String content);

  /// 내 것이 먼저, 다음은 안 본 것부터 온다.
  Future<List<StoryGroup>> getStories();

  Future<void> createStory(
    String photoId,
    String content,
    FeedAudience audience, {
    String? accountId,
    required List<StickerDraft> stickers,
  });

  Future<void> viewStory(String id);

  Future<List<StoryViewer>> getViewers(String storyId);

  /// 설문이면 보기의 차례, 막대면 0~100을 준다. 공감은 null이다. 답한 뒤의 스티커를 돌려준다.
  Future<StorySticker> answerSticker(String storyId, String stickerId, int? value);

  Future<StorySticker> cancelReaction(String storyId, String stickerId);

  Future<void> answerQuestion(String storyId, String stickerId, String content);

  /// 올린 사람만 볼 수 있다. 새것부터 온다.
  Future<List<StickerAnswer>> getStickerAnswers(String storyId, String stickerId);

  /// 언급된 내 이름을 뺀다.
  Future<void> removeMention(String storyId, String stickerId);

  /// 같은 [clientMessageId]로 다시 보내도 한 번만 간다. 답장이 남은 채팅방의 id를 돌려준다.
  Future<String> replyStory(String id, String clientMessageId, String content);

  /// 글이나 스토리를 채팅으로 보낸다. 두 목록을 합쳐 열 곳까지다. 같은 [clientMessageId]로 다시 보내도 한 번만 간다.
  /// 일부만 갔어도 오류가 아니므로 결과를 봐야 한다.
  Future<List<ShareResult>> share(
    FeedTarget target,
    String clientMessageId, {
    required List<String> roomIds,
    required List<String> friendIds,
    required String content,
  });

  Future<void> delete(FeedTarget target);

  Future<void> report(FeedTarget target, ReportReason reason);

  Future<void> blockAuthor(FeedTarget target);

  Future<FeedProfile> getProfile(String memberId);

  Future<void> blockMember(String memberId);

  Future<int> getFriendCount();

  Future<void> requestFriend(String memberId);

  Future<void> acceptFriend(String memberId);

  /// 요청을 거두거나 친구를 끊는다.
  Future<void> removeFriend(String memberId);

  /// 이 친구와 대화할 채팅방의 id를 돌려준다.
  Future<String> openChat(String memberId);
}
