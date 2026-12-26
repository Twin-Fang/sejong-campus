import '../../../review/domain/entities/course_review.dart' show Paged;
import '../entities/club_activity.dart';

/// 부원이 함께 보는 공지, 행사, 투표의 약속. 실패하면 AppException을 던진다.
abstract interface class ClubActivityRepository {
  Future<ClubHome> getHome(String clubId);

  /// 내가 속하거나 운영하는 모든 동아리의 첫머리.
  Future<List<ClubHome>> getHomes();

  Future<Paged<ClubNotice>> getNotices(String clubId, int page);

  /// 열면 읽은 것이 된다.
  Future<ClubNotice> getNotice(String clubId, String id);

  /// [id]가 null이면 새로 만든다. 만들거나 고친 것의 id를 돌려준다. 행사와 투표도 같다.
  Future<String> saveNotice(String clubId, String? id, ClubNoticeDraft draft);

  /// 회장과 부회장만 받는다.
  Future<Paged<ClubGuide>> getGuides(String clubId, int page);

  /// 열면 읽은 것이 된다.
  Future<ClubGuide> getGuide(String clubId, String id);

  Future<Paged<ClubEvent>> getEvents(String clubId, int page, {required bool past});

  Future<ClubEvent> getEvent(String clubId, String id);

  Future<String> saveEvent(String clubId, String? id, ClubEventDraft draft);

  Future<void> answerEvent(String clubId, String id, {required bool attending});

  Future<void> cancelEvent(String clubId, String id);

  Future<void> inviteClubs(String clubId, String id, List<String> clubIds);

  Future<void> removeEventClub(String clubId, String id, String invitedId);

  /// 거절하거나, 함께하던 행사에서 빠질 때도 쓴다.
  Future<void> answerInvitation(String clubId, String id, {required bool accepted});

  Future<Paged<ClubPoll>> getPolls(String clubId, int page);

  Future<ClubPoll> getPoll(String clubId, String id);

  Future<String> savePoll(String clubId, String? id, ClubPollDraft draft);

  /// 고른 보기 전부. 비어 있으면 고른 것을 취소한다.
  Future<void> answerPoll(String clubId, String id, List<String> optionIds);

  Future<void> closePoll(String clubId, String id);

  Future<void> delete(String clubId, ClubActivity kind, String id);

  /// 아직 읽지 않았거나 답하지 않은 사람에게 하루 한 번 다시 알린다. 알린 사람 수를 돌려준다.
  Future<int> remind(String clubId, ClubActivity kind, String id);
}
