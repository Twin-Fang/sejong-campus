import '../entities/group_chat.dart';

/// 과목 채팅방과 팀 채팅방에 들어가고 부르는 일. 대화는 ChatRepository가 한다. 실패하면 AppException을 던진다.
abstract interface class GroupChatRepository {
  Future<List<CourseChat>> getCourseChats();

  /// 들어가고 대화할 채팅방의 id를 준다.
  Future<String> enterCourseChat(CourseChat chat);

  /// 만들고 들어간다. 돌려주는 것은 채팅방의 id다.
  Future<String> createTeam(String name, List<String> memberIds);

  /// 부를 수 있는 학생. 만들기 전이면 [roomId]가 null이다.
  Future<Candidates> getCandidates(String? roomId);

  Future<void> invite(String roomId, List<String> memberIds);

  Future<InviteLink> getInviteLink(String roomId);

  /// 전에 보낸 링크로는 들어올 수 없게 된다.
  Future<InviteLink> renewInviteLink(String roomId);

  Future<Invitation> getInvitation(String code);

  Future<String> join(String code);
}
