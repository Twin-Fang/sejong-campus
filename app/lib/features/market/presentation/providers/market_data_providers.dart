import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../community/presentation/widgets/similar_posts.dart';
import '../../domain/entities/market_item.dart';
import '../../market_providers.dart';

// 학생마다 다른 자료라 모두 autoDispose이고, 로그인이 바뀌면 다시 받는다

typedef MarketFilter = ({MarketType type, ItemCategory? category, String query});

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
      .getItems(
        type: filter.type,
        category: filter.category,
        query: filter.query,
        page: page,
        // 서버가 먹는 시각 순서로 주지 않아 많이 받아서 화면이 줄을 세운다
        size: filter.type == MarketType.meal ? 100 : 20,
      );
}

/// type이 null이면 모든 종류다.
typedef SimilarFilter = ({MarketType? type, ItemCategory? category, String query});

final similarMarketItemsProvider = FutureProvider.autoDispose.family<List<MarketItem>, SimilarFilter>((ref, filter) {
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
    ..invalidate(joinedMarketItemsProvider);
  if (id != null) ref.invalidate(marketDetailProvider(id));
}
