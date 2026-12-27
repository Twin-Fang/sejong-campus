import '../../../notice/domain/entities/notice.dart';
import '../entities/cafeteria.dart';
import '../entities/graduate_school.dart';
import '../entities/professor.dart';

/// 대학원, 연구실, 교내 식당 정보. 실패하면 AppException을 던진다.
abstract interface class CampusGuideRepository {
  Future<List<GraduateSchool>> getGraduateSchools();

  /// 그 대학원 게시판의 최근 공지 10건.
  Future<List<Notice>> getGraduateNotices(String name);

  Future<List<Professor>> getProfessors();

  /// 연구분야의 뜻이 [query]와 가까운 교수의 id. 가까운 순서이고, AI가 답하지 못하면 비어 있다.
  Future<List<String>> getSimilarProfessorIds(String query);

  Future<Professor> getProfessor(String id);

  Future<List<Cafeteria>> getCafeterias();
}
