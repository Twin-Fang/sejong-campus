import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';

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

/// 운영진이 내용을 바꾼 뒤 그 동아리가 보이는 화면을 모두 다시 받는다.
void refreshClub(WidgetRef ref, String id) {
  ref.invalidate(managedClubProvider(id));
  ref.invalidate(clubDetailProvider(id));
  ref.invalidate(clubListProvider);
}
