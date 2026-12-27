import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../community/community_providers.dart';
import '../../../community/domain/entities/moderation.dart';
import '../../../community/presentation/widgets/similar_posts.dart';
import '../../domain/entities/market_item.dart';
import '../../market_providers.dart';

// 학생마다 다른 자료라 모두 autoDispose이고, 로그인이 바뀌면 다시 받는다

/// type이 null이면 모든 종류다.
typedef MarketFilter = ({MarketType? type, ItemCategory? category, String query});

final marketListProvider = AsyncNotifierProvider.autoDispose.family<MarketListNotifier, MarketItems, MarketFilter>(
  MarketListNotifier.new,
);

class MarketListNotifier extends AsyncNotifier<MarketItems> {
  MarketListNotifier(this.filter);

  final MarketFilter filter;
  var _nextPage = 1;

  @override
  Future<MarketItems> build() {
    ref.watch(sessionTokenProvider);
    _nextPage = 1;
    return _fetch(0);
  }

  /// 다음 장을 이어 붙인다.
  Future<void> loadMore() async {
    final now = state.requireValue;
    final next = await _fetch(_nextPage);
    if (!ref.mounted) return;
    _nextPage++;
    // 그 사이에 새 글이 올라와 밀린 글은 한 번만 보인다
    final seen = {for (final item in now.items) item.id};
    state = AsyncData(
      MarketItems(items: [...now.items, ...next.items.where((item) => !seen.contains(item.id))], total: next.total),
    );
  }

  Future<MarketItems> _fetch(int page) => ref
      .read(marketRepositoryProvider)
      .getItems(type: filter.type, category: filter.category, query: filter.query, page: page, size: 20);
}

final similarMarketItemsProvider = FutureProvider.autoDispose.family<List<MarketItem>, MarketFilter>((ref, filter) {
  ref.watch(sessionTokenProvider);
  return ref
      .watch(marketRepositoryProvider)
      .getSimilarItems(type: filter.type, category: filter.category, query: filter.query)
      .timeout(similarTimeout);
});

final myMarketItemsProvider = FutureProvider.autoDispose<List<MarketItem>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(marketRepositoryProvider).getMine();
});

final joinedMarketItemsProvider = FutureProvider.autoDispose<List<MarketItem>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(marketRepositoryProvider).getJoined();
});

final likedMarketItemsProvider = FutureProvider.autoDispose<List<MarketItem>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(marketRepositoryProvider).getLiked();
});

/// 글 보기 아래의 비슷한 글.
final itemsLikeProvider = FutureProvider.autoDispose.family<List<MarketItem>, String>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(marketRepositoryProvider).getItemsLike(id);
});

/// 이 기기에서 바꾼 관심. 받은 글의 값보다 먼저다. 화면마다 다시 받지 않아도 하트와 수가 함께 바뀐다.
final marketLikesProvider = NotifierProvider<MarketLikes, Map<String, bool>>(MarketLikes.new);

class MarketLikes extends Notifier<Map<String, bool>> {
  final _sending = <String>{};

  @override
  Map<String, bool> build() {
    ref.watch(sessionTokenProvider);
    return const {};
  }

  /// 바로 바꾸고 요청이 실패하면 되돌린다. 보내는 중인 글은 다시 받지 않는다.
  Future<void> set(String id, {required bool liked}) async {
    if (!_sending.add(id)) return;
    final before = state;
    state = {...before, id: liked};
    try {
      await ref.read(communityRepositoryProvider).setLike((kind: TargetKind.post, id: id), liked: liked);
    } catch (_) {
      state = {...state}..remove(id);
      if (before[id] case final kept?) state = {...state, id: kept};
      rethrow;
    } finally {
      _sending.remove(id);
    }
  }
}

extension WatchLikes on WidgetRef {
  /// 지금 보일 관심과 그 수.
  ({bool liked, int count}) watchLikes(MarketItem item) {
    final liked = watch(marketLikesProvider.select((likes) => likes[item.id])) ?? item.liked;
    return (liked: liked, count: item.likeCount + (liked ? 1 : 0) - (item.liked ? 1 : 0));
  }
}

final marketDetailProvider = FutureProvider.autoDispose.family<MarketDetail, String>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(marketRepositoryProvider).getItem(id);
});

/// 글이 생기거나 바뀌거나 사라진 뒤에 목록을 모두 다시 받는다. [id]를 주면 그 글의 상세도 다시 받는다.
void refreshMarket(WidgetRef ref, [String? id]) {
  ref
    ..invalidate(marketListProvider)
    ..invalidate(similarMarketItemsProvider)
    ..invalidate(myMarketItemsProvider)
    ..invalidate(joinedMarketItemsProvider)
    ..invalidate(likedMarketItemsProvider);
  if (id != null) ref.invalidate(marketDetailProvider(id));
}
