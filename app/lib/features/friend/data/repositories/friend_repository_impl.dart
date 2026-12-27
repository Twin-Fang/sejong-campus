import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/friend.dart';
import '../../domain/repositories/friend_repository.dart';
import '../datasources/friend_remote_data_source.dart';
import '../models/friend_models.dart';

typedef _Json = Map<String, dynamic>;

class FriendRepositoryImpl implements FriendRepository {
  const FriendRepositoryImpl(this._remote);

  final FriendRemoteDataSource _remote;

  @override
  Future<List<Friend>> getFriends() => guardRequest(() async => friendsFromJson(await _remote.get<List<dynamic>>('')));

  @override
  Future<FriendRequests> getRequests() => guardRequest(() async {
    final json = await _remote.get<_Json>('/requests');
    return (received: friendsFromJson(json['received']), sent: friendsFromJson(json['sent']));
  });

  @override
  Future<List<Friend>> search(String keyword) =>
      guardRequest(() async => friendsFromJson(await _remote.post<List<dynamic>>('/search', {'keyword': keyword})));

  @override
  Future<Friend> request(String memberId) =>
      guardRequest(() async => friendFromJson(await _remote.post<_Json>('/requests', {'memberId': memberId})));

  @override
  Future<Friend> accept(String memberId) => guardRequest(() async => friendFromJson(await _remote.accept(memberId)));

  @override
  Future<void> remove(String memberId) => guardRequest(() => _remote.remove(memberId));

  @override
  Future<void> block(String memberId) => guardRequest(() => _remote.block(memberId));

  @override
  Future<String> openChat(String memberId) =>
      guardRequest(() async => (await _remote.post<_Json>('/$memberId/chat'))['id'] as String);

  @override
  Future<FriendCode> createCode() => guardRequest(() async {
    final json = await _remote.post<_Json>('/codes');
    return (path: json['path'] as String, expiresAt: DateTime.parse(json['expiresAt'] as String));
  });

  @override
  Future<Friend> getCodeOwner(String code) =>
      guardRequest(() async => friendFromJson(await _remote.get<_Json>(_code(code))));

  @override
  Future<Friend> addByCode(String code) =>
      guardRequest(() async => friendFromJson(await _remote.post<_Json>(_code(code))));

  // QR과 주소에서 온 값이다
  String _code(String code) => '/codes/${Uri.encodeComponent(code)}';
}
