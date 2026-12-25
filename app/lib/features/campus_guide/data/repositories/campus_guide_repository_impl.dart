import '../../../notice/data/models/notice_model.dart';
import '../../../notice/data/repositories/guard_request.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../domain/entities/cafeteria.dart';
import '../../domain/entities/graduate_school.dart';
import '../../domain/entities/professor.dart';
import '../../domain/repositories/campus_guide_repository.dart';
import '../datasources/campus_guide_remote_data_source.dart';
import '../models/campus_guide_model.dart';

class CampusGuideRepositoryImpl implements CampusGuideRepository {
  const CampusGuideRepositoryImpl(this._remote);

  final CampusGuideRemoteDataSource _remote;

  @override
  Future<List<GraduateSchool>> getGraduateSchools() => _rows(_remote.getGraduateSchools, graduateSchoolFromJson);

  @override
  Future<List<Notice>> getGraduateNotices(String name) => _rows(() => _remote.getGraduateNotices(name), noticeFromJson);

  @override
  Future<List<Professor>> getProfessors() => _rows(_remote.getProfessors, professorFromJson);

  @override
  Future<List<String>> getSimilarProfessorIds(String query) =>
      guardRequest(() async => (await _remote.getSimilarProfessorIds(query)).cast<String>());

  @override
  Future<Professor> getProfessor(String id) =>
      guardRequest(() async => professorFromJson(await _remote.getProfessor(id)));

  @override
  Future<List<Cafeteria>> getCafeterias() => _rows(_remote.getCafeterias, cafeteriaFromJson);

  Future<List<T>> _rows<T>(Future<List<dynamic>> Function() request, T Function(Map<String, dynamic>) fromJson) =>
      guardRequest(() async => [for (final row in await request()) fromJson(row as Map<String, dynamic>)]);
}
