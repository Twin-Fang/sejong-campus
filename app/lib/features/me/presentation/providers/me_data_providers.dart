import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/network/student_value.dart';
import '../../domain/repositories/me_repository.dart';
import '../../me_providers.dart';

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
    AsyncNotifierProvider.autoDispose<StudentValueNotifier<T>, T?>(
      () => StudentValueNotifier((ref) => load(ref.watch(meRepositoryProvider))),
    );

final eligibleProvider = _ofStudent((repository) => repository.getEligible());

final academicProvider = _ofStudent((repository) => repository.getAcademic());

final competencyProvider = _ofStudent((repository) => repository.getCompetency());

final calendarProvider = FutureProvider.autoDispose((ref) => ref.watch(meRepositoryProvider).getCalendar());
