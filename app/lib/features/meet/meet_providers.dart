import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import '../chat/chat_providers.dart';
import '../chat/domain/entities/chat.dart';
import '../group_chat/domain/entities/group_chat.dart';
import 'data/datasources/meet_remote_data_source.dart';
import 'data/repositories/meet_repository_impl.dart';
import 'domain/entities/meet.dart';
import 'domain/repositories/meet_repository.dart';

final meetRepositoryProvider = Provider<MeetRepository>(
  (ref) => MeetRepositoryImpl(MeetRemoteDataSource(ref.watch(dioProvider))),
);

final meetsProvider = FutureProvider.autoDispose<Meets>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(meetRepositoryProvider).getMeets();
});

/// 고치거나 부르는 화면이 한 번 받는 방. 방 안의 화면은 되풀이해서 받느라 따로 갖는다.
final meetProvider = FutureProvider.autoDispose.family<Meet, String>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(meetRepositoryProvider).getMeet(id);
});

final meetCandidatesProvider = FutureProvider.autoDispose.family<Candidates, String>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(meetRepositoryProvider).getCandidates(id);
});

final meetInvitationProvider = FutureProvider.autoDispose.family<MeetInvitation, String>((ref, code) {
  ref.watch(sessionTokenProvider);
  return ref.watch(meetRepositoryProvider).getInvitation(code);
});

/// 초대 링크를 보낼 수 있는 내 팀 채팅방과 같이 하기의 방.
final meetTeamRoomsProvider = FutureProvider.autoDispose<List<ChatRoom>>((ref) async {
  ref.watch(sessionTokenProvider);
  final repository = ref.watch(chatRepositoryProvider);
  final found = await Future.wait([
    for (final domain in const [ChatDomain.team, ChatDomain.gather]) repository.getRooms(domain),
  ]);
  return [
    for (final rooms in found)
      for (final room in rooms)
        if (!room.closed) room,
  ];
});
