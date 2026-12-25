import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../course_providers.dart';
import '../../domain/entities/course.dart';

// 처음 모으는 데 1분쯤 걸린다. 그동안 이 간격으로 다 모았는지 본다
const _collectingInterval = Duration(seconds: 4);

const _none = (connected: false, passwordRequired: false, collecting: false, checkedAt: null);

/// 집현캠퍼스 연결. 로그인하지 않았으면 연결하지 않은 것과 같다. 모으는 동안에는 스스로 다시 받는다.
final courseConnectionProvider = FutureProvider.autoDispose<CourseConnection>((ref) async {
  if (ref.watch(sessionTokenProvider) == null) return _none;
  final connection = await ref.watch(courseRepositoryProvider).getConnection();
  if (connection.collecting && ref.mounted) {
    final timer = Timer(_collectingInterval, ref.invalidateSelf);
    ref.onDispose(timer.cancel);
  }
  return connection;
});

/// 연결했을 때만 받는다. 새로 다 모으면(checkedAt) 스스로 다시 받는다.
Future<T> _whenConnected<T>(Ref ref, T none, Future<T> Function() load) async {
  final (connected, _) = await ref.watch(courseConnectionProvider.selectAsync((it) => (it.connected, it.checkedAt)));
  return connected ? load() : none;
}

/// 연결하지 않았으면 null이다.
final myCoursesProvider = FutureProvider.autoDispose<MyCourses?>(
  (ref) => _whenConnected(ref, null, () => ref.read(courseRepositoryProvider).getCourses()),
);

/// 모든 과목의 끝내지 않은 과제와 영상. 연결하지 않았으면 비어 있다.
final courseDeadlinesProvider = FutureProvider.autoDispose<List<CourseTask>>(
  (ref) => _whenConnected(ref, const [], () => ref.read(courseRepositoryProvider).getDeadlines()),
);

final courseDetailProvider = FutureProvider.autoDispose.family<CourseDetail, int>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(courseRepositoryProvider).getCourse(id);
});

final coursePostProvider = FutureProvider.autoDispose.family<CoursePostDetail, String>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(courseRepositoryProvider).getPost(id);
});

typedef CoursePostList = ({int courseId, CoursePostKind kind});

/// 한 과목의 공지나 자료. 더 보기로 이어 받는다.
final coursePostsProvider = AsyncNotifierProvider.autoDispose.family<CoursePostsNotifier, CoursePosts, CoursePostList>(
  CoursePostsNotifier.new,
);

class CoursePostsNotifier extends AsyncNotifier<CoursePosts> {
  CoursePostsNotifier(this._list);

  final CoursePostList _list;
  int _loaded = 1;

  Future<CoursePosts> _get(int page) =>
      ref.read(courseRepositoryProvider).getPosts(_list.courseId, _list.kind, page: page);

  @override
  Future<CoursePosts> build() async {
    ref.watch(sessionTokenProvider);
    var page = await _get(0);
    for (var next = 1; next < _loaded; next++) {
      final more = await _get(next);
      page = (posts: [...page.posts, ...more.posts], total: more.total);
    }
    return page;
  }

  Future<void> loadMore() async {
    final before = state.requireValue;
    final more = await _get(_loaded);
    if (!ref.mounted) return;
    _loaded++;
    state = AsyncData((posts: [...before.posts, ...more.posts], total: more.total));
  }
}

/// 글을 읽었다고 알리고, 새 글 표시가 있는 화면을 다시 받는다.
Future<void> readCoursePost(ProviderContainer container, CoursePost post) async {
  if (!post.unread) return;
  await container.read(courseRepositoryProvider).readPost(post.id);
  refreshNewPosts(container);
}

void refreshNewPosts(ProviderContainer container) => container
  ..invalidate(myCoursesProvider)
  ..invalidate(courseDetailProvider)
  ..invalidate(coursePostsProvider);
