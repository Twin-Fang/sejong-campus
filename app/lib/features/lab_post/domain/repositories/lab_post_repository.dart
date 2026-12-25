import '../../../community/domain/entities/paged.dart';
import '../../../community/domain/entities/post.dart';
import '../entities/lab_post.dart';

/// 연구실 모집 글. 지우기, 댓글, 좋아요, 신고는 커뮤니티 글의 것을 쓴다. 실패하면 AppException을 던진다.
abstract interface class LabPostRepository {
  Future<Paged<LabPost>> getPosts(LabPostFilter filter, {required int page, required int size});

  Future<LabPostDetail> getPost(String id);

  /// 올린 글의 id를 돌려준다.
  Future<String> create(LabPostDraft draft, AuthorDisplay display);

  Future<void> update(String id, LabPostDraft draft);
}
