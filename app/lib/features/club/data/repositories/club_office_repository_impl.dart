import 'dart:typed_data';

import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_activity.dart';
import '../../domain/entities/club_office.dart';
import '../../domain/repositories/club_office_repository.dart';
import '../datasources/club_remote_data_source.dart';
import '../models/club_activity_model.dart';
import '../models/club_event_form_model.dart';
import '../models/club_model.dart';
import '../models/club_office_model.dart';

class ClubOfficeRepositoryImpl implements ClubOfficeRepository {
  const ClubOfficeRepositoryImpl(this._remote);

  final ClubRemoteDataSource _remote;

  @override
  Future<ClubRoster> getRoster(String clubId) => _get(clubId, 'roster', clubRosterFromJson);

  @override
  Future<Uint8List> downloadRoster(String clubId) => guardRequest(() => _remote.download(clubId, 'roster/download'));

  @override
  Future<int> askRoster(String clubId) async => (await _send('POST', clubId, 'roster/ask'))!['asked'] as int;

  @override
  Future<void> editRoster(String clubId, String entryId, {required String track, required String department}) =>
      _send('PUT', clubId, 'roster/$entryId', {'track': track, 'department': filled(department)});

  @override
  Future<void> resetRoster(String clubId, String entryId) => _send('DELETE', clubId, 'roster/$entryId/edit');

  @override
  Future<void> resolveCorrection(String clubId, String entryId) =>
      _send('DELETE', clubId, 'roster/$entryId/correction');

  @override
  Future<MyClubRoster> getMyRoster(String clubId) => _get(clubId, 'roster/me', myClubRosterFromJson);

  @override
  Future<void> confirmRoster(String clubId, String phone) =>
      _send('PUT', clubId, 'roster/me/confirmation', {'phone': phone});

  @override
  Future<void> requestCorrection(String clubId, String message) =>
      _send('PUT', clubId, 'roster/me/correction', {'message': message});

  @override
  Future<void> changeManager(String clubId, String rowId, ClubGrade grade) =>
      _send('PUT', clubId, 'managers/$rowId', {'grade': grade.code});

  @override
  Future<void> removeManager(String clubId, String rowId) => _send('DELETE', clubId, 'managers/$rowId');

  @override
  Future<void> resign(String clubId) => _send('DELETE', clubId, 'managers/me');

  @override
  Future<ClubInvite> getInvite(String clubId) => _get(clubId, 'invite', clubInviteFromJson);

  @override
  Future<void> changeAccepting(String clubId, {required bool accepting}) =>
      _send('PUT', clubId, 'invite/accepting', {'accepting': accepting});

  @override
  Future<ClubJoinRequests> getJoinRequests(String clubId) => _get(clubId, 'join-requests', clubJoinRequestsFromJson);

  @override
  Future<int> approveJoin(String clubId, List<String> ids) async =>
      (await _send('POST', clubId, 'join-requests/approve', {'ids': ids}))!['handled'] as int;

  @override
  Future<int> rejectJoin(String clubId, List<String> ids, String reason) async =>
      (await _send('POST', clubId, 'join-requests/reject', {'ids': ids, 'reason': reason}))!['handled'] as int;

  @override
  Future<void> createInvite(String clubId) => _send('POST', clubId, 'invite');

  @override
  Future<void> deleteInvite(String clubId) => _send('DELETE', clubId, 'invite');

  @override
  Future<ClubInvitation> getInvitation(String code) =>
      guardRequest(() async => clubInvitationFromJson(await _remote.getInvitation(code)));

  @override
  Future<ClubInvitation> requestJoin(String code) =>
      guardRequest(() async => clubInvitationFromJson(await _remote.postInvitation(code)));

  @override
  Future<ClubInvitation> getMyJoin(String clubId) => _get(clubId, 'join-request', clubInvitationFromJson);

  @override
  Future<ClubInvitation> requestJoinAgain(String clubId) async =>
      clubInvitationFromJson((await _send('POST', clubId, 'join-request'))!);

