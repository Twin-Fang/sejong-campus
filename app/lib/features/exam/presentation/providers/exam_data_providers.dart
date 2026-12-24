import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../domain/entities/exam.dart';
import '../../exam_providers.dart';

typedef ExamFilter = ({ExamView view, String query, ExamKind? kind});

/// [next]는 다음에 받을 쪽이다.
typedef ExamList = ({List<Exam> rows, int total, int pages, int next});

final examListProvider = AsyncNotifierProvider.autoDispose.family<ExamListNotifier, ExamList, ExamFilter>(
  ExamListNotifier.new,
);

class ExamListNotifier extends AsyncNotifier<ExamList> {
  ExamListNotifier(this._filter);

  final ExamFilter _filter;

  @override
  Future<ExamList> build() async {
    ref.watch(sessionTokenProvider);
    final page = await _get(0);
    return (rows: page.rows, total: page.total, pages: page.pages, next: 1);
  }

  /// 다음 쪽을 이어 붙인다. 실패하면 AppException을 던지고 목록은 그대로다.
  Future<void> more() async {
    final before = state.requireValue;
    final page = await _get(before.next);
    // 받는 사이에 화면을 떠났거나 다시 받았으면 버린다
    if (!ref.mounted || state.value?.next != before.next) return;
    state = AsyncData((
      rows: [...before.rows, ...page.rows],
      total: page.total,
      pages: page.pages,
      next: before.next + 1,
    ));
  }

  Future<ExamPageResult> _get(int page) =>
      ref.read(examRepositoryProvider).getExams(_filter.view, _filter.query, _filter.kind, page);
}

final examDetailProvider = FutureProvider.autoDispose.family<ExamDetail, String>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(examRepositoryProvider).getExam(id);
});

final examPreviewProvider = FutureProvider.autoDispose.family<Uint8List, String>(
  (ref, id) => ref.watch(examRepositoryProvider).getPreview(id),
);

final examCoursesProvider = FutureProvider.autoDispose<ExamCourses>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(examRepositoryProvider).getCourses();
});

/// 받지 못하면 빈 목록이고, 화면은 직접 적게 한다.
final examInstructorsProvider = FutureProvider.autoDispose.family<List<String>, String>((ref, courseNumber) async {
  try {
    return await ref.watch(examRepositoryProvider).getInstructors(courseNumber);
  } catch (_) {
    return const [];
  }
});
