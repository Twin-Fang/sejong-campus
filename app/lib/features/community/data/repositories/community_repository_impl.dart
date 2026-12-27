import 'dart:typed_data';

import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/attachment.dart';
import '../../domain/entities/comment.dart';
import '../../domain/entities/community_notification.dart';
import '../../domain/entities/moderation.dart';
import '../../domain/entities/paged.dart';
import '../../domain/entities/post.dart';
import '../../domain/repositories/community_repository.dart';
import '../datasources/community_remote_data_source.dart';
import '../models/community_models.dart';

// 웹처럼 내 글과 내 댓글은 최근 100개까지 보인다. 서버가 한 번에 주는 가장 큰 수다
const _mineSize = {'size': 100};

class CommunityRepositoryImpl implements CommunityRepository {
  const CommunityRepositoryImpl(this._remote);

  final CommunityRemoteDataSource _remote;

  @override
  Future<void> consent() => guardRequest(() => _remote.put('/consent'));

  @override
  Future<List<Board>> getBoards() =>
      guardRequest(() async => listFromJson(await _remote.getList('/boards'), boardFromJson));

  @override
  Future<Paged<PostSummary>> getPosts({
    String? space,
    String? boardId,
    String query = '',
    int page = 0,
    int size = pageSize,
  }) => guardRequest(() async {
    final json = await _remote.getOne('/posts', {
      'space': ?space,
      'boardId': ?boardId,
      if (query.isNotEmpty) 'query': query,
      'page': page,
      'size': size,
    });
    return pagedFromJson(json, postSummaryFromJson, pages: (page + 1) * size ~/ pageSize);
  });

  @override
  Future<List<PostSummary>> getSimilarPosts({String? space, String? boardId, required String query}) => guardRequest(
    () async => listFromJson(
      await _remote.getList('/posts/similar', {'space': ?space, 'boardId': ?boardId, 'query': query}),
      postSummaryFromJson,
    ),
  );

  @override
  Future<List<PostSummary>> getPopularPosts({String? space, String? excludeId}) => guardRequest(
    () async => listFromJson(
      await _remote.getList('/posts/popular', {'space': ?space, 'excludeId': ?excludeId}),
      postSummaryFromJson,
    ),
  );

  @override
  Future<List<PostSummary>> getMyPosts() => guardRequest(
    () async => listFromJson((await _remote.getOne('/posts/mine', _mineSize))['content'] as List, postSummaryFromJson),
  );

  @override
  Future<List<PostSummary>> getScraps() => guardRequest(
    () async =>
        listFromJson((await _remote.getOne('/posts/scraps', _mineSize))['content'] as List, postSummaryFromJson),
  );

  @override
  Future<Post> getPost(String id) => guardRequest(() async => postFromJson(await _remote.getOne(_post(id))));

  @override
  Future<String> createPost(PostDraft draft, AuthorDisplay display) => guardRequest(() async {
    final created = await _remote.post('/posts', {..._body(draft), 'authorDisplay': _code(display)});
    return created['id'] as String;
  });

  @override
  Future<void> updatePost(String id, PostDraft draft) => guardRequest(() => _remote.put(_post(id), _body(draft)));

  @override
  Future<Attachment> uploadFile(String name, Uint8List bytes) =>
      guardRequest(() async => attachmentFromJson(await _remote.upload(name, bytes)));

  @override
  Future<Uint8List> getFile(String? postId, String id) => guardRequest(
    () => postId == null ? _remote.getUploaded(id) : _remote.getFile('${_post(postId)}/files/$id/content'),
  );

  @override
  Future<List<Comment>> getComments(String postId) =>
      guardRequest(() async => listFromJson(await _remote.getList('${_post(postId)}/comments'), commentFromJson));

  @override
  Future<List<MyComment>> getMyComments() => guardRequest(
    () async => listFromJson((await _remote.getOne('/comments/mine', _mineSize))['content'] as List, myCommentFromJson),
  );

  @override
  Future<void> createComment(String postId, String content, AuthorDisplay display, {String? parentId}) => guardRequest(
    () => _remote.post('${_post(postId)}/comments', {
      'parentId': parentId,
      'content': content,
      'authorDisplay': _code(display),
    }),
  );

  @override
  Future<void> updateComment(String id, String content) =>
      guardRequest(() => _remote.put('/comments/$id', {'content': content}));

  @override
  Future<void> delete(CommunityTarget target) => guardRequest(() => _remote.delete(_target(target)));

  @override
  Future<void> setLike(CommunityTarget target, {required bool liked}) => guardRequest(() {
    final path = '${_target(target)}/like';
    return liked ? _remote.put(path) : _remote.delete(path);
  });

  @override
  Future<void> setScrap(String postId, {required bool scrapped}) => guardRequest(() {
    final path = '${_post(postId)}/scrap';
    return scrapped ? _remote.put(path) : _remote.delete(path);
  });

  @override
  Future<void> report(CommunityTarget target, ReportReason reason) =>
      guardRequest(() => _remote.put('${_target(target)}/report', {'reason': reason.code}));

  @override
  Future<void> blockAuthor(CommunityTarget target) => guardRequest(() => _remote.put('${_target(target)}/block'));

  @override
  Future<List<BlockedStudent>> getBlocks() =>
      guardRequest(() async => listFromJson(await _remote.getList('/blocks'), blockedStudentFromJson));

  @override
  Future<void> unblock(String id) => guardRequest(() => _remote.delete('/blocks/$id'));

  @override
  Future<Paged<CommunityNotification>> getNotifications({int page = 0, int size = pageSize}) => guardRequest(() async {
    final json = await _remote.getOne('/notifications', {'page': page, 'size': size});
    return pagedFromJson(json, notificationFromJson, pages: (page + 1) * size ~/ pageSize);
  });

  @override
  Future<int> getUnreadCount() =>
      guardRequest(() async => (await _remote.getOne('/notifications/unread-count'))['count'] as int);

  @override
  Future<void> readNotification(String id) => guardRequest(() => _remote.put('/notifications/$id/read'));

  @override
  Future<void> readAllNotifications() => guardRequest(() => _remote.put('/notifications/read'));

  // 글의 id는 주소에서 올 수 있다
  String _post(String id) => '/posts/${Uri.encodeComponent(id)}';

  String _target(CommunityTarget target) => switch (target.kind) {
    TargetKind.post => _post(target.id),
    TargetKind.comment => '/comments/${target.id}',
  };

  Map<String, Object?> _body(PostDraft draft) => {
    'boardId': draft.boardId,
    'title': draft.title,
    'content': draft.content,
    'fileIds': draft.fileIds,
  };

  String _code(Enum value) => value.name.toUpperCase();
}
