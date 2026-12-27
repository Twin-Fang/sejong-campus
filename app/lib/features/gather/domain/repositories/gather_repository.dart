import '../entities/gathering.dart';

/// 같이 하기. 글의 신고와 차단, 이용 동의는 커뮤니티 것을 쓴다. 실패하면 AppException을 던진다.
abstract interface class GatherRepository {
  /// 모집 중인 글. [isSoonFirst]면 때가 가까운 순서, 아니면 새로 올라온 순서다.
  Future<Gatherings> getItems({
    required List<GatherType> types,
    required String query,
    required bool isSoonFirst,
    required int page,
    required int size,
  });

  Future<List<Gathering>> getMine();

  /// 지원하고 기다리는 글도 있다.
  Future<List<Gathering>> getJoined();

  Future<GatherDetail> getItem(String id);

  Future<List<TaxiPlace>> getTaxiPlaces();

  Future<TaxiList> getTaxis(String destination);

  /// 같은 곳으로 앞뒤 30분 안에 떠나는 글. 내 글과 이미 탄 글은 빠진다.
  Future<List<Gathering>> getSimilarTaxis(String destination, DateTime departsAt);

  /// 새 글의 id를 돌려준다.
  Future<String> create(GatherDraft draft);

  Future<void> update(String id, GatherDraft draft);

  /// 모집을 마친다. 다시 열 수 없다.
  Future<void> close(String id);

  Future<void> delete(String id);

  /// 참여하거나 지원한다. 역할이 있는 글이면 [roleId]를, 지원받는 글이면 [message]를 준다.
  Future<void> join(String id, {String? roleId, String? message});

  /// 참여나 지원을 취소한다. 단체 채팅방에서도 나간다.
  Future<void> leave(String id);

  Future<void> select(String id, List<String> applicantIds);

  /// 글쓴이가 함께하는 학생을 내보낸다. 단체 채팅방에서도 나간다. [memberId]는 [GatherMember]의 id다.
  Future<void> removeMember(String id, String memberId);

  /// 내보낸 학생이 이 글에 다시 참여할 수 있게 푼다. [removalId]는 [GatherRemoved]의 id다.
  Future<void> restoreMember(String id, int removalId);

  /// 단체 채팅방을 열고 그 id를 돌려준다. 함께하는 학생만 연다.
  Future<String> openChat(String id);
}
