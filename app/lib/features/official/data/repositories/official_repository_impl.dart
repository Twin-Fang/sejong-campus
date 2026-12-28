import '../../../auth/domain/entities/avatar.dart';
import '../../../community/data/models/community_models.dart' show listFromJson;
import '../../../community/domain/entities/moderation.dart';
import '../../../event/data/models/event_models.dart';
import '../../../event/domain/entities/event.dart';
import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/official.dart';
import '../../domain/repositories/official_repository.dart';
import '../datasources/official_remote_data_source.dart';
import '../models/official_models.dart';

class OfficialRepositoryImpl implements OfficialRepository {
  const OfficialRepositoryImpl(this._remote);

  final OfficialRemoteDataSource _remote;

  @override
  Future<List<OfficialAccount>> getMine() =>
      guardRequest(() async => listFromJson(await _remote.getList('/mine'), officialAccountFromJson));

  @override
  Future<OfficialProfile> getProfile(String id) =>
      guardRequest(() async => officialProfileFromJson(await _remote.getOne(_path(id))));

  @override
  Future<void> update(String id, String introduction, String? logoFileId) =>
      guardRequest(() => _remote.put(_path(id), {'introduction': introduction, 'logoFileId': logoFileId}));

  @override
  Future<List<EventSummary>> getEvents(String id) =>
      guardRequest(() async => listFromJson(await _remote.getList('${_path(id)}/events'), eventSummaryFromJson));

  @override
  Future<void> setFollowing(String id, {required bool following}) =>
      guardRequest(() => following ? _remote.put('${_path(id)}/follow') : _remote.delete('${_path(id)}/follow'));

  @override
  Future<void> setNotified(String id, {required bool notified}) =>
      guardRequest(() => _remote.put('${_path(id)}/follow/notified', {'notified': notified}));

  @override
  Future<void> report(String id, ReportReason reason) =>
      guardRequest(() => _remote.put('${_path(id)}/report', {'reason': reason.code}));

  @override
  Future<void> block(String id) => guardRequest(() => _remote.put('${_path(id)}/block'));

  @override
  Future<List<OfficialOperator>> getOperators(String id) =>
      guardRequest(() async => listFromJson(await _remote.getList(_operators(id)), officialOperatorFromJson));

  @override
  Future<OfficialCandidate> findCandidate(String id, String studentId) => guardRequest(() async {
    final json = await _remote.getOne('${_path(id)}/candidate', {'studentId': studentId});
    return (
      studentId: studentId,
      name: json['name'] as String,
      major: json['major'] as String?,
      avatar: faceOf(json['avatar'], json['photoUrl']),
    );
  });

  @override
  Future<void> addOperator(String id, String studentId) =>
      guardRequest(() => _remote.post(_operators(id), {'studentId': studentId}));

  @override
  Future<void> removeOperator(String id, String memberId) =>
      guardRequest(() => _remote.delete('${_operators(id)}/$memberId'));

  @override
  Future<void> resign(String id) => guardRequest(() => _remote.delete('${_operators(id)}/me'));

  @override
  Future<void> changeLeader(String id, String memberId) =>
      guardRequest(() => _remote.put('${_path(id)}/leader/$memberId'));

  // 계정의 번호는 알림과 주소에서 올 수 있다
  String _path(String id) => '/${Uri.encodeComponent(id)}';

  String _operators(String id) => '${_path(id)}/operators';
}
