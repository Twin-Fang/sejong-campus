import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/repositories/study_timer_repository.dart';
import 'domain/entities/study_timer.dart';

final studyTimerRepositoryProvider = Provider<StudyTimerRepository>(
  (ref) => StudyTimerRepository(ref.watch(dioProvider)),
);

/// 로그인이 바뀌면 다시 받는다.
StudyTimerRepository _mine(Ref ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(studyTimerRepositoryProvider);
}

typedef StudyRankingKey = ({StudyPeriod period, StudyScope scope});

/// 타이머 화면의 순위이자, 순위에 참여했는지와 내 학과, 학년을 알려 주는 것.
const todayFriends = (period: StudyPeriod.day, scope: StudyScope.friend);

final studyRankingProvider = FutureProvider.autoDispose.family<StudyRanking, StudyRankingKey>(
  (ref, key) => _mine(ref).getRanking(key.period, key.scope),
);

final studyGroupRankingProvider = FutureProvider.autoDispose
    .family<StudyGroupRanking, ({StudyPeriod period, StudyGroupBy by})>(
      (ref, key) => _mine(ref).getGroupRanking(key.period, key.by),
    );

/// 월요일부터 한 주의 기록. 두 달에 걸친 주는 두 달을 받아 합친다.
final studyWeekProvider = FutureProvider.autoDispose.family<StudyRecords, DateTime>((ref, monday) async {
  final repository = _mine(ref), sunday = addDays(monday, 6);
  final months = await Future.wait([
    repository.getMonth(monday.year, monday.month),
    if (sunday.month != monday.month) repository.getMonth(sunday.year, sunday.month),
  ]);
  // 달을 넘긴 기록은 두 달에 모두 들어 있다
  final sessions = {
    for (final month in months)
      for (final it in month.sessions) it.id: it,
  };
  return (
    days: {for (final month in months) ...month.days},
    sessions: [...sessions.values]..sort((a, b) => b.startedAt.compareTo(a.startedAt)),
  );
});
