import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/network/student_value.dart';
import '../../domain/entities/feed_comment.dart';
import '../../domain/entities/feed_post.dart';
import '../../domain/entities/feed_profile.dart';
import '../../domain/entities/story.dart';
import '../../domain/entities/story_sticker.dart';
import '../../domain/repositories/feed_repository.dart';
import '../../feed_providers.dart';

// 서버가 한 번에 주는 가장 큰 수다
const _maxPage = 50;

/// 목록에서 벗어난 사진을 이만큼 더 들고 있어, 되돌아왔을 때 다시 받지 않는다.
const _photoStay = Duration(minutes: 2);

/// 목록에는 글의 id만 두고 내용은 [feedPostsProvider]에서 읽는다.
typedef FeedList = ({List<String> ids, String? nextCursor});

/// 어느 목록인지. [memberId]면 그 학생의 글, [saved]면 내가 저장한 글, 둘 다 아니면 피드다.
typedef FeedQuery = ({String? memberId, bool saved});

const FeedQuery feedQuery = (memberId: null, saved: false);
const FeedQuery savedQuery = (memberId: null, saved: true);

FeedQuery memberQuery(String memberId) => (memberId: memberId, saved: false);

/// 받은 사진 글의 지금 모습. 피드, 프로필, 상세가 같은 것을 봐서 좋아요와 저장이 어디서나 똑같다. 지운 글은 여기서 빠진다.
final feedPostsProvider = NotifierProvider<FeedPosts, Map<String, FeedPost>>(FeedPosts.new);

class FeedPosts extends Notifier<Map<String, FeedPost>> {
  final _busy = <String>{};

  @override
  Map<String, FeedPost> build() {
    ref.watch(sessionTokenProvider);
    return const {};
  }

  void put(Iterable<FeedPost> posts) => state = {...state, for (final post in posts) post.id: post};

  void change(String id, FeedPost Function(FeedPost post) change) {
    if (state[id] case final post?) state = {...state, id: change(post)};
  }

  void removeWhere(bool Function(FeedPost post) test) => state = {
    for (final MapEntry(:key, value: post) in state.entries)
      if (!test(post)) key: post,
  };

  /// 바로 바꾸고 요청이 실패하면 되돌린 뒤 오류를 던진다.
  Future<void> setLiked(String id, {required bool liked}) => _switch(
    'like $id',
    () => change(id, (post) => post.copyWith(liked: liked)),
    () => change(id, (post) => post.copyWith(liked: !liked)),
    () => ref.read(feedRepositoryProvider).setLike((kind: FeedTargetKind.post, id: id), liked: liked),
  );

  Future<void> setSaved(String id, {required bool saved}) => _switch(
    'save $id',
    () => change(id, (post) => post.copyWith(saved: saved)),
    () => change(id, (post) => post.copyWith(saved: !saved)),
    () async {
      await ref.read(feedRepositoryProvider).setSaved(id, saved: saved);
      ref.invalidate(feedListProvider(savedQuery));
    },
  );

  Future<void> _switch(String key, void Function() apply, void Function() undo, Future<void> Function() send) async {
    if (!_busy.add(key)) return;
    apply();
    try {
      await send();
    } catch (_) {
      undo();
      rethrow;
    } finally {
      _busy.remove(key);
    }
  }
}

final feedListProvider = AsyncNotifierProvider.autoDispose.family<FeedListNotifier, FeedList?, FeedQuery>(
  FeedListNotifier.new,
);

class FeedListNotifier extends StudentValueNotifier<FeedList> {
  FeedListNotifier(this._query) : super((ref) => _fetch(ref, _query, null, _query == feedQuery ? 10 : 30));

  // 돌아올 때마다 새로 받지 않고, 이만큼 지났을 때만 받는다
  static const _fresh = Duration(minutes: 3);

  final FeedQuery _query;
  DateTime _loadedAt = DateTime.now();

  static Future<FeedList> _fetch(Ref ref, FeedQuery query, String? cursor, int size) async {
    final repository = ref.read(feedRepositoryProvider);
    final page = await switch (query) {
      (memberId: final memberId?, saved: _) => repository.getMemberPosts(memberId, cursor: cursor, size: size),
      (memberId: _, saved: true) => repository.getSavedPosts(cursor: cursor, size: size),
      _ => repository.getPosts(cursor: cursor, size: size),
    };
    if (ref.mounted) ref.read(feedPostsProvider.notifier).put(page.posts);
    return (ids: [for (final post in page.posts) post.id], nextCursor: page.nextCursor);
  }

