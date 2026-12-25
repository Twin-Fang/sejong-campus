import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_provider.dart';
import '../../domain/entities/space.dart';
import '../../space_providers.dart';

/// 오늘부터 일주일의 여는 시간.
final spaceDaysProvider = FutureProvider.autoDispose.family<List<SpaceDay>, SpaceKind>(
  (ref, kind) => ref.watch(spaceRepositoryProvider).getDays(kind),
);

final spaceRoomsProvider = FutureProvider.autoDispose.family<List<SpaceRoom>, (SpaceKind, DateTime)>(
  (ref, key) => ref.watch(spaceRepositoryProvider).getRooms(key.$1, key.$2),
);

final spaceReservationsProvider = FutureProvider.autoDispose<MySpaces>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(spaceRepositoryProvider).getReservations();
});

/// 신청하거나 취소한 뒤에 다시 받는다.
void invalidateSpaces(ProviderContainer container) => container
  ..invalidate(spaceReservationsProvider)
  ..invalidate(spaceRoomsProvider);

/// 신청이나 취소가 됐는지 알 수 없는지. 그러면 같은 요청을 다시 보내지 않는다.
/// SPACE_UNAVAILABLE은 서버가 학교에 보내기 전에 멈춘 것이다.
bool isUnconfirmed(Object? error) {
  if (error == null) return false;
  if (error is! AppException) return true;
  final status = error.statusCode;
  return error.reason != 'SPACE_UNAVAILABLE' && (status == null || status >= 500);
}
