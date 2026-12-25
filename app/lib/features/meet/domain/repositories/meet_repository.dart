import '../../../group_chat/domain/entities/group_chat.dart';
import '../entities/meet.dart';

/// 되는 시간을 모아 약속 시간을 정하는 방. 실패하면 AppException을 던진다.
abstract interface class MeetRepository {
  Future<Meets> getMeets();

  Future<Meet> getMeet(String id);

  /// 만든 방의 id를 준다.
  Future<String> create(String name, MeetTable table);

  /// 시간을 정한 뒤에는 이름만 바꿀 수 있다.
  Future<void> update(String id, String name, MeetTable table);

  Future<void> delete(String id);

  /// 내가 되는 칸을 통째로 바꾼다. 비어 있으면 되는 시간이 없다는 뜻이다.
  Future<void> saveSlots(String id, Iterable<String> slots);

  Future<void> confirm(String id, MeetTime time);

  /// 정한 시간을 풀어 참여한 사람이 다시 고칠 수 있게 한다.
  Future<void> reopen(String id);

  Future<Candidates> getCandidates(String id);

  Future<void> invite(String id, List<String> memberIds);

  Future<void> leave(String id);

  Future<MeetInvitation> getInvitation(String code);

  /// 들어간 방의 id를 준다.
  Future<String> join(String code);
}
