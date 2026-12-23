import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../domain/repositories/me_repository.dart';
import '../../me_providers.dart';

/// 학생의 값 하나. meProvider처럼 로그인이 바뀌면 스스로 다시 읽고, 로그인하지 않았으면 null이다.
/// asReload라 다시 읽는 동안 앞 학생의 값을 보이지 않는다(화면은 isReloading이면 비워 둔다).
FutureProvider<T?> _ofStudent<T>(Future<T> Function(MeRepository repository) load) =>
    FutureProvider.autoDispose<T?>((ref) {
      final session = ref.watch(sessionStoreProvider);
      void reload() => ref.invalidateSelf(asReload: true);
      session.addListener(reload);
      ref.onDispose(() => session.removeListener(reload));
      if (!session.isLoggedIn) return null;
      return load(ref.watch(meRepositoryProvider));
    });

final eligibleProvider = _ofStudent((repository) => repository.getEligible());

final academicProvider = _ofStudent((repository) => repository.getAcademic());

final competencyProvider = _ofStudent((repository) => repository.getCompetency());

final calendarProvider = FutureProvider.autoDispose((ref) => ref.watch(meRepositoryProvider).getCalendar());
