import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/classic.dart';
import '../../domain/repositories/classic_repository.dart';
import '../datasources/classic_remote_data_source.dart';
import '../models/classic_model.dart';

class ClassicRepositoryImpl implements ClassicRepository {
  const ClassicRepositoryImpl(this._remote);

  final ClassicRemoteDataSource _remote;

  @override
  Future<ClassicProgress> getProgress() =>
      guardRequest(() async => classicProgressFromJson(await _remote.getProgress()));

  @override
  Future<List<ClassicBook>> getBooks() => guardRequest(
    () async => [for (final row in await _remote.getBooks()) classicBookFromJson(row as Map<String, dynamic>)],
  );

  @override
  Future<List<ClassicExam>> getExams() => guardRequest(
    () async => [for (final row in await _remote.getExams()) classicExamFromJson(row as Map<String, dynamic>)],
  );

  @override
  Future<ClassicReservation> reserve(ClassicBook book, ClassicExam exam) =>
      guardRequest(() async => classicReservationFromJson(await _remote.reserve(classicRequestToJson(book, exam))));

  @override
  Future<void> cancel(String reservationId) => guardRequest(() => _remote.cancel(reservationId));
}
