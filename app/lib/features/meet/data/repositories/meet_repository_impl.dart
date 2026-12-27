import '../../../group_chat/data/models/candidate_models.dart';
import '../../../group_chat/domain/entities/group_chat.dart';
import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/meet.dart';
import '../../domain/repositories/meet_repository.dart';
import '../datasources/meet_remote_data_source.dart';
import '../models/meet_models.dart';

class MeetRepositoryImpl implements MeetRepository {
  const MeetRepositoryImpl(this._remote);

  final MeetRemoteDataSource _remote;

  @override
  Future<Meets> getMeets() => guardRequest(() async => meetsFromJson(await _remote.get('')));

  @override
  Future<Meet> getMeet(String id) => guardRequest(() async => meetFromJson(await _remote.get(_meet(id))));

  @override
  Future<String> create(String name, MeetTable table) => guardRequest(() => _remote.postForId('', _body(name, table)));

  @override
  Future<void> update(String id, String name, MeetTable table) =>
      guardRequest(() => _remote.put(_meet(id), _body(name, table)));

  @override
  Future<void> delete(String id) => guardRequest(() => _remote.delete(_meet(id)));

  @override
  Future<void> saveSlots(String id, Iterable<String> slots) => guardRequest(
    () => _remote.put('${_meet(id)}/slots', {
      'slots': [...slots],
    }),
  );

  @override
  Future<void> confirm(String id, MeetTime time) => guardRequest(
    () => _remote.put('${_meet(id)}/confirmation', {
      'date': time.date,
      'startTime': time.startTime,
      'endTime': time.endTime,
    }),
  );

  @override
  Future<void> reopen(String id) => guardRequest(() => _remote.delete('${_meet(id)}/confirmation'));

  @override
  Future<Candidates> getCandidates(String id) =>
      guardRequest(() async => candidatesFromJson(await _remote.get('${_meet(id)}/candidates')));

  @override
  Future<void> invite(String id, List<String> memberIds) =>
      guardRequest(() => _remote.post('${_meet(id)}/members', {'memberIds': memberIds}));

  @override
  Future<void> leave(String id) => guardRequest(() => _remote.delete('${_meet(id)}/members/me'));

  @override
  Future<MeetInvitation> getInvitation(String code) =>
      guardRequest(() async => meetInvitationFromJson(await _remote.get(_invitation(code))));

  @override
  Future<String> join(String code) => guardRequest(() => _remote.postForId(_invitation(code)));

  // 방의 id와 초대 코드는 주소에서 올 수 있다
  String _meet(String id) => '/${Uri.encodeComponent(id)}';

  String _invitation(String code) => '/invitations/${Uri.encodeComponent(code)}';

  Map<String, Object?> _body(String name, MeetTable table) => {
    'name': name,
    'dates': table.dates,
    'startTime': table.startTime,
    'endTime': table.endTime,
  };
}
