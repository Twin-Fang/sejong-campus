import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/evaluation.dart';
import '../../domain/repositories/evaluation_repository.dart';
import '../datasources/evaluation_remote_data_source.dart';
import '../models/evaluation_models.dart';

class EvaluationRepositoryImpl implements EvaluationRepository {
  const EvaluationRepositoryImpl(this._remote);

  final EvaluationRemoteDataSource _remote;

  @override
  Future<EvaluationTerm> getEvaluations() =>
      guardRequest(() async => evaluationTermFromJson(await _remote.getEvaluations()));

  @override
  Future<EvaluationForm> getForm(EvaluationCourse course) =>
      guardRequest(() async => evaluationFormFromJson(await _remote.getForm(course.courseNumber, course.section)));

  @override
  Future<EvaluationDraft> draft(EvaluationCourse course) =>
      guardRequest(() async => evaluationDraftFromJson(await _remote.draft(course.courseNumber, course.section)));

  @override
  Future<void> submitSurvey(EvaluationCourse course, SurveyInput input) =>
      guardRequest(() => _remote.submitSurvey(course.courseNumber, course.section, surveyInputToJson(input)));

  @override
  Future<void> submitOpinion(EvaluationCourse course, OpinionInput input) =>
      guardRequest(() => _remote.submitOpinion(course.courseNumber, course.section, opinionInputToJson(input)));
}
