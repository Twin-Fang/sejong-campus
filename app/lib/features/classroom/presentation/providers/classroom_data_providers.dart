import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_provider.dart';
import '../../classroom_providers.dart';
import '../../domain/entities/classroom.dart';

/// 고른 때에 비어 있는 강의실.
final freeClassroomsProvider = FutureProvider.autoDispose.family<List<Classroom>, ClassroomSlot>((ref, slot) {
  ref.watch(sessionTokenProvider);
  return ref.watch(classroomRepositoryProvider).findFree(slot);
});

final reservationsProvider = FutureProvider.autoDispose<List<Reservation>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(classroomRepositoryProvider).getReservations();
});

/// 서버가 학교 접속을 잃어 비밀번호를 다시 받아야 하는지.
bool isSchoolDisconnected(Object? error) => error is AppException && error.reason == 'SCHOOL_LOGIN_REQUIRED';
