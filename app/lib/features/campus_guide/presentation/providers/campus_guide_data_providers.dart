import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../notice/domain/entities/notice.dart';
import '../../campus_guide_providers.dart';
import '../../domain/entities/cafeteria.dart';
import '../../domain/entities/graduate_school.dart';
import '../../domain/entities/professor.dart';

final graduateSchoolsProvider = FutureProvider.autoDispose<List<GraduateSchool>>(
  (ref) => ref.watch(campusGuideRepositoryProvider).getGraduateSchools(),
);

final graduateNoticesProvider = FutureProvider.autoDispose.family<List<Notice>, String>(
  (ref, name) => ref.watch(campusGuideRepositoryProvider).getGraduateNotices(name),
);

/// 교수가 수백 명이라 한 번에 받아 화면에서 거른다.
final professorsProvider = FutureProvider.autoDispose<List<Professor>>(
  (ref) => ref.watch(campusGuideRepositoryProvider).getProfessors(),
);

/// 검색어와 뜻이 가까운 교수의 id. 못 찾았다는 안내가 오래 밀리지 않게 5초까지만 기다린다.
final similarProfessorIdsProvider = FutureProvider.autoDispose.family<List<String>, String>(
  (ref, query) =>
      ref.watch(campusGuideRepositoryProvider).getSimilarProfessorIds(query).timeout(const Duration(seconds: 5)),
);

final professorProvider = FutureProvider.autoDispose.family<Professor, String>(
  (ref, id) => ref.watch(campusGuideRepositoryProvider).getProfessor(id),
);

final cafeteriasProvider = FutureProvider.autoDispose<List<Cafeteria>>(
  (ref) => ref.watch(campusGuideRepositoryProvider).getCafeterias(),
);
