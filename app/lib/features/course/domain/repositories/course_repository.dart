import '../entities/course.dart';

/// 집현캠퍼스에서 가져온 내 과목. 실패하면 AppException을 던진다.
/// 까닭이 SCHOOL_LOGIN_REQUIRED면 학교 비밀번호를 다시 받은 뒤 부른다.
abstract interface class CourseRepository {
  Future<CourseConnection> getConnection();

  /// 동의하고 연결한다. 비밀번호를 다시 받은 뒤에 부르면 멈췄던 모으기를 잇는다.
  Future<void> connect();

  /// 가져온 것을 바로 지운다.
  Future<void> disconnect();

  /// 지금 다시 가져온다. 10분에 한 번 할 수 있다.
  Future<void> refresh();

  Future<MyCourses> getCourses();

  /// 모든 과목의 끝내지 않은 과제와 영상. 마감이 가까운 것부터다.
  Future<List<CourseTask>> getDeadlines();

  Future<CourseDetail> getCourse(int id);

  Future<CoursePosts> getPosts(int courseId, CoursePostKind kind, {required int page});

  Future<CoursePostDetail> getPost(String id);

  Future<void> readPost(String id);

  Future<void> readPosts(int courseId, CoursePostKind kind);
}
