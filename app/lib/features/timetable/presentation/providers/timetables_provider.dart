import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../domain/entities/timetable.dart';
import '../../timetable_providers.dart';

/// 저장한 시간표. 저장하거나 지우면 서버가 돌려준 값으로 목록을 바꾼다.
final timetablesProvider = AsyncNotifierProvider.autoDispose<TimetablesNotifier, Timetables>(TimetablesNotifier.new);

class TimetablesNotifier extends AsyncNotifier<Timetables> {
  @override
  Future<Timetables> build() {
    ref.watch(sessionTokenProvider);
    return ref.watch(timetableRepositoryProvider).getTimetables();
  }

  /// [id]가 null이면 새로 만든다. 실패하면 AppException을 던진다.
  Future<Timetable> save(String? id, {required Term term, required String name, required List<String> keys}) async {
    final saved = await ref.read(timetableRepositoryProvider).save(id, term: term, name: name, lectureKeys: keys);
    if (ref.mounted) {
      _replace((rows) => id == null ? [...rows, saved] : [for (final row in rows) row.id == id ? saved : row]);
    }
    return saved;
  }

  Future<void> delete(String id) async {
    await ref.read(timetableRepositoryProvider).delete(id);
    if (ref.mounted) {
      _replace(
        (rows) => [
          for (final row in rows)
            if (row.id != id) row,
        ],
      );
    }
  }

  void _replace(List<Timetable> Function(List<Timetable> rows) change) {
    final now = state.requireValue;
    state = AsyncData((terms: now.terms, timetables: change(now.timetables)));
  }
}
