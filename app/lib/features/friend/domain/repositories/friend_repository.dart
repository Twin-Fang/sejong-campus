import '../entities/friend.dart';

/// 친구 요청과 친구 사이. 실패하면 AppException을 던진다.
abstract interface class FriendRepository {
  Future<List<Friend>> getFriends();

  Future<FriendRequests> getRequests();

  /// 학번이나 이름의 전체가 같은 학생.
  Future<List<Friend>> search(String keyword);

  /// 요청을 보낸다. 상대가 먼저 요청했으면 바로 친구가 된다.
  Future<Friend> request(String memberId);

  Future<Friend> accept(String memberId);

  /// 받은 요청을 거절하거나, 보낸 요청을 거두거나, 친구를 끊는다.
  Future<void> remove(String memberId);

  Future<void> block(String memberId);

  /// 친구와 대화할 채팅방의 id를 준다.
  Future<String> openChat(String memberId);

  /// 10분 동안 쓰는 내 QR.
  Future<FriendCode> createCode();

  /// 누구의 QR인지.
  Future<Friend> getCodeOwner(String code);

  /// QR의 주인과 바로 친구가 된다.
  Future<Friend> addByCode(String code);
}