  Future<void> loadMore() async {
    final ref = this.ref;
    final cursor = state.value?.nextCursor;
    if (cursor == null) return;
    final next = await _fetch(ref, _query, cursor, _query == feedQuery ? 10 : 30);
    // 그사이 새로 고쳤으면 이어 붙일 자리가 아니다
    if (!ref.mounted || state.value?.nextCursor != cursor) return;
    put((ids: {...state.value!.ids, ...next.ids}.toList(), nextCursor: next.nextCursor));
  }

  /// 보던 자리가 남게, 이어 받은 만큼을 한 번에 다시 받는다.
  Future<void> refresh() async {
    final ref = this.ref;
    final count = state.value?.ids.length ?? 0;
    final fresh = await _fetch(ref, _query, null, count.clamp(_query == feedQuery ? 10 : 30, _maxPage));
    if (!ref.mounted) return;
    _loadedAt = DateTime.now();
    put(fresh);
  }

  /// 오래전에 받은 짧은 목록만 다시 받는다. 길게 내려 본 목록은 보던 자리를 지키려고 그대로 둔다.
  Future<void> refreshIfOld() async {
    if (DateTime.now().difference(_loadedAt) > _fresh && (state.value?.ids.length ?? 0) <= _maxPage) await refresh();
  }
}

/// 주소로 바로 연 글. 내용은 [feedPostsProvider]에서 읽는다.
final feedPostProvider = AsyncNotifierProvider.autoDispose.family<StudentValueNotifier<String>, String?, String>(
  (id) => StudentValueNotifier((ref) async {
    final post = await ref.read(feedRepositoryProvider).getPost(id);
    if (ref.mounted) ref.read(feedPostsProvider.notifier).put([post]);
    return post.id;
  }),
);

/// 피드나 스토리의 사진. 볼 수 없게 됐으면 404다.
final feedPhotoProvider = FutureProvider.autoDispose.family<Uint8List, String>((ref, path) async {
  ref.watch(sessionTokenProvider);
  final link = ref.keepAlive();
  Timer? leaving;
  ref
    ..onCancel(() => leaving = Timer(_photoStay, link.close))
    ..onResume(() => leaving?.cancel())
    ..onDispose(() => leaving?.cancel());
  try {
    return await ref.watch(feedRepositoryProvider).getPhoto(path);
  } catch (_) {
    link.close();
    rethrow;
  }
});

final feedCommentsProvider = AsyncNotifierProvider.autoDispose.family<FeedCommentsNotifier, List<FeedComment>?, String>(
  FeedCommentsNotifier.new,
);

class FeedCommentsNotifier extends StudentValueNotifier<List<FeedComment>> {
  FeedCommentsNotifier(this._postId) : super((ref) => _fetch(ref, _postId));

  final String _postId;
  final _busy = <String>{};

  static Future<List<FeedComment>> _fetch(Ref ref, String postId) async {
    final comments = await ref.read(feedRepositoryProvider).getComments(postId);
    final count = [
      for (final comment in comments) ...[comment, ...comment.replies],
    ].where((it) => it.author != null);
    if (ref.mounted) {
      ref.read(feedPostsProvider.notifier).change(postId, (post) => post.copyWith(commentCount: count.length));
    }
    return comments;
  }

  Future<void> reload() async {
    final ref = this.ref;
    final fresh = await _fetch(ref, _postId);
    if (ref.mounted) put(fresh);
  }

  /// 바로 바꾸고 요청이 실패하면 되돌린 뒤 오류를 던진다.
  Future<void> setLiked(String id, {required bool liked}) async {
    final ref = this.ref;
    if (!_busy.add(id)) return;
    _like(id, liked);
    try {
      await ref.read(feedRepositoryProvider).setLike((kind: FeedTargetKind.comment, id: id), liked: liked);
    } catch (_) {
      if (ref.mounted) _like(id, !liked);
      rethrow;
    } finally {
      _busy.remove(id);
    }
  }

