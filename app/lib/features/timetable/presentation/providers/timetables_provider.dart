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

  /// 새로 가져온 시간표를 돌려준다. 모두 가져온 뒤면 비어 있다.
  Future<List<Timetable>> importTaken() async {
    final before = {for (final row in state.requireValue.timetables) row.id};
    final found = await ref.read(timetableRepositoryProvider).importTaken();
    if (ref.mounted) state = AsyncData(found);
    return [
      for (final row in found.timetables)
        if (!before.contains(row.id)) row,
    ];
  }

  Future<void> delete(String id) async {
    await ref.read(timetableRepositoryProvider).delete(id);
    if (!ref.mounted) return;
    final removed = state.requireValue.timetables.firstWhere((row) => row.id == id);
    _replace((rows) {
      final left = [
        for (final row in rows)
          if (row.id != id) row,
      ];
      // 대표를 지우면 서버처럼 그 학기에 처음 만든 시간표가 대표가 된다
      final next = removed.main ? left.where((row) => _isSameTerm(row, removed)).firstOrNull : null;
      return next == null ? left : _withMain(left, next);
    });
  }

  Future<void> setMain(Timetable timetable) async {
    await ref.read(timetableRepositoryProvider).setMain(timetable.id);
    if (ref.mounted) _replace((rows) => _withMain(rows, timetable));
  }

  bool _isSameTerm(Timetable a, Timetable b) => a.year == b.year && a.termCode == b.termCode;

  List<Timetable> _withMain(List<Timetable> rows, Timetable main) => [
    for (final row in rows)
      if (_isSameTerm(row, main))
        (
          id: row.id,
          year: row.year,
          termCode: row.termCode,
          name: row.name,
          lectures: row.lectures,
          missingCount: row.missingCount,
          main: row.id == main.id,
        )
      else
        row,
  ];

  void _replace(List<Timetable> Function(List<Timetable> rows) change) {
    final now = state.requireValue;
    state = AsyncData((terms: now.terms, timetables: change(now.timetables), attending: now.attending));
  }
}
