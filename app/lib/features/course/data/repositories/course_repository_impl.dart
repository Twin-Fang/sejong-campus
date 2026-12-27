import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/course.dart';
import '../../domain/repositories/course_repository.dart';
import '../datasources/course_remote_data_source.dart';
import '../models/course_models.dart';

class CourseRepositoryImpl implements CourseRepository {
  const CourseRepositoryImpl(this._remote);

  final CourseRemoteDataSource _remote;

  @override
  Future<CourseConnection> getConnection() =>
      guardRequest(() async => connectionFromJson(await _remote.get<Map<String, dynamic>>('/connection')));

  @override
  Future<void> connect() => guardRequest(() => _remote.post('/connection'));

  @override
  Future<void> disconnect() => guardRequest(() => _remote.delete('/connection'));

  @override
  Future<void> refresh() => guardRequest(() => _remote.post('/refresh'));

  @override
  Future<MyCourses> getCourses() =>
      guardRequest(() async => coursesFromJson(await _remote.get<Map<String, dynamic>>('/courses')));

  @override
  Future<List<CourseTask>> getDeadlines() =>
      guardRequest(() async => tasksFromJson(await _remote.get<List<dynamic>>('/deadlines')));

  @override
  Future<CourseDetail> getCourse(int id) =>
      guardRequest(() async => courseDetailFromJson(await _remote.get<Map<String, dynamic>>('/courses/$id')));

  @override
  Future<Set<CourseInfo>> setInfo(CourseInfo info, bool shown) => guardRequest(
    () async => hiddenInfoFromJson(
      await _remote.patch('/course-info', {
        'info': {courseInfoCodes[info]!: shown},
      }),
    ),
  );

  @override
  Future<Set<String>> setNotifications(int courseId, Iterable<String> kinds, bool enabled) => guardRequest(
    () async => mutedKindsFromJson(
      await _remote.patch('/courses/$courseId/notifications', {
        'kinds': {for (final kind in kinds) kind: enabled},
      }),
    ),
  );

  @override
  Future<CoursePosts> getPosts(int courseId, CoursePostKind kind, {required int page}) => guardRequest(
    () async => postPageFromJson(
      await _remote.get<Map<String, dynamic>>('/courses/$courseId/posts', {'kind': _code(kind), 'page': page}),
    ),
  );

  @override
  Future<CoursePostDetail> getPost(String id) =>
      guardRequest(() async => postDetailFromJson(await _remote.get<Map<String, dynamic>>(_post(id))));

  @override
  Future<void> readPost(String id) => guardRequest(() => _remote.put('${_post(id)}/read'));

  @override
  Future<void> readPosts(int courseId, CoursePostKind kind) =>
      guardRequest(() => _remote.put('/courses/$courseId/posts/read', {'kind': _code(kind)}));

  String _code(CoursePostKind kind) => kind.name.toUpperCase();

  // 글의 id는 알림의 주소에서 올 수 있다
  String _post(String id) => '/posts/${Uri.encodeComponent(id)}';
}
