import '../../../auth/domain/entities/avatar.dart';
import '../../../friend/data/models/friend_models.dart';
import '../../domain/entities/group_chat.dart';

/// 서버의 TeamCandidatesResponse와 MeetCandidatesResponse. 팀 채팅방 묶음은 약속에만 있다.
Candidates candidatesFromJson(Map<String, dynamic> json) => (
  friends: _candidates(json['friends']),
  courses: [
    for (final course in (json['courses'] as List).cast<Map<String, dynamic>>())
      (name: '${course['name']} ${course['section']}분반', members: _candidates(course['members'])),
  ],
  teams: [
    for (final team in (json['teams'] as List? ?? const []).cast<Map<String, dynamic>>())
      (name: team['name'] as String, members: _candidates(team['members'])),
  ],
);

List<Candidate> _candidates(Object? rows) => [
  for (final row in (rows! as List).cast<Map<String, dynamic>>())
    Candidate(
      memberId: row['memberId'] as String,
      name: row['name'] as String,
      about: studentAbout(row),
      avatar: faceOf(row['avatar'], row['photoUrl']),
      state: CandidateState.values.byName((row['state'] as String).toLowerCase()),
    ),
];
