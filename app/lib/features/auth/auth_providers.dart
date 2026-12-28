import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import '../../core/push/push_device.dart';
import 'data/datasources/auth_remote_data_source.dart';
import 'data/repositories/auth_repository_impl.dart';
import 'domain/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(
    AuthRemoteDataSource(ref.watch(dioProvider)),
    ref.watch(sessionStoreProvider),
    ref.watch(pushDeviceProvider),
  ),
);

const _photoStay = Duration(minutes: 5);

/// 프로필 사진. 바꾸면 주소가 달라져서, 목록을 오가는 동안 다시 받지 않게 잠시 남겨 둔다.
final profilePhotoProvider = FutureProvider.autoDispose.family<Uint8List, String>((ref, path) async {
  ref.watch(sessionTokenProvider);
  final link = ref.keepAlive();
  Timer? leaving;
  ref
    ..onCancel(() => leaving = Timer(_photoStay, link.close))
    ..onResume(() => leaving?.cancel())
    ..onDispose(() => leaving?.cancel());
  try {
    return await ref.watch(authRepositoryProvider).getPhoto(path);
  } catch (_) {
    link.close();
    rethrow;
  }
});
