import '../entities/evaluation.dart';

/// 실패하면 AppException을 던진다.
abstract interface class EvaluationRepository {
  Future<EvaluationTerm> getEvaluations();

  /// 이미 끝낸 강의평가의 문항은 없다.
  Future<EvaluationForm> getForm(EvaluationCourse course);

  /// 초안만 만들고 학교에는 보내지 않는다.
  Future<EvaluationDraft> draft(EvaluationCourse course);

  /// 학교에 실제로 등록한다. 등록한 강의평가는 고칠 수 없다.
  Future<void> submitSurvey(EvaluationCourse course, SurveyInput input);

  Future<void> submitOpinion(EvaluationCourse course, OpinionInput input);
}