  @override
  Future<void> cancelJoin(String clubId) => _send('DELETE', clubId, 'join-request');

  @override
  Future<RecruitApplications> getApplications(String clubId, String postId) =>
      _get(clubId, 'recruits/$postId/applications', recruitApplicationsFromJson);

  @override
  Future<RecruitApplication> getApplication(String clubId, String postId, String id) =>
      _get(clubId, 'recruits/$postId/applications/$id', recruitApplicationFromJson);

  @override
  Future<Uint8List> downloadApplications(String clubId, String postId) =>
      guardRequest(() => _remote.download(clubId, 'recruits/$postId/applications/download'));

  @override
  Future<void> decide(String clubId, String postId, String id, RecruitDecision? decision) =>
      _send('PUT', clubId, 'recruits/$postId/applications/$id/decision', {'decision': decision?.code});

  @override
  Future<void> changeMemo(String clubId, String postId, String id, String memo) =>
      _send('PUT', clubId, 'recruits/$postId/applications/$id/memo', {'memo': memo});

  @override
  Future<({int accepted, int rejected})> sendResults(String clubId, String postId, String message) async {
    final sent = (await _send('POST', clubId, 'recruits/$postId/applications/send', {'message': message}))!;
    return (accepted: sent['accepted'] as int, rejected: sent['rejected'] as int);
  }

  @override
  Future<void> saveInterview(String clubId, String postId, InterviewDraft draft) =>
      _send('PUT', clubId, 'recruits/$postId/interview', interviewJson(draft));

  @override
  Future<void> remindInterview(String clubId, String postId) =>
      _send('POST', clubId, 'recruits/$postId/interview/remind');

  @override
  Future<void> planInterview(String clubId, String postId) => _send('POST', clubId, 'recruits/$postId/interview/plan');

  @override
  Future<void> confirmInterview(String clubId, String postId) =>
      _send('POST', clubId, 'recruits/$postId/interview/confirm');

  @override
  Future<void> moveInterview(String clubId, String postId, String id, DateTime at) =>
      _send('PUT', clubId, 'recruits/$postId/applications/$id/interview', {'at': at.toUtc().toIso8601String()});

  @override
  Future<void> keepInterview(String clubId, String postId, String id) =>
      _send('POST', clubId, 'recruits/$postId/applications/$id/interview/keep');

  @override
  Future<void> answerInterview(String clubId, String postId, List<DateTime> slots, String? note) =>
      _send('PUT', clubId, 'recruits/$postId/application/availability', {
        'slots': [for (final slot in slots) slot.toUtc().toIso8601String()],
        'note': note,
      });

  @override
  Future<void> askInterviewChange(String clubId, String postId, String reason) =>
      _send('POST', clubId, 'recruits/$postId/application/interview-change', {'reason': reason});

  @override
  Future<void> withdrawForm(String clubId, String postId) =>
      _send('POST', clubId, 'recruits/$postId/application/withdrawal');

  @override
  Future<RecruitForm> getForm(String clubId, String postId) => _get(clubId, 'recruits/$postId', recruitFormFromJson);

  @override
  Future<void> sendForm(String clubId, String postId, Map<String, List<String>> answers, {required bool edits}) =>
      _send(edits ? 'PUT' : 'POST', clubId, 'recruits/$postId/application', {'answers': answersJson(answers)});

  @override
  Future<void> cancelForm(String clubId, String postId) => _send('DELETE', clubId, 'recruits/$postId/application');

  @override
  Future<List<MyRecruit>> getMyRecruits() => guardRequest(
    () async => [for (final row in await _remote.getRecruits()) myRecruitFromJson(row as Map<String, dynamic>)],
  );

  Future<T> _get<T>(String clubId, String path, T Function(Map<String, dynamic> json) read) =>
      guardRequest(() async => read(await _remote.getAt(clubId, path)));

  Future<Map<String, dynamic>?> _send(String method, String clubId, String path, [Map<String, dynamic>? body]) =>
      guardRequest(() => _remote.sendAt(method, clubId, path, body));
}
