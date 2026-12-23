import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/timetable.dart';
import '../../domain/repositories/timetable_repository.dart';
import '../datasources/timetable_remote_data_source.dart';
import '../models/timetable_model.dart';

class TimetableRepositoryImpl implements TimetableRepository {
  const TimetableRepositoryImpl(this._remote);

  final TimetableRemoteDataSource _remote;

  @override
  Future<Timetables> getTimetables() => guardRequest(() async => timetablesFromJson(await _remote.getTimetables()));

  @override
  Future<LectureSearchResult> searchLectures(Term term, String query) =>
      guardRequest(() async => lectureSearchFromJson(await _remote.searchLectures(term.year, term.code, query)));

  @override
  Future<Timetable> save(String? id, {required Term term, required String name, required List<String> lectureKeys}) =>
      guardRequest(
        () async => timetableFromJson(
          await _remote.save(id, {'year': term.year, 'termCode': term.code, 'name': name, 'lectureKeys': lectureKeys}),
        ),
      );

  @override
  Future<void> delete(String id) => guardRequest(() => _remote.delete(id));
}
