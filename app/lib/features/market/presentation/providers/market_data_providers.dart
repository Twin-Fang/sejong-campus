import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../domain/entities/market_community.dart';
import '../../domain/entities/market_item.dart';
import '../../market_providers.dart';

// 학생마다 다른 자료라 모두 autoDispose이고, 로그인이 바뀌면 다시 받는다

typedef MarketFilter = ({String query, bool onSaleOnly});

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

  Future<MarketItems> _fetch(int page) =>
      ref.read(marketRepositoryProvider).getItems(query: filter.query, onSaleOnly: filter.onSaleOnly, page: page);
}

final marketDetailProvider = FutureProvider.autoDispose.family<MarketDetail, String>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(marketRepositoryProvider).getItem(id);
});

final marketCommentsProvider = FutureProvider.autoDispose.family<List<MarketComment>, String>((ref, postId) {
  ref.watch(sessionTokenProvider);
  return ref.watch(marketRepositoryProvider).getComments(postId);
});

final marketSellerProvider = FutureProvider.autoDispose<MarketSeller>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(marketRepositoryProvider).getSeller();
});
