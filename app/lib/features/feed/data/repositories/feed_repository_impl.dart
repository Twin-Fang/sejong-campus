import 'dart:typed_data';

import '../../../community/data/models/community_models.dart';
import '../../../community/domain/entities/moderation.dart';
import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/feed_comment.dart';
import '../../domain/entities/feed_post.dart';
import '../../domain/entities/feed_profile.dart';
import '../../domain/entities/story.dart';
import '../../domain/entities/story_sticker.dart';
import '../../domain/repositories/feed_repository.dart';
import '../datasources/feed_remote_data_source.dart';
import '../models/feed_models.dart';

class FeedRepositoryImpl implements FeedRepository {
  const FeedRepositoryImpl(this._remote);

  final FeedRemoteDataSource _remote;

  @override
  Future<FeedPage> getPosts({String? cursor, int size = 10}) => _page('/feed/posts', cursor, size);

  @override
  Future<FeedPage> getMemberPosts(String memberId, {String? cursor, int size = 30}) =>
      _page('${_member(memberId)}/posts', cursor, size);

  @override
  Future<FeedPage> getSavedPosts({String? cursor, int size = 30}) => _page('/feed/posts/saved', cursor, size);

  Future<FeedPage> _page(String path, String? cursor, int size) =>
      guardRequest(() async => feedPageFromJson(await _remote.getOne(path, {'cursor': ?cursor, 'size': size})));

  @override
  Future<FeedPost> getPost(String id) => guardRequest(() async => feedPostFromJson(await _remote.getOne(_post(id))));

  @override
  Future<Uint8List> getPhoto(String path) => guardRequest(() => _remote.getPhoto(path));

  @override
  Future<String> uploadPhoto(Uint8List bytes, {required bool story}) =>
      guardRequest(() async => (await _remote.upload(story ? 'STORY_IMAGE' : 'FEED_IMAGE', bytes))['id'] as String);

  @override
  Future<void> createPost(
    List<String> photoIds,
    String content,
    FeedRatio ratio,
    FeedAudience audience, {
    String? accountId,
  }) => guardRequest(
    () => _remote.post('/feed/posts', {
      'photoIds': photoIds,
      'content': content,
      'ratio': _code(ratio),
      'audience': _code(audience),
      'accountId': accountId,
    }),
  );

  @override
  Future<void> updatePost(String id, String content, FeedAudience audience) =>
      guardRequest(() => _remote.put(_post(id), {'content': content, 'audience': _code(audience)}));

  @override
  Future<void> setLike(FeedTarget target, {required bool liked}) => _switch('${_target(target)}/like', liked);

  @override
  Future<void> setSaved(String postId, {required bool saved}) => _switch('${_post(postId)}/save', saved);

  Future<void> _switch(String path, bool on) => guardRequest(() => on ? _remote.put(path) : _remote.delete(path));

  @override
  Future<List<FeedComment>> getComments(String postId) =>
      guardRequest(() async => listFromJson(await _remote.getList('${_post(postId)}/comments'), feedCommentFromJson));

  @override
  Future<void> createComment(String postId, String content, {String? parentId, String? accountId}) => guardRequest(
    () => _remote.post('${_post(postId)}/comments', {'parentId': parentId, 'content': content, 'accountId': accountId}),
  );

  @override
  Future<void> updateComment(String id, String content) =>
      guardRequest(() => _remote.put('/feed/comments/$id', {'content': content}));

  @override
  Future<List<StoryGroup>> getStories() =>
      guardRequest(() async => listFromJson(await _remote.getList('/stories'), storyGroupFromJson));

  @override
  Future<void> createStory(
    String photoId,
    String content,
    FeedAudience audience, {
    String? accountId,
    required List<StickerDraft> stickers,
  }) => guardRequest(
    () => _remote.post('/stories', {
      'photoId': photoId,
      'content': content,
      'audience': _code(audience),
      'accountId': accountId,
      'stickers': [for (final sticker in stickers) stickerToJson(sticker)],
    }),
  );

  @override
  Future<void> viewStory(String id) => guardRequest(() => _remote.put('/stories/$id/view'));

