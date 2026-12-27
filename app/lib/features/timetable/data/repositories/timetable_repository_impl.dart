import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/timetable.dart';
import '../../domain/entities/wizard.dart';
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
  Future<Timetables> importTaken() => guardRequest(() async => timetablesFromJson(await _remote.importTaken()));

  @override
  Future<void> setMain(String id) => guardRequest(() => _remote.setMain(id));

  @override
  Future<void> delete(String id) => guardRequest(() => _remote.delete(id));

  @override
  Future<WizardStart> startWizard(Term term) =>
      guardRequest(() async => wizardStartFromJson(await _remote.startWizard(term.year, term.code)));

  @override
  Future<WizardWish> readWish(Term term, String text, WizardCondition condition, int price) => guardRequest(
    () async => wizardWishFromJson(
      await _remote.readWish({
        'year': term.year,
        'termCode': term.code,
        'text': text,
        'price': price,
        'condition': wizardConditionToJson(condition),
      }),
    ),
  );

  @override
  Future<WizardPlans> plan(
    Term term, {
    required List<String> required,
    required List<String> optional,
    required WizardCondition condition,
  }) => guardRequest(
    () async => wizardPlansFromJson(
      await _remote.plan({
        'year': term.year,
        'termCode': term.code,
        'required': required,
        'optional': optional,
        'condition': wizardConditionToJson(condition),
      }),
    ),
  );
}
