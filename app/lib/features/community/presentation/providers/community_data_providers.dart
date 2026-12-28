import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/network/student_value.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../community_providers.dart';
import '../../domain/entities/comment.dart';
import '../../domain/entities/community_notification.dart';
import '../../domain/entities/moderation.dart';
import '../../domain/entities/paged.dart';
import '../../domain/entities/post.dart';
import '../community_labels.dart';
import '../widgets/similar_posts.dart';

// 모두 StudentValueNotifier라서 로그아웃하거나 계정이 바뀌면 앞 학생의 값을 버린다

const _maxNext = 3;

/// 게시판과 읽지 않은 알림 수.
typedef CommunityHead = ({List<Board> boards, int unread});

/// 끝에서 다른 글로 이어 줄 글.
typedef AfterPost = ({String id, String boardId, bool justPosted});

typedef NextPostList = ({String title, List<PostSummary> posts});

typedef HomePosts = ({bool isPopular, List<PostSummary> posts});

/// 글 하나와 그 댓글.
typedef PostThread = ({Post post, List<Comment> comments});

/// 내 정보의 커뮤니티 활동.
typedef MyActivity = ({List<PostSummary> posts, List<MyComment> comments, List<BlockedStudent> blocks});

/// 목록에서 고른 공간과 게시판(null이면 전체), 검색어.
typedef PostFilter = ({String? space, String? boardId, String query});

final communityHeadProvider = AsyncNotifierProvider.autoDispose<StudentValueNotifier<CommunityHead>, CommunityHead?>(
  () => StudentValueNotifier((ref) async {
    final repository = ref.watch(communityRepositoryProvider);
    final [boards, unread] = await Future.wait<Object>([repository.getBoards(), repository.getUnreadCount()]);
    return (boards: boards as List<Board>, unread: unread as int);
  }),
);

/// 읽지 않은 알림이 있는지. 이용에 동의하기 전에는 받지 않는다.
final hasUnreadProvider = Provider.autoDispose<bool>((ref) {
  if (!ref.watch(consentedProvider)) return false;
  return (ref.watch(communityHeadProvider).value?.unread ?? 0) > 0;
});

/// 로그인했고 이용에 동의했는지. 로그인이 바뀌어 다시 읽는 중이면 앞 학생의 값이라 아니라고 본다.
final consentedProvider = Provider.autoDispose<bool>((ref) {
  if (ref.watch(sessionTokenProvider) == null) return false;
  final me = ref.watch(meProvider);
  return !me.isReloading && (me.value?.communityConsented ?? false);
});

/// 홈과 커뮤니티의 첫 화면에 보일 글: 인기 글, 없으면 최근 글.
final homePostsProvider = AsyncNotifierProvider.autoDispose<StudentValueNotifier<HomePosts>, HomePosts?>(
  () => StudentValueNotifier((ref) async {
    final repository = ref.watch(communityRepositoryProvider);
    final popular = await repository.getPopularPosts();
    if (popular.isNotEmpty) return (isPopular: true, posts: popular);
    return (isPopular: false, posts: (await repository.getPosts(size: 3)).items);
  }),
);

/// 글 끝에 보일 글: 같은 공간의 인기 글, 방금 올린 글이면 같은 주제의 다른 글.
final nextPostsProvider = AsyncNotifierProvider.autoDispose
    .family<StudentValueNotifier<NextPostList>, NextPostList?, AfterPost>(
      (after) => StudentValueNotifier((ref) async {
        final repository = ref.watch(communityRepositoryProvider);
        final board = (await repository.getBoards()).where((board) => board.id == after.boardId).firstOrNull;
        if (after.justPosted && board != null) {
          // 방금 올린 글을 빼도 세 개가 남게 하나 더 받는다
          final found = await repository.getPosts(boardId: board.id, size: _maxNext + 1);
          return (
            title: '${board.topic}의 다른 글',
            posts: found.items.where((post) => post.id != after.id).take(_maxNext).toList(),
          );
        }
        final space = spaces.where((space) => space.$1 == board?.space).firstOrNull;
        return (
          title: space == null ? '인기 글' : '${space.$2} 인기 글',
          posts: await repository.getPopularPosts(space: space?.$1, excludeId: after.id),
        );
      }),
    );

/// 커뮤니티 첫 화면의 새 글. 장터 글은 장터 구역에 있어 빼고, 빼고도 남도록 넉넉히 받는다.
final recentPostsProvider =
    AsyncNotifierProvider.autoDispose<StudentValueNotifier<List<PostSummary>>, List<PostSummary>?>(
      () => StudentValueNotifier((ref) async {
        final found = await ref.watch(communityRepositoryProvider).getPosts(size: 50);
        return found.items.where((post) => !hasOwnPart(post.boardId)).toList();
      }),
    );

final boardsProvider = AsyncNotifierProvider.autoDispose<StudentValueNotifier<List<Board>>, List<Board>?>(
  () => StudentValueNotifier((ref) => ref.watch(communityRepositoryProvider).getBoards()),
);

