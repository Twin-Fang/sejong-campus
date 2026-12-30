import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../review/domain/entities/course_review.dart' show Paged;
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_activity.dart';
import '../../domain/entities/club_event_form.dart';
import '../../domain/entities/club_office.dart';
import '../interview_labels.dart';

final clubListProvider = FutureProvider.autoDispose<List<ClubSummary>>(
  (ref) => ref.watch(clubRepositoryProvider).getClubs(),
);

final clubDetailProvider = FutureProvider.autoDispose.family<Club, String>(
  (ref, id) => ref.watch(clubRepositoryProvider).getClub(id),
);

final managedClubProvider = FutureProvider.autoDispose.family<Club, String>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubRepositoryProvider).getManaged(id);
});

final clubMembersProvider = FutureProvider.autoDispose.family<ClubMembers, String>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubRepositoryProvider).getMembers(id);
});

final clubChatRoomsProvider = FutureProvider.autoDispose.family<List<ClubChatRoom>, String>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubRepositoryProvider).getChatRooms(id);
});

/// 저장한 동아리와 내가 속하거나 운영하는 동아리. 로그인 전이면 null이고, 로그인이 바뀌면 다시 받는다.
final myClubsProvider = FutureProvider.autoDispose<MyClubs?>((ref) async {
  if (ref.watch(sessionTokenProvider) == null) return null;
  return ref.watch(clubRepositoryProvider).getMine();
});

/// 동아리 안의 하나. [id]는 공지, 행사, 투표, 모집 글의 id다.
typedef ClubItemKey = ({String clubId, String id});

typedef ClubPageKey = ({String clubId, int page});

final clubHomeProvider = FutureProvider.autoDispose.family<ClubHome, String>((ref, clubId) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubActivityRepositoryProvider).getHome(clubId);
});

/// 내 동아리 화면의 할 일과 내가 낸 지원서.
final myClubWorkProvider = FutureProvider.autoDispose<({List<ClubHome> homes, List<MyRecruit> recruits})>((ref) async {
  ref.watch(sessionTokenProvider);
  final homes = ref.watch(clubActivityRepositoryProvider).getHomes();
  final recruits = ref.watch(clubOfficeRepositoryProvider).getMyRecruits();
  await Future.wait([homes, recruits]);
  return (homes: await homes, recruits: await recruits);
});

final clubNoticesProvider = FutureProvider.autoDispose.family<Paged<ClubNotice>, ClubPageKey>((ref, key) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubActivityRepositoryProvider).getNotices(key.clubId, key.page);
});

final clubNoticeProvider = FutureProvider.autoDispose.family<ClubNotice, ClubItemKey>((ref, key) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubActivityRepositoryProvider).getNotice(key.clubId, key.id);
});

final clubGuidesProvider = FutureProvider.autoDispose.family<Paged<ClubGuide>, ClubPageKey>((ref, key) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubActivityRepositoryProvider).getGuides(key.clubId, key.page);
});

final clubGuideProvider = FutureProvider.autoDispose.family<ClubGuide, ClubItemKey>((ref, key) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubActivityRepositoryProvider).getGuide(key.clubId, key.id);
});

final clubEventsProvider = FutureProvider.autoDispose.family<Paged<ClubEvent>, ({String clubId, int page, bool past})>((
  ref,
  key,
) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubActivityRepositoryProvider).getEvents(key.clubId, key.page, past: key.past);
});

final clubEventProvider = FutureProvider.autoDispose.family<ClubEvent, ClubItemKey>((ref, key) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubActivityRepositoryProvider).getEvent(key.clubId, key.id);
});

/// 행사 하나에 신청한 사람. [ClubItemKey]의 id는 행사다.
final clubEventApplicantsProvider = FutureProvider.autoDispose.family<ClubEventApplicants, ClubItemKey>((ref, key) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubEventFormRepositoryProvider).getApplicants(key.clubId, key.id);
});

final pastEventFormsProvider = FutureProvider.autoDispose.family<List<PastEventForm>, String>((ref, clubId) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubEventFormRepositoryProvider).getPastForms(clubId);
});

final eventPhotoProvider = FutureProvider.autoDispose.family<Uint8List, EventPhotoKey>((ref, key) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubEventFormRepositoryProvider).getPhoto(key);
});

final clubPollsProvider = FutureProvider.autoDispose.family<Paged<ClubPoll>, ClubPageKey>((ref, key) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubActivityRepositoryProvider).getPolls(key.clubId, key.page);
});

final clubPollProvider = FutureProvider.autoDispose.family<ClubPoll, ClubItemKey>((ref, key) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubActivityRepositoryProvider).getPoll(key.clubId, key.id);
});

