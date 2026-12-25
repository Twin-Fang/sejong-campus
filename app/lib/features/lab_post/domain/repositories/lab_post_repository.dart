import '../../../community/domain/entities/paged.dart';
import '../../../community/domain/entities/post.dart';
import '../entities/lab_post.dart';

/// 연구실 모집 글. 지우기, 댓글, 좋아요, 신고는 커뮤니티 글의 것을 쓴다. 실패하면 AppException을 던진다.
abstract interface class LabPostRepository {
  Future<Paged<LabPost>> getPosts(LabPostFilter filter, {required int page, required int size});

  /// 글자로는 맞지 않지만 뜻이 비슷한 글. 가까운 순서로 10개까지이고, AI가 답하지 못하면 비어 있다.
  Future<List<LabPost>> getSimilarPosts(LabPostFilter filter);

  Future<LabPostDetail> getPost(String id);

  /// 올린 글의 id를 돌려준다.
  Future<String> create(LabPostDraft draft, AuthorDisplay display);

  Future<void> update(String id, LabPostDraft draft);
}
