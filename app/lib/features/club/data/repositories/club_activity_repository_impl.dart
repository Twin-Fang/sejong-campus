import '../../../notice/data/repositories/guard_request.dart';
import '../../../review/data/models/review_models.dart' show pagedFromJson;
import '../../../review/domain/entities/course_review.dart' show Paged;
import '../../domain/entities/club_activity.dart';
import '../../domain/repositories/club_activity_repository.dart';
import '../datasources/club_remote_data_source.dart';
import '../models/club_activity_model.dart';

class ClubActivityRepositoryImpl implements ClubActivityRepository {
  const ClubActivityRepositoryImpl(this._remote);

  final ClubRemoteDataSource _remote;

  @override
  Future<ClubHome> getHome(String clubId) => _get(clubId, 'home', clubHomeFromJson);

  @override
  Future<List<ClubHome>> getHomes() => guardRequest(
    () async => [for (final row in await _remote.getHomes()) clubHomeFromJson(row as Map<String, dynamic>)],
  );

  @override
  Future<Paged<ClubNotice>> getNotices(String clubId, int page) =>
      _page(clubId, 'notices', clubNoticeFromJson, {'page': page});

  @override
  Future<ClubNotice> getNotice(String clubId, String id) => _get(clubId, 'notices/$id', clubNoticeFromJson);

  @override
  Future<String> saveNotice(String clubId, String? id, ClubNoticeDraft draft) =>
      _save(clubId, ClubActivity.notices, id, {'title': draft.title, 'content': draft.content});

  @override
  Future<Paged<ClubGuide>> getGuides(String clubId, int page) =>
      _page(clubId, 'guides', clubGuideFromJson, {'page': page});

  @override
  Future<ClubGuide> getGuide(String clubId, String id) => _get(clubId, 'guides/$id', clubGuideFromJson);

  @override
  Future<Paged<ClubEvent>> getEvents(String clubId, int page, {required bool past}) =>
      _page(clubId, 'events', clubEventFromJson, {'page': page, 'past': past});

  @override
  Future<ClubEvent> getEvent(String clubId, String id) => _get(clubId, 'events/$id', clubEventFromJson);

  @override
  Future<String> saveEvent(String clubId, String? id, ClubEventDraft draft) =>
      _save(clubId, ClubActivity.events, id, eventJson(draft));

  @override
  Future<void> answerEvent(String clubId, String id, {required bool attending}) =>
      _send('PUT', clubId, 'events/$id/answer', {'attending': attending});

  @override
  Future<void> cancelEvent(String clubId, String id) => _send('POST', clubId, 'events/$id/cancel');

  @override
  Future<void> inviteClubs(String clubId, String id, List<String> clubIds) =>
      _send('POST', clubId, 'events/$id/clubs', {'clubIds': clubIds});

  @override
  Future<void> removeEventClub(String clubId, String id, String invitedId) =>
      _send('DELETE', clubId, 'events/$id/clubs/$invitedId');

  @override
  Future<void> answerInvitation(String clubId, String id, {required bool accepted}) =>
      _send('PUT', clubId, 'events/$id/invitation', {'accepted': accepted});

  @override
  Future<Paged<ClubPoll>> getPolls(String clubId, int page) => _page(clubId, 'polls', clubPollFromJson, {'page': page});

  @override
  Future<ClubPoll> getPoll(String clubId, String id) => _get(clubId, 'polls/$id', clubPollFromJson);

  @override
  Future<String> savePoll(String clubId, String? id, ClubPollDraft draft) =>
      _save(clubId, ClubActivity.polls, id, pollJson(draft));

  @override
  Future<void> answerPoll(String clubId, String id, List<String> optionIds) => optionIds.isEmpty
      ? _send('DELETE', clubId, 'polls/$id/answer')
      : _send('PUT', clubId, 'polls/$id/answer', {'optionIds': optionIds});

  @override
  Future<void> closePoll(String clubId, String id) => _send('POST', clubId, 'polls/$id/close');

  @override
  Future<void> delete(String clubId, ClubActivity kind, String id) => _send('DELETE', clubId, '${kind.name}/$id');

  @override
  Future<int> remind(String clubId, ClubActivity kind, String id) async =>
      (await _send('POST', clubId, '${kind.name}/$id/remind'))!['reminded'] as int;

  Future<T> _get<T>(String clubId, String path, T Function(Map<String, dynamic> json) read) =>
      guardRequest(() async => read(await _remote.getAt(clubId, path)));

  Future<Paged<T>> _page<T>(
    String clubId,
    String path,
    T Function(Map<String, dynamic> row) item,
    Map<String, dynamic> query,
  ) => guardRequest(() async => pagedFromJson(await _remote.getAt(clubId, path, query), item));

  Future<String> _save(String clubId, ClubActivity kind, String? id, Map<String, dynamic> body) async {
    if (id == null) return (await _send('POST', clubId, kind.name, body))!['id'] as String;
    await _send('PUT', clubId, '${kind.name}/$id', body);
    return id;
  }

  Future<Map<String, dynamic>?> _send(String method, String clubId, String path, [Map<String, dynamic>? body]) =>
      guardRequest(() => _remote.sendAt(method, clubId, path, body));
}
