import 'dart:typed_data';

import '../entities/student_news.dart';

/// 학생과 동아리, 단체가 올리는 교내 소식. 실패하면 AppException을 던진다.
abstract interface class StudentNewsRepository {
  Future<List<StudentNews>> getLive();

  /// 끝난 것도 준다.
  Future<List<StudentNews>> getSaved();

  Future<StudentNews> getOne(String id);

  /// 내 이름으로 올린 것과 내가 운영하는 동아리, 맡은 단체의 것.
  Future<List<MyStudentNews>> getMine();

  Future<MyStudentNews> getMyOne(String id);

  Future<Uint8List> getPoster(String path);

  /// 올린 그림의 번호.
  Future<String> uploadPoster(Uint8List bytes);

  /// [id]가 null이면 새로 신청한다. 신청한 소식의 번호를 준다.
  Future<String> save(String? id, StudentNewsInput input);

  Future<void> takeDown(String id);

  Future<void> delete(String id);

  Future<void> setSaved(String id, {required bool saved});

  Future<void> report(String id, StudentNewsReportReason reason);
}
