import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../domain/repositories/me_repository.dart';
import '../../me_providers.dart';

/// 학생의 값 하나. meProvider처럼 로그인이 바뀌면 스스로 다시 읽고, 로그인하지 않았으면 null이다.
/// asReload라 다시 읽는 동안 앞 학생의 값을 보이지 않는다(화면은 isReloading이면 비워 둔다).
class StudentValueNotifier<T> extends AsyncNotifier<T?> {
  StudentValueNotifier(this._load);

  final Future<T> Function(MeRepository repository) _load;

  // 받는 사이에 서버의 값을 고쳤으면 늦게 온 답 대신 이것을 둔다
  T? _written;

  @override
  FutureOr<T?> build() {
    final session = ref.watch(sessionStoreProvider);
    void reload() {
      // 다시 읽기가 실패하면 앞의 값이 남으므로, 앞 학생의 값은 먼저 버린다
      state = AsyncData<T?>(null);
      ref.invalidateSelf(asReload: true);
    }

    session.addListener(reload);
    ref.onDispose(() => session.removeListener(reload));
    if (!session.isLoggedIn) return null;
    return _load(ref.watch(meRepositoryProvider)).then((loaded) => _written ?? loaded);
  }

  /// 서버에 고친 값을 다시 받지 않고 그대로 보인다.
  void put(T value) => state = AsyncData<T?>(_written = value);
}

/// 서버의 값을 [request]로 고치고 그 결과를 [provider]에 넣는다. 화면을 닫아도 넣게 ref 대신 container를 받는다.
Future<void> writeValue<T>(
  ProviderContainer container,
  AsyncNotifierProvider<StudentValueNotifier<T>, T?> provider,
  Future<T> Function(MeRepository repository) request,
) async {
  final session = container.read(sessionStoreProvider);
  final token = session.token;
  final value = await request(container.read(meRepositoryProvider));
  // 기다리는 사이에 로그인이 바뀌었으면 앞 학생의 값이라 버린다
  if (session.token == token) container.read(provider.notifier).put(value);
}

AsyncNotifierProvider<StudentValueNotifier<T>, T?> _ofStudent<T>(Future<T> Function(MeRepository repository) load) =>
    AsyncNotifierProvider.autoDispose<StudentValueNotifier<T>, T?>(() => StudentValueNotifier(load));

final eligibleProvider = _ofStudent((repository) => repository.getEligible());

final academicProvider = _ofStudent((repository) => repository.getAcademic());

/// 학교에서 바로 읽는 값. 접속이 끊겼으면 isSchoolDisconnected인 오류다.
final financeProvider = _ofStudent((repository) => repository.getFinance());

final currentGradesProvider = _ofStudent((repository) => repository.getCurrentGrades());

final competencyProvider = _ofStudent((repository) => repository.getCompetency());

final graduationPlanProvider = _ofStudent((repository) => repository.getGraduationPlan());

final nextCoursesProvider = _ofStudent((repository) => repository.getNextCourses());

/// 남은 크레딧과 내역의 첫 쪽.
final creditProvider = _ofStudent((repository) => repository.getCredit(0));

/// 오늘의 미션. 내 정보를 다시 받으면(질문해 크레딧이 줄었을 때 등) 함께 다시 받는다. 로그인하지 않았으면 null이다.
final missionsProvider = FutureProvider.autoDispose((ref) async {
  if (ref.watch(sessionTokenProvider) == null) return null;
  ref.watch(meProvider.select((me) => me.value));
  return ref.watch(meRepositoryProvider).getMissions();
});

final calendarProvider = FutureProvider.autoDispose((ref) => ref.watch(meRepositoryProvider).getCalendar());
