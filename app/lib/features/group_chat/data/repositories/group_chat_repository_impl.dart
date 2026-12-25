import '../../../auth/domain/entities/avatar.dart';
import '../../../friend/data/models/friend_models.dart';
import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/group_chat.dart';
import '../../domain/repositories/group_chat_repository.dart';
import '../datasources/group_chat_remote_data_source.dart';

class GroupChatRepositoryImpl implements GroupChatRepository {
  const GroupChatRepositoryImpl(this._remote);

  final GroupChatRemoteDataSource _remote;

  @override
  Future<List<CourseChat>> getCourseChats() => guardRequest(
    () async => [
      for (final row in (await _remote.getCourseChats()).cast<Map<String, dynamic>>())
        (
          courseNumber: row['courseNumber'] as String,
          section: row['section'] as String,
          name: row['name'] as String,
          memberCount: row['memberCount'] as int,
          roomId: row['roomId'] as String?,
        ),
    ],
  );

  @override
  Future<String> enterCourseChat(CourseChat chat) => guardRequest(
    () async => _id(await _remote.enterCourseChat({'courseNumber': chat.courseNumber, 'section': chat.section})),
  );

  @override
  Future<String> createTeam(String name, List<String> memberIds) =>
      guardRequest(() async => _id(await _remote.postTeam('', {'name': name, 'memberIds': memberIds})));

  @override
  Future<Candidates> getCandidates(String? roomId) => guardRequest(() async {
    final json = await _remote.getTeam('/candidates', {'roomId': ?roomId});
    return (
      friends: _candidates(json['friends']),
      courses: [
        for (final course in (json['courses'] as List).cast<Map<String, dynamic>>())
          (name: '${course['name']} ${course['section']}분반', members: _candidates(course['members'])),
      ],
    );
  });

  @override
  Future<void> invite(String roomId, List<String> memberIds) =>
      guardRequest(() => _remote.invite(Uri.encodeComponent(roomId), memberIds));

  @override
  Future<InviteLink> getInviteLink(String roomId) =>
      guardRequest(() async => _link(await _remote.getTeam(_invite(roomId))));

  @override
  Future<InviteLink> renewInviteLink(String roomId) =>
      guardRequest(() async => _link(await _remote.postTeam(_invite(roomId))));

  @override
  Future<Invitation> getInvitation(String code) => guardRequest(() async {
    final json = await _remote.getTeam(_invitation(code));
    return (name: json['name'] as String, memberCount: json['memberCount'] as int, roomId: json['roomId'] as String?);
  });

  @override
  Future<String> join(String code) => guardRequest(() async => _id(await _remote.postTeam(_invitation(code))));

  String _id(Map<String, dynamic> json) => json['id'] as String;

  // 방의 id와 초대 코드는 주소에서 올 수 있다
  String _invite(String roomId) => '/${Uri.encodeComponent(roomId)}/invite-link';

  String _invitation(String code) => '/invitations/${Uri.encodeComponent(code)}';

  InviteLink _link(Map<String, dynamic> json) => (path: json['path'] as String, renewable: json['renewable'] as bool);

  List<Candidate> _candidates(Object? rows) => [
    for (final row in (rows! as List).cast<Map<String, dynamic>>())
      Candidate(
        memberId: row['memberId'] as String,
        name: row['name'] as String,
        about: studentAbout(row),
        avatar: Avatar.of(row['avatar']),
        state: CandidateState.values.byName((row['state'] as String).toLowerCase()),
      ),
  ];
}
