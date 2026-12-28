import '../../../auth/domain/entities/avatar.dart';

/// 이번 학기에 듣는 과목 하나의 채팅방. [roomId]는 내가 들어가 있을 때만 있다.
typedef CourseChat = ({String courseNumber, String section, String name, int memberCount, String? roomId});

/// left는 이 방에서 나갔던 학생이다. 초대 링크로만 다시 들어온다.
enum CandidateState { invitable, joined, left }

/// 팀 채팅방이나 약속에 부를 학생.
class Candidate {
  const Candidate({
    required this.memberId,
    required this.name,
    required this.about,
    required this.avatar,
    required this.state,
  });

  final String memberId;
  final String name;

  /// "컴퓨터공학과 · 23학번".
  final String about;
  final ProfileFace avatar;
  final CandidateState state;
}

typedef CandidateGroup = ({String name, List<Candidate> members});

/// 친구와, 과목 채팅방과 팀 채팅방마다 함께 있는 학생. 한 학생이 여러 곳에 나올 수 있다.
/// 팀 채팅방에 부를 때는 [teams]가 비어 있다.
typedef Candidates = ({List<Candidate> friends, List<CandidateGroup> courses, List<CandidateGroup> teams});

/// [path]는 웹 주소 뒤에 붙는다. [renewable]이면 내가 방장이라 새 링크로 바꿀 수 있다.
typedef InviteLink = ({String path, bool renewable});

/// 초대 링크를 연 학생에게 보이는 방. [roomId]는 이미 들어가 있을 때만 있다.
typedef Invitation = ({String name, int memberCount, String? roomId});