  @override
  Future<List<StoryViewer>> getViewers(String storyId) =>
      guardRequest(() async => listFromJson(await _remote.getList('/stories/$storyId/viewers'), storyViewerFromJson));

  @override
  Future<StorySticker> answerSticker(String storyId, String stickerId, int? value) => guardRequest(
    () async =>
        storyStickerFromJson(await _remote.putOne('${_sticker(storyId, stickerId)}/answer', {'value': ?value}))!,
  );

  @override
  Future<StorySticker> cancelReaction(String storyId, String stickerId) => guardRequest(
    () async => storyStickerFromJson(await _remote.deleteOne('${_sticker(storyId, stickerId)}/answer'))!,
  );

  @override
  Future<void> answerQuestion(String storyId, String stickerId, String content) =>
      guardRequest(() => _remote.send('${_sticker(storyId, stickerId)}/answers', {'content': content}));

  @override
  Future<List<StickerAnswer>> getStickerAnswers(String storyId, String stickerId) => guardRequest(
    () async => listFromJson(await _remote.getList('${_sticker(storyId, stickerId)}/answers'), stickerAnswerFromJson),
  );

  @override
  Future<void> removeMention(String storyId, String stickerId) =>
      guardRequest(() => _remote.delete('${_sticker(storyId, stickerId)}/mention'));

  @override
  Future<String> replyStory(String id, String clientMessageId, String content) => guardRequest(
    () async =>
        (await _remote.post('/stories/$id/reply', {'clientMessageId': clientMessageId, 'content': content}))['id']
            as String,
  );

  @override
  Future<List<ShareResult>> share(
    FeedTarget target,
    String clientMessageId, {
    required List<String> roomIds,
    required List<String> friendIds,
    required String content,
  }) => guardRequest(() async {
    final answer = await _remote.post('${_target(target)}/share', {
      'clientMessageId': clientMessageId,
      'roomIds': roomIds,
      'friendIds': friendIds,
      'content': content,
    });
    return listFromJson(
      answer['results'] as List,
      (result) => (
        placeId: (result['roomId'] ?? result['friendId']) as String,
        sent: result['sent'] as bool,
        message: result['message'] as String?,
      ),
    );
  });

  @override
  Future<void> delete(FeedTarget target) => guardRequest(() => _remote.delete(_target(target)));

  @override
  Future<void> report(FeedTarget target, ReportReason reason) =>
      guardRequest(() => _remote.put('${_target(target)}/report', {'reason': reason.code}));

  @override
  Future<void> blockAuthor(FeedTarget target) => guardRequest(() => _remote.put('${_target(target)}/block'));

  @override
  Future<FeedProfile> getProfile(String memberId) =>
      guardRequest(() async => feedProfileFromJson(await _remote.getOne(_member(memberId))));

  @override
  Future<void> blockMember(String memberId) => guardRequest(() => _remote.put('${_member(memberId)}/block'));

  @override
  Future<int> getFriendCount() => guardRequest(() async => (await _remote.getList('/friends')).length);

  @override
  Future<void> requestFriend(String memberId) =>
      guardRequest(() => _remote.post('/friends/requests', {'memberId': memberId}));

  @override
  Future<void> acceptFriend(String memberId) => guardRequest(() => _remote.put('/friends/requests/$memberId/accept'));

  @override
  Future<void> removeFriend(String memberId) => guardRequest(() => _remote.delete('/friends/$memberId'));

  @override
  Future<String> openChat(String memberId) =>
      guardRequest(() async => (await _remote.post('/friends/$memberId/chat'))['id'] as String);

  // 글과 학생의 id는 주소에서 올 수 있다
  String _post(String id) => '/feed/posts/${Uri.encodeComponent(id)}';

  String _member(String id) => '/feed/members/${Uri.encodeComponent(id)}';

  String _sticker(String storyId, String stickerId) => '/stories/$storyId/stickers/$stickerId';

  String _target(FeedTarget target) => switch (target.kind) {
    FeedTargetKind.post => _post(target.id),
    FeedTargetKind.comment => '/feed/comments/${target.id}',
    FeedTargetKind.story => '/stories/${target.id}',
    FeedTargetKind.answer => '/stories/answers/${target.id}',
  };

  String _code(Enum value) => value.name.toUpperCase();
}
