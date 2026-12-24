import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../data/datasources/reading_room_remote_data_source.dart';
import '../../data/repositories/reading_room_repository_impl.dart';
import '../../domain/entities/reading_room.dart';
import '../../domain/repositories/reading_room_repository.dart';

final readingRoomRepositoryProvider = Provider<ReadingRoomRepository>(
  (ref) => ReadingRoomRepositoryImpl(ReadingRoomRemoteDataSource(ref.watch(dioProvider))),
);

final readingRoomsProvider = FutureProvider.autoDispose<List<ReadingRoom>>(
  (ref) => ref.watch(readingRoomRepositoryProvider).getRooms(),
);

final readingRoomMapProvider = FutureProvider.autoDispose.family<ReadingRoomMap, int>(
  (ref, id) => ref.watch(readingRoomRepositoryProvider).getMap(id),
);

final mySeatProvider = FutureProvider.autoDispose<MySeat>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(readingRoomRepositoryProvider).getMySeat();
});
