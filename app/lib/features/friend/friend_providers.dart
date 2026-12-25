import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/friend_remote_data_source.dart';
import 'data/repositories/friend_repository_impl.dart';
import 'domain/entities/friend.dart';
import 'domain/repositories/friend_repository.dart';

final friendRepositoryProvider = Provider<FriendRepository>(
  (ref) => FriendRepositoryImpl(FriendRemoteDataSource(ref.watch(dioProvider))),
);

final friendsProvider = FutureProvider.autoDispose<List<Friend>>((ref) async {
  if (ref.watch(sessionTokenProvider) == null) return const [];
  return ref.watch(friendRepositoryProvider).getFriends();
});

final friendRequestsProvider = FutureProvider.autoDispose<FriendRequests>((ref) async {
  if (ref.watch(sessionTokenProvider) == null) return const (received: <Friend>[], sent: <Friend>[]);
  return ref.watch(friendRepositoryProvider).getRequests();
});

/// 내 QR. 다시 받으면 새 QR이 된다.
final myCodeProvider = FutureProvider.autoDispose<FriendCode>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(friendRepositoryProvider).createCode();
});

final codeOwnerProvider = FutureProvider.autoDispose.family<Friend, String>((ref, code) {
  ref.watch(sessionTokenProvider);
  return ref.watch(friendRepositoryProvider).getCodeOwner(code);
});

/// 친구와 요청을 다시 받는다. 받는 동안에는 보던 것을 둔다.
void refreshFriends(ProviderContainer container) => container
  ..invalidate(friendsProvider)
  ..invalidate(friendRequestsProvider);
