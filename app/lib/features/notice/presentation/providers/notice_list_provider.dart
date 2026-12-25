import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/notice.dart';
import '../../domain/entities/notice_category.dart';
import '../../notice_providers.dart';

/// 지금까지 받은 공지. [nextPage]가 null이면 끝까지 받았다.
typedef NoticeFeed = ({List<Notice> items, int? nextPage});

/// 분류별 공지 목록. null은 모든 분류다.
final noticeListProvider = AsyncNotifierProvider.autoDispose.family<NoticeListNotifier, NoticeFeed, NoticeCategory?>(
  NoticeListNotifier.new,
);

class NoticeListNotifier extends AsyncNotifier<NoticeFeed> {
  NoticeListNotifier(this.category);

  final NoticeCategory? category;
  Future<void>? _loadingMore;

  @override
  Future<NoticeFeed> build() async {
    final first = await ref.watch(noticeRepositoryProvider).getNotices(category: category, page: 0);
    return (items: first.items, nextPage: first.hasMore ? 1 : null);
  }

  /// 다음 쪽을 이어 붙인다. 받는 중에 또 부르면 함께 기다린다. 실패하면 AppException을 던지고 받은 목록은 둔다.
  Future<void> loadMore() => _loadingMore ??= _loadNext().whenComplete(() => _loadingMore = null);

  Future<void> _loadNext() async {
    final now = state.requireValue;
    final page = now.nextPage;
    if (page == null) return;
    final next = await ref.read(noticeRepositoryProvider).getNotices(category: category, page: page);
    // 받는 사이에 처음부터 다시 받았으면 버린다
    if (!ref.mounted || state.isLoading || !identical(state.value, now)) return;
    // 그 사이에 새 공지가 올라와 밀린 공지는 한 번만 보인다
    final seen = {for (final notice in now.items) notice.id};
    state = AsyncData((
      items: [...now.items, ...next.items.where((notice) => !seen.contains(notice.id))],
      nextPage: next.hasMore ? page + 1 : null,
    ));
  }
}
