import 'dart:typed_data';

import '../entities/attachment.dart';
import '../entities/comment.dart';
import '../entities/community_notification.dart';
import '../entities/moderation.dart';
import '../entities/paged.dart';
import '../entities/post.dart';

/// 학생 커뮤니티. 실패하면 AppException을 던진다.
abstract interface class CommunityRepository {
  /// 이용 규칙과 공개되는 항목에 동의한다.
  Future<void> consent();

  Future<List<Board>> getBoards();

  /// 최신순. [space]와 [boardId]가 null이면 그 조건을 걸지 않고, [query]가 비었으면 검색하지 않는다.
  Future<Paged<PostSummary>> getPosts({String? space, String? boardId, String query, int page, int size});

  /// 글자로는 맞지 않지만 뜻이 비슷한 글. 가까운 순서로 10개까지이고, AI가 답하지 못하면 비어 있다.
  Future<List<PostSummary>> getSimilarPosts({String? space, String? boardId, required String query});

  /// 최근 7일의 인기 글을 최대 3개 준다. [space]가 null이면 모든 공간이고, [excludeId]는 뺄 글이다.
  Future<List<PostSummary>> getPopularPosts({String? space, String? excludeId});

  Future<List<PostSummary>> getMyPosts();

  /// 내가 스크랩한 글. 최근에 스크랩한 순서다.
  Future<List<PostSummary>> getScraps();

  Future<Post> getPost(String id);

  /// 올린 글의 id를 돌려준다.
  Future<String> createPost(PostDraft draft, AuthorDisplay display);

  Future<void> updatePost(String id, PostDraft draft);

  /// 글에 붙이려고 먼저 올린다. 붙이지 않은 파일은 서버가 하루 뒤에 지운다.
  Future<Attachment> uploadFile(String name, Uint8List bytes);

  /// 붙인 파일의 내용. [postId]가 null이면 내가 올린 파일이다.
  Future<Uint8List> getFile(String? postId, String id);

  Future<List<Comment>> getComments(String postId);

  Future<List<MyComment>> getMyComments();

  /// [parentId]가 있으면 그 댓글의 답글이다.
  Future<void> createComment(String postId, String content, AuthorDisplay display, {String? parentId});

  Future<void> updateComment(String id, String content);

  Future<void> delete(CommunityTarget target);

  Future<void> setLike(CommunityTarget target, {required bool liked});

  Future<void> setScrap(String postId, {required bool scrapped});

  Future<void> report(CommunityTarget target, ReportReason reason);

  Future<void> blockAuthor(CommunityTarget target);

  Future<List<BlockedStudent>> getBlocks();

  Future<void> unblock(String id);

  Future<Paged<CommunityNotification>> getNotifications({int page, int size});

  Future<int> getUnreadCount();

  Future<void> readNotification(String id);

  Future<void> readAllNotifications();
}
