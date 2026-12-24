import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../classic_providers.dart';
import '../../domain/entities/classic.dart';

final classicProgressProvider = FutureProvider.autoDispose<ClassicProgress>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(classicRepositoryProvider).getProgress();
});

final classicBooksProvider = FutureProvider.autoDispose<List<ClassicBook>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(classicRepositoryProvider).getBooks();
});

final classicExamsProvider = FutureProvider.autoDispose<List<ClassicExam>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(classicRepositoryProvider).getExams();
});
