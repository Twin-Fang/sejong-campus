import '../../../notice/domain/entities/notice_category.dart';
import '../entities/home_data.dart';

/// 홈의 구역마다 따로 받는 값. 실패하면 AppException을 던진다.
abstract interface class HomeRepository {
  Future<List<CampusEvent>> getCampusEvents();

  /// [page]는 0부터, [category]가 null이면 모든 분야다. [department]의 게시판 글이 함께 온다.
  /// [departmentOnly]면 [department]와 그 단과대학의 게시판 글만 온다.
  Future<OpenPage> getOpenPage({
    required int page,
    NoticeCategory? category,
    String? department,
    bool departmentOnly = false,
  });

  /// 글이 있는 분야와 그 수.
  Future<Map<NoticeCategory, int>> getOpenCategories(String? department);

  /// 해마다 비슷한 때에 올라와 60일 안에 다시 올라올 만한 공지.
  Future<List<UpcomingNotice>> getUpcoming();

  /// 지금 모집하는 연구실 글.
  Future<List<LabRecruit>> getLabRecruits();

  Future<List<Recommendation>> getRecommendations();

  Future<List<ContestPick>> getPicks(PickKind kind);

  Future<void> addInterest(NoticeCategory category);

  /// 학사일정. 읽지 못하면 빈 목록이다.
  Future<List<ScheduleRow>> getSchedule();
}
