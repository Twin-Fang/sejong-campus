import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/group_chat_remote_data_source.dart';
import 'data/repositories/group_chat_repository_impl.dart';
import 'domain/entities/group_chat.dart';
import 'domain/repositories/group_chat_repository.dart';

final groupChatRepositoryProvider = Provider<GroupChatRepository>(
  (ref) => GroupChatRepositoryImpl(GroupChatRemoteDataSource(ref.watch(dioProvider))),
);

/// 이번 학기에 듣는 과목들의 채팅방. 들어가지 않은 것도 있다.
final courseChatsProvider = FutureProvider.autoDispose<List<CourseChat>>((ref) async {
  if (ref.watch(sessionTokenProvider) == null) return const [];
  return ref.watch(groupChatRepositoryProvider).getCourseChats();
});

/// 팀 채팅방에 부를 수 있는 학생. 열쇠는 방의 id이고, 만들기 전이면 null이다.
final candidatesProvider = FutureProvider.autoDispose.family<Candidates, String?>((ref, roomId) {
  ref.watch(sessionTokenProvider);
  return ref.watch(groupChatRepositoryProvider).getCandidates(roomId);
});

final inviteLinkProvider = FutureProvider.autoDispose.family<InviteLink, String>((ref, roomId) {
  ref.watch(sessionTokenProvider);
  return ref.watch(groupChatRepositoryProvider).getInviteLink(roomId);
});

final invitationProvider = FutureProvider.autoDispose.family<Invitation, String>((ref, code) {
  ref.watch(sessionTokenProvider);
  return ref.watch(groupChatRepositoryProvider).getInvitation(code);
});
