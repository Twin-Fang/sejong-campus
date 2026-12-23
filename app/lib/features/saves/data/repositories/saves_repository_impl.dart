import '../../../notice/data/models/notice_model.dart';
import '../../../notice/data/repositories/guard_request.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../domain/repositories/saves_repository.dart';
import '../datasources/saves_remote_data_source.dart';

class SavesRepositoryImpl implements SavesRepository {
  const SavesRepositoryImpl(this._remote);

  final SavesRemoteDataSource _remote;

  @override
  Future<List<Notice>> getSaves() => guardRequest(
    () async => [for (final row in await _remote.getSaves()) noticeFromJson(row['notice'] as Map<String, dynamic>)],
  );

  @override
  Future<void> save(String id) => guardRequest(() => _remote.putSave(id));

  @override
  Future<void> unsave(String id) => guardRequest(() => _remote.deleteSave(id));
}
