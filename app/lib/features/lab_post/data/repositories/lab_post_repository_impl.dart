import '../../../community/data/models/community_models.dart';
import '../../../community/domain/entities/paged.dart';
import '../../../community/domain/entities/post.dart';
import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/lab_post.dart';
import '../../domain/repositories/lab_post_repository.dart';
import '../datasources/lab_post_remote_data_source.dart';
import '../models/lab_post_models.dart';

class LabPostRepositoryImpl implements LabPostRepository {
  const LabPostRepositoryImpl(this._remote);

  final LabPostRemoteDataSource _remote;

  @override
  Future<Paged<LabPost>> getPosts(LabPostFilter filter, {required int page, required int size}) =>
      guardRequest(() async {
        final json = await _remote.getPosts({..._conditions(filter), 'page': page, 'size': size});
        return pagedFromJson(json, labPostFromJson, pages: (page + 1) * size ~/ pageSize);
      });

  @override
  Future<List<LabPost>> getSimilarPosts(LabPostFilter filter) =>
      guardRequest(() async => listFromJson(await _remote.getSimilar(_conditions(filter)), labPostFromJson));

  Map<String, Object?> _conditions(LabPostFilter filter) => {
    if (filter.query.isNotEmpty) 'query': filter.query,
    if (filter.department.isNotEmpty) 'department': filter.department,
    'target': ?filter.target?.name.toUpperCase(),
    'type': ?filter.type?.name.toUpperCase(),
    'professorKey': ?filter.professorId,
    if (filter.openOnly) 'openOnly': true,
  };

  @override
  Future<LabPostDetail> getPost(String id) =>
      guardRequest(() async => labPostDetailFromJson(await _remote.getPost(id)));

  @override
  Future<String> create(LabPostDraft draft, AuthorDisplay display) =>
      guardRequest(() async => (await _remote.create(labPostDraftToJson(draft, display)))['id'] as String);

  @override
  Future<void> update(String id, LabPostDraft draft) =>
      guardRequest(() => _remote.update(id, labPostDraftToJson(draft)));
}
