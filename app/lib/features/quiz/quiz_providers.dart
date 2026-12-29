import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import '../event/presentation/providers/server_clock.dart';
import 'data/repositories/quiz_repository.dart';
import 'domain/entities/quiz.dart';

final quizRepositoryProvider = Provider<QuizRepository>((ref) => QuizRepository(ref.watch(dioProvider)));

/// 로그인이 바뀌면 다시 받는다.
QuizRepository _mine(Ref ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(quizRepositoryProvider);
}

final quizzesProvider = FutureProvider.autoDispose<List<QuizSummary>>((ref) => _mine(ref).getQuizzes());

/// 만들어 두고 나온 방과 서버에 맞춘 시계. 기다리는 시간이 끝난 방은 다시 받아 뺀다.
final hostingRoomsProvider = FutureProvider.autoDispose<({List<HostingRoom> rooms, ServerClock clock})>((ref) async {
  final rooms = await _mine(ref).getHosting();
  final clock = ServerClock(rooms.isEmpty ? DateTime.now() : rooms.first.now);
  if (rooms.isNotEmpty) {
    final first = rooms.map((it) => it.deadline).reduce((a, b) => a.isBefore(b) ? a : b).difference(clock.now);
    const least = Duration(seconds: 1);
    final timer = Timer(first < least ? least : first, ref.invalidateSelf);
    ref.onDispose(timer.cancel);
  }
  return (rooms: rooms, clock: clock);
});

final quizProvider = FutureProvider.autoDispose.family<Quiz, String>((ref, id) => _mine(ref).getQuiz(id));

final quizResultsProvider = FutureProvider.autoDispose<List<QuizPast>>((ref) => _mine(ref).getResults());

final quizResultProvider = FutureProvider.autoDispose.family<QuizResult, ({String roomId, String round})>(
  (ref, key) => _mine(ref).getResult(key.roomId, key.round),
);

/// 문제 사진. 서버가 준 주소로 받는다.
final quizPhotoProvider = FutureProvider.autoDispose.family<Uint8List, String>(
  (ref, path) => ref.watch(quizRepositoryProvider).getPhoto(path),
);
