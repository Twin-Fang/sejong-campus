import 'dart:typed_data';

import '../entities/exam.dart';

/// 족보를 사고파는 약속. 실패하면 모두 AppException을 던진다.
abstract interface class ExamRepository {
  Future<ExamPageResult> getExams(ExamView view, String query, ExamKind? kind, int page);

  Future<ExamDetail> getExam(String id);

  /// 읽을 수 없게 줄인 첫 장(PNG).
  Future<Uint8List> getPreview(String id);

  Future<Uint8List> getFile(String id, String fileId);

  Future<ExamCourses> getCourses();

  /// 그 학기에 그 과목을 연 교수. 학교에서 받지 못하면 비어 있다.
  Future<List<String>> getInstructors(String courseNumber);

  Future<ExamFile> upload(PickedExamFile file);

  /// 만든 자료의 id를 준다.
  Future<String> create(ExamDraft draft);

  Future<void> setOnSale(String id, bool onSale);

  /// [price]는 화면에서 안내한 가격이다. 그사이 바뀌었으면 사지 않고 오류가 난다.
  Future<void> purchase(String id, int price);

  Future<void> setRating(String id, ExamRating rating, bool on);

  Future<void> report(String id, String reason);

  /// [detail]은 [ExamRefundReason.other]일 때 직접 적은 이유다.
  Future<void> requestRefund(String id, ExamRefundReason reason, String detail);

  Future<List<Exam>> findTakedownTargets(String query);

  Future<void> requestTakedown({
    required String materialId,
    required String name,
    required String email,
    required String reason,
  });
}