final postListProvider = AsyncNotifierProvider.autoDispose
    .family<PagedNotifier<PostSummary>, Paged<PostSummary>?, PostFilter>(
      (filter) => PagedNotifier(
        (ref, page, size) => ref
            .read(communityRepositoryProvider)
            .getPosts(space: filter.space, boardId: filter.boardId, query: filter.query, page: page, size: size),
        idOf: (post) => post.id,
      ),
    );

final similarPostsProvider = FutureProvider.autoDispose.family<List<PostSummary>, PostFilter>((ref, filter) {
  ref.watch(sessionTokenProvider);
  return ref
      .watch(communityRepositoryProvider)
      .getSimilarPosts(space: filter.space, boardId: filter.boardId, query: filter.query)
      .timeout(similarTimeout);
});

final notificationsProvider =
    AsyncNotifierProvider.autoDispose<PagedNotifier<CommunityNotification>, Paged<CommunityNotification>?>(
      () => PagedNotifier(
        (ref, page, size) => ref.read(communityRepositoryProvider).getNotifications(page: page, size: size),
        idOf: (notification) => notification.id,
      ),
    );

final myPostsProvider = AsyncNotifierProvider.autoDispose<StudentValueNotifier<List<PostSummary>>, List<PostSummary>?>(
  () => StudentValueNotifier((ref) => ref.watch(communityRepositoryProvider).getMyPosts()),
);

final scrapsProvider = AsyncNotifierProvider.autoDispose<StudentValueNotifier<List<PostSummary>>, List<PostSummary>?>(
  () => StudentValueNotifier((ref) => ref.watch(communityRepositoryProvider).getScraps()),
);

/// 사진의 내용. [postId]가 null이면 아직 글에 붙이지 않은, 내가 올린 사진이다.
final attachmentImageProvider = FutureProvider.autoDispose.family<Uint8List, ({String? postId, String id})>(
  (ref, key) => ref.watch(communityRepositoryProvider).getFile(key.postId, key.id),
);

final postThreadProvider = AsyncNotifierProvider.autoDispose.family<PostThreadNotifier, PostThread?, String>(
  PostThreadNotifier.new,
);

final myActivityProvider = AsyncNotifierProvider.autoDispose<StudentValueNotifier<MyActivity>, MyActivity?>(
  () => StudentValueNotifier((ref) async {
    final repository = ref.watch(communityRepositoryProvider);
    final [posts, comments, blocks] = await Future.wait<List<Object>>([
      repository.getMyPosts(),
      repository.getMyComments(),
      repository.getBlocks(),
    ]);
    return (
      posts: posts as List<PostSummary>,
      comments: comments as List<MyComment>,
      blocks: blocks as List<BlockedStudent>,
    );
  }),
);

class PostThreadNotifier extends StudentValueNotifier<PostThread> {
  PostThreadNotifier(this._id)
    : super((ref) async {
        final repository = ref.watch(communityRepositoryProvider);
        final [post, comments] = await Future.wait<Object>([repository.getPost(_id), repository.getComments(_id)]);
        return (post: post as Post, comments: comments as List<Comment>);
      });

  final String _id;

  /// 댓글만 다시 받는다.
  Future<void> reloadComments() async {
    final ref = this.ref;
    final comments = await ref.read(communityRepositoryProvider).getComments(_id);
    if (!ref.mounted) return;
    if (state.value case final thread?) put((post: thread.post, comments: comments));
  }
}

/// 이어 받는 목록.
class PagedNotifier<T> extends StudentValueNotifier<Paged<T>> {
  PagedNotifier(this._fetch, {required this._idOf}) : super((ref) => _fetch(ref, 0, pageSize));

  // 서버가 한 번에 주는 가장 큰 수(100)만큼의 쪽
  static const _maxPages = 5;

  final Future<Paged<T>> Function(Ref ref, int page, int size) _fetch;
  final String Function(T item) _idOf;

  Future<void> loadMore() async {
    final ref = this.ref;
    final page = state.value!.pages;
    final next = await _fetch(ref, page, pageSize);
    if (!ref.mounted) return;
    // 그사이 새 글이 올라오면 앞에서 본 것이 다음 쪽에 또 온다
    final seen = state.value!.items;
    final ids = seen.map(_idOf).toSet();
    put(
      Paged(
        items: [...seen, ...next.items.where((item) => !ids.contains(_idOf(item)))],
        total: next.total,
        pages: next.pages,
      ),
    );
  }

  /// 보던 자리가 남게, 이어 받은 만큼을 한 번에 다시 받는다.
  Future<void> refresh() async {
    final ref = this.ref;
    final pages = min(state.value?.pages ?? 1, _maxPages);
    final fresh = await _fetch(ref, 0, pages * pageSize);
    if (ref.mounted) put(fresh);
  }
}