/// 운영진 페이지의 할 일을 모은다. 결과를 기다리는 지원자가 있는 모집은 단계와 함께 보인다.
final clubManageTasksProvider = FutureProvider.autoDispose.family<ClubManageTasks, String>((ref, clubId) async {
  final office = ref.watch(clubOfficeRepositoryProvider);
  final homing = ref.watch(clubHomeProvider(clubId).future);
  final listing = ref.watch(clubRosterProvider(clubId).future);
  final managing = ref.watch(managedClubProvider(clubId).future);
  final joining = office.getJoinRequests(clubId);
  await Future.wait([homing, listing, managing, joining]);
  final home = await homing, roster = await listing, club = await managing;
  final recruits = await Future.wait([
    for (final post in club.posts)
      if (post.applyType == ClubApplyType.inApp) office.getApplications(clubId, post.id),
  ]);
  return (
    name: home.name,
    memberCount: home.memberCount,
    joins: (await joining).requests.length,
    corrections: roster.corrections,
    unconfirmed: roster.unconfirmed,
    recruits: [...recruits.where((it) => it.applications.any(isActive))],
    guides: [
      for (final task in home.tasks)
        if (task.type == ClubTaskType.guide) (id: task.id!, title: task.title!),
    ],
    invitations: [
      for (final task in home.tasks)
        if (task.type == ClubTaskType.eventInvitation) (id: task.id!, title: task.title!),
    ],
  );
});

final clubRosterProvider = FutureProvider.autoDispose.family<ClubRoster, String>((ref, clubId) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubOfficeRepositoryProvider).getRoster(clubId);
});

final myClubRosterProvider = FutureProvider.autoDispose.family<MyClubRoster, String>((ref, clubId) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubOfficeRepositoryProvider).getMyRoster(clubId);
});

/// 초대 링크와 기다리는 가입 신청의 수.
final clubInviteProvider = FutureProvider.autoDispose.family<({ClubInvite invite, int joins}), String>((
  ref,
  clubId,
) async {
  ref.watch(sessionTokenProvider);
  final repository = ref.watch(clubOfficeRepositoryProvider);
  final inviting = repository.getInvite(clubId), joining = repository.getJoinRequests(clubId);
  await Future.wait([inviting, joining]);
  return (invite: await inviting, joins: (await joining).requests.length);
});

/// 부원과 명부 화면: 명부와 기다리는 가입 신청.
final clubPeopleProvider = FutureProvider.autoDispose.family<({ClubRoster roster, ClubJoinRequests joins}), String>((
  ref,
  clubId,
) async {
  ref.watch(sessionTokenProvider);
  final repository = ref.watch(clubOfficeRepositoryProvider);
  final listing = repository.getRoster(clubId), joining = repository.getJoinRequests(clubId);
  await Future.wait([listing, joining]);
  return (roster: await listing, joins: await joining);
});

/// 초대 링크의 code로 열거나, 결과 알림의 clubId로 연다. 둘 가운데 하나만 있다.
typedef ClubInvitationKey = ({String? code, String? clubId});

final clubInvitationProvider = FutureProvider.autoDispose.family<ClubInvitation, ClubInvitationKey>((ref, key) {
  ref.watch(sessionTokenProvider);
  final repository = ref.watch(clubOfficeRepositoryProvider);
  return key.clubId == null ? repository.getInvitation(key.code ?? '') : repository.getMyJoin(key.clubId!);
});

/// 모집 글 하나에 온 지원서. [ClubItemKey]의 id는 모집 글이다.
final recruitApplicationsProvider = FutureProvider.autoDispose.family<RecruitApplications, ClubItemKey>((ref, key) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubOfficeRepositoryProvider).getApplications(key.clubId, key.id);
});

final recruitApplicationProvider = FutureProvider.autoDispose
    .family<RecruitApplication, ({String clubId, String postId, String id})>((ref, key) {
      ref.watch(sessionTokenProvider);
      return ref.watch(clubOfficeRepositoryProvider).getApplication(key.clubId, key.postId, key.id);
    });

final recruitFormProvider = FutureProvider.autoDispose.family<RecruitForm, ClubItemKey>((ref, key) {
  ref.watch(sessionTokenProvider);
  return ref.watch(clubOfficeRepositoryProvider).getForm(key.clubId, key.id);
});

/// 공지, 행사, 투표를 읽거나 답하거나 고친 뒤 목록과 할 일을 다시 받는다.
void refreshActivity(WidgetRef ref) {
  ref.invalidate(clubHomeProvider);
  ref.invalidate(myClubWorkProvider);
  ref.invalidate(clubNoticesProvider);
  ref.invalidate(clubGuidesProvider);
  ref.invalidate(clubEventsProvider);
  ref.invalidate(clubPollsProvider);
}

/// 명단이 바뀐 뒤 내가 속한 동아리와 명단이 보이는 화면을 모두 다시 받는다.
void refreshPeople(WidgetRef ref, String clubId) {
  ref.invalidate(clubMembersProvider(clubId));
  ref.invalidate(clubRosterProvider(clubId));
  ref.invalidate(clubPeopleProvider(clubId));
  ref.invalidate(clubInviteProvider(clubId));
  ref.invalidate(clubHomeProvider(clubId));
  ref.invalidate(myClubsProvider);
  ref.invalidate(myClubWorkProvider);
}

/// 운영진이 내용을 바꾼 뒤 그 동아리가 보이는 화면을 모두 다시 받는다.
void refreshClub(WidgetRef ref, String id) {
  ref.invalidate(managedClubProvider(id));
  ref.invalidate(clubDetailProvider(id));
  ref.invalidate(clubListProvider);
}