  void _like(String id, bool liked) {
    FeedComment change(FeedComment it) => FeedComment(
      id: it.id,
      author: it.author,
      postAuthor: it.postAuthor,
      content: it.content,
      mine: it.mine,
      liked: it.id == id ? liked : it.liked,
      likeCount: it.likeCount + (it.id == id && liked != it.liked ? (liked ? 1 : -1) : 0),
      createdAt: it.createdAt,
      replies: it.replies.map(change).toList(),
      uploader: it.uploader,
    );
    if (state.value case final comments?) put(comments.map(change).toList());
  }
}

final storiesProvider = AsyncNotifierProvider.autoDispose<StoriesNotifier, List<StoryGroup>?>(StoriesNotifier.new);

class StoriesNotifier extends StudentValueNotifier<List<StoryGroup>> {
  StoriesNotifier() : super((ref) => ref.read(feedRepositoryProvider).getStories());

  final _liking = <String>{};

  /// 본 것으로 표시한다. 순서는 다음에 받을 때 바뀐다.
  void see(String storyId) => _change(storyId, (story) => story.copyWith(seen: true));

  /// 바로 바꾸고 요청이 실패하면 되돌린 뒤 오류를 던진다.
  Future<void> setLiked(String id, {required bool liked}) async {
    final ref = this.ref;
    if (!_liking.add(id)) return;
    _change(id, (story) => story.copyWith(liked: liked));
    try {
      await ref.read(feedRepositoryProvider).setLike((kind: FeedTargetKind.story, id: id), liked: liked);
    } catch (_) {
      if (ref.mounted) _change(id, (story) => story.copyWith(liked: !liked));
      rethrow;
    } finally {
      _liking.remove(id);
    }
  }

  /// 답한 뒤의 스티커로 바꾼다. [next]가 null이면 없앤다.
  void changeSticker(String storyId, String stickerId, StorySticker? next) => _change(
    storyId,
    (story) => story.copyWith(
      stickers: [
        for (final it in story.stickers)
          if (it.id != stickerId) it else ?next,
      ],
    ),
  );

  /// 스토리 하나의 스티커만 다시 받는다. 보고 있는 차례는 바꾸지 않는다.
  Future<void> reloadStickers(String storyId) async {
    final ref = this.ref;
    final groups = await ref.read(feedRepositoryProvider).getStories();
    final fresh = groups.expand((group) => group.stories).where((story) => story.id == storyId).firstOrNull;
    if (ref.mounted && fresh != null) _change(storyId, (story) => story.copyWith(stickers: fresh.stickers));
  }

  void _change(String storyId, Story Function(Story story) change) {
    if (state.value case final groups?) {
      put([
        for (final group in groups)
          StoryGroup(
            author: group.author,
            mine: group.mine,
            friend: group.friend,
            stories: [for (final story in group.stories) story.id == storyId ? change(story) : story],
          ),
      ]);
    }
  }
}

/// 스티커에 온 답. 올린 사람만 볼 수 있다.
final stickerAnswersProvider = AsyncNotifierProvider.autoDispose
    .family<StudentValueNotifier<List<StickerAnswer>>, List<StickerAnswer>?, ({String storyId, String stickerId})>(
      (key) =>
          StudentValueNotifier((ref) => ref.read(feedRepositoryProvider).getStickerAnswers(key.storyId, key.stickerId)),
    );

final storyViewersProvider = AsyncNotifierProvider.autoDispose
    .family<StudentValueNotifier<List<StoryViewer>>, List<StoryViewer>?, String>(
      (id) => StudentValueNotifier((ref) => ref.read(feedRepositoryProvider).getViewers(id)),
    );

final feedProfileProvider = AsyncNotifierProvider.autoDispose
    .family<StudentValueNotifier<FeedProfile>, FeedProfile?, String>(
      (memberId) => StudentValueNotifier((ref) => ref.read(feedRepositoryProvider).getProfile(memberId)),
    );

final friendCountProvider = AsyncNotifierProvider.autoDispose<StudentValueNotifier<int>, int?>(
  () => StudentValueNotifier((ref) => ref.read(feedRepositoryProvider).getFriendCount()),
);
