import 'dart:typed_data';

import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/exam.dart';
import '../../domain/repositories/exam_repository.dart';
import '../datasources/exam_remote_data_source.dart';
import '../models/exam_model.dart';

class ExamRepositoryImpl implements ExamRepository {
  const ExamRepositoryImpl(this._remote);

  final ExamRemoteDataSource _remote;

  @override
  Future<ExamPageResult> getExams(ExamView view, String query, ExamKind? kind, int page) => guardRequest(() async {
    final json = await _remote.getExams({'view': view.code, 'query': query, 'kind': ?kind?.code, 'page': page});
    final meta = json['page'] as Map<String, dynamic>;
    return (
      rows: [for (final row in json['content'] as List) examFromJson(row as Map<String, dynamic>)],
      total: meta['totalElements'] as int,
      pages: meta['totalPages'] as int,
    );
  });

  @override
  Future<ExamDetail> getExam(String id) => guardRequest(() async => examDetailFromJson(await _remote.getExam(id)));

  @override
  Future<Uint8List> getPreview(String id) => guardRequest(() => _remote.getPreview(id));

  @override
  Future<Uint8List> getFile(String id, String fileId) => guardRequest(() => _remote.getFile(id, fileId));

  @override
  Future<ExamCourses> getCourses() => guardRequest(() async {
    final json = await _remote.getCourses();
    return (
      received: json['received'] as bool,
      courses: [
        for (final course in json['courses'] as List)
          (
            courseNumber: (course as Map<String, dynamic>)['courseNumber'] as String,
            name: course['name'] as String,
            termName: course['termName'] as String,
          ),
      ],
    );
  });

  @override
  Future<List<String>> getInstructors(String courseNumber) =>
      guardRequest(() async => (await _remote.getInstructors(courseNumber)).cast<String>());

  @override
  Future<ExamFile> upload(PickedExamFile file) =>
      guardRequest(() async => examFileFromJson(await _remote.upload(file.name, file.bytes)));

  @override
  Future<String> create(ExamDraft draft) => guardRequest(() async {
    final json = await _remote.create({
      'kind': draft.kind.code,
      'courseNumber': draft.courseNumber,
      'instructor': draft.instructor,
      'description': draft.description,
      'fileIds': draft.fileIds,
    });
    return json['id'] as String;
  });

  @override
  Future<void> setOnSale(String id, bool onSale) => guardRequest(() => _remote.setOnSale(id, onSale));

  @override
  Future<void> purchase(String id, int price) => guardRequest(() => _remote.purchase(id, price));

  @override
  Future<void> setRating(String id, ExamRating rating, bool on) =>
      guardRequest(() => _remote.setRating(id, rating.name, on));

  @override
  Future<void> report(String id, String reason) => guardRequest(() => _remote.report(id, reason));

  @override
  Future<void> requestRefund(String id, ExamRefundReason reason, String detail) =>
      guardRequest(() => _remote.requestRefund(id, reason.code, detail));

  @override
  Future<List<Exam>> findTakedownTargets(String query) => guardRequest(
    () async => [for (final row in await _remote.findTakedownTargets(query)) examFromJson(row as Map<String, dynamic>)],
  );

  @override
  Future<void> requestTakedown({
    required String materialId,
    required String name,
    required String email,
    required String reason,
  }) => guardRequest(
    () => _remote.requestTakedown({'materialId': materialId, 'name': name, 'email': email, 'reason': reason}),
  );
}
