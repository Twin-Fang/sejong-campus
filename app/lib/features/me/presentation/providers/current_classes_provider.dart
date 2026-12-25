import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../timetable/domain/entities/timetable.dart' show openTermCount;
import '../../../timetable/timetable_providers.dart';
import '../../domain/entities/academic.dart';
import '../widgets/detail_layout.dart' show currentOf;
import 'me_data_providers.dart';

typedef CurrentClasses = ({Term term, List<CurrentCourse> courses});

/// 이번 학기 대표 시간표의 수업. 대표가 없거나 넣은 강의가 없으면 null이다. 수업 알림도 이 시간표로 온다.
/// 시간표 짜기의 목록은 열 때마다 새로 받아야 하므로(지금 출석할 수업) 함께 쓰지 않고 따로 받는다.
final mainClassesProvider = FutureProvider.autoDispose<CurrentClasses?>((ref) async {
  if (ref.watch(sessionTokenProvider) == null) return null;
  final (:terms, :timetables, attending: _) = await ref.watch(timetableRepositoryProvider).getTimetables();
  final term = terms[openTermCount - 1];
  final main = timetables.where((it) => it.main && it.year == term.year && it.termCode == term.code).firstOrNull;
  if (main == null || main.lectures.isEmpty) return null;
  return (
    term: (year: term.year, name: term.name),
    courses: [
      for (final lecture in main.lectures)
        (
          name: lecture.name,
          credits: lecture.credits,
          slots: [
            for (final slot in lecture.slots)
              (day: slot.day, start: slot.start, end: slot.end, room: lecture.room.isEmpty ? null : lecture.room),
          ],
        ),
    ],
  );
});

/// 이번 학기에 듣는 수업. 대표 시간표가 먼저이고, 없으면 학교에서 받은 시간표다. 둘 다 없으면 null이다.
final currentClassesProvider = Provider.autoDispose<CurrentClasses?>((ref) {
  final main = currentOf(ref.watch(mainClassesProvider));
  final result = currentOf(ref.watch(academicProvider))?.result;
  return main ?? (result == null ? null : (term: result.currentTerm, courses: result.currentCourses));
});
