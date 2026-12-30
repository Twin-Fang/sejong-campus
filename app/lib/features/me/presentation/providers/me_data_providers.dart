import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/network/student_value.dart';
import '../../../auth/presentation/providers/me_provider.dart';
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

/// 학교에서 바로 읽는 값. 접속이 끊겼으면 isSchoolDisconnected인 오류다.
final financeProvider = _ofStudent((repository) => repository.getFinance());

final currentGradesProvider = _ofStudent((repository) => repository.getCurrentGrades());

final competencyProvider = _ofStudent((repository) => repository.getCompetency());

final graduationPlanProvider = _ofStudent((repository) => repository.getGraduationPlan());

final nextCoursesProvider = _ofStudent((repository) => repository.getNextCourses());

/// 남은 크레딧과 내역의 첫 쪽.
final creditProvider = _ofStudent((repository) => repository.getCredit(0));

/// 내 초대 코드와 링크, 가입한 친구 수.
final inviteProvider = _ofStudent((repository) => repository.getInvite());

/// 오늘의 미션. 내 정보를 다시 받으면(질문해 크레딧이 줄었을 때 등) 함께 다시 받는다. 로그인하지 않았으면 null이다.
final missionsProvider = FutureProvider.autoDispose((ref) async {
  if (ref.watch(sessionTokenProvider) == null) return null;
  // watch로 받으면 그동안 값이 비어 목록이 사라지고 보던 곳이 맨 위로 튄다
  ref.listen(meProvider.select((me) => me.value), (_, _) => ref.invalidateSelf());
  return ref.watch(meRepositoryProvider).getMissions();
});

final calendarProvider = FutureProvider.autoDispose((ref) => ref.watch(meRepositoryProvider).getCalendar());
