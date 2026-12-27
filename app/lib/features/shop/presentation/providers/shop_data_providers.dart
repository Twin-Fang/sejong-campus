import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../domain/entities/shop.dart';
import '../../shop_providers.dart';

// 학생마다 다른 자료라 모두 autoDispose이고, 로그인이 바뀌면 다시 받는다

final shopAreasProvider = FutureProvider.autoDispose<List<ShopArea>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(shopRepositoryProvider).getAreas();
});

/// 나누어 받는 목록.
abstract class ShopListNotifier<T> extends AsyncNotifier<ShopPage<T>> {
  Future<ShopPage<T>> fetch(int page);

  String idOf(T item);

  @override
  Future<ShopPage<T>> build() {
    ref.watch(sessionTokenProvider);
    return fetch(0);
  }

  /// 다음 쪽을 이어 붙인다.
  Future<void> loadMore() async {
    final now = state.requireValue, next = await fetch(now.nextPage);
    if (!ref.mounted) return;
    // 그 사이에 순서가 밀린 것은 한 번만 보인다
    final seen = {for (final item in now.items) idOf(item)};
    state = AsyncData((
      items: [...now.items, ...next.items.where((item) => !seen.contains(idOf(item)))],
      total: next.total,
      nextPage: next.nextPage,
      hasNext: next.hasNext,
    ));
  }
}

/// 추천 맛집. [ShopFilter]의 목록까지 같은지 보지 않으므로, 화면은 같은 조건이면 같은 값을 준다.
class ShopsNotifier extends ShopListNotifier<Shop> {
  ShopsNotifier(this.filter);

  final ShopFilter filter;

  @override
  Future<ShopPage<Shop>> fetch(int page) => ref.read(shopRepositoryProvider).getShops(filter, page);

  @override
  String idOf(Shop item) => item.id;
}

class ShopRequestsNotifier extends ShopListNotifier<ShopRequest> {
  ShopRequestsNotifier(this.filter);

  final ShopFilter filter;

  @override
  Future<ShopPage<ShopRequest>> fetch(int page) => ref.read(shopRepositoryProvider).getRequests(filter, page);

  @override
  String idOf(ShopRequest item) => item.id;
}

class SavedShopsNotifier extends ShopListNotifier<Shop> {
  @override
  Future<ShopPage<Shop>> fetch(int page) => ref.read(shopRepositoryProvider).getSaved(page);

  @override
  String idOf(Shop item) => item.id;
}

class ShopReviewsNotifier extends ShopListNotifier<ShopReview> {
  ShopReviewsNotifier(this.shopId);

  final String shopId;

  @override
  Future<ShopPage<ShopReview>> fetch(int page) => ref.read(shopRepositoryProvider).getReviews(shopId, page);

  @override
  String idOf(ShopReview item) => item.id;
}

final shopsProvider = AsyncNotifierProvider.autoDispose.family<ShopsNotifier, ShopPage<Shop>, ShopFilter>(
  ShopsNotifier.new,
);

/// 추천받는 중인 요청. 곧 끝나는 순서다.
final shopRequestsProvider = AsyncNotifierProvider.autoDispose
    .family<ShopRequestsNotifier, ShopPage<ShopRequest>, ShopFilter>(ShopRequestsNotifier.new);

final savedShopsProvider = AsyncNotifierProvider.autoDispose<SavedShopsNotifier, ShopPage<Shop>>(
  SavedShopsNotifier.new,
);

/// 학생들의 한 줄. 내 것이 맨 앞이다.
final shopReviewsProvider = AsyncNotifierProvider.autoDispose.family<ShopReviewsNotifier, ShopPage<ShopReview>, String>(
  ShopReviewsNotifier.new,
);

final myEndedRequestsProvider = FutureProvider.autoDispose<List<ShopRequest>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(shopRepositoryProvider).getMyEndedRequests();
});

final shopDealsProvider = FutureProvider.autoDispose<List<ShopDeal>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(shopRepositoryProvider).getDeals();
});

final shopDetailProvider = FutureProvider.autoDispose.family<ShopDetail, String>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(shopRepositoryProvider).getShop(id);
});

final shopRequestProvider = FutureProvider.autoDispose.family<ShopRequest, String>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(shopRepositoryProvider).getRequest(id);
});

/// 단체의 제휴. 맡은 학생에게는 숨긴 것도 온다.
final accountDealsProvider = FutureProvider.autoDispose.family<List<ShopDeal>, String>((ref, accountId) {
  ref.watch(sessionTokenProvider);
  return ref.watch(shopRepositoryProvider).getAccountDeals(accountId);
});

/// 요청, 한 줄, 제휴가 바뀐 뒤에 목록과 상세를 모두 다시 받는다.
void refreshShops(ProviderContainer container) {
  container
    ..invalidate(shopsProvider)
    ..invalidate(shopRequestsProvider)
    ..invalidate(savedShopsProvider)
    ..invalidate(shopReviewsProvider)
    ..invalidate(myEndedRequestsProvider)
    ..invalidate(shopDealsProvider)
    ..invalidate(shopDetailProvider)
    ..invalidate(shopRequestProvider)
    ..invalidate(accountDealsProvider);
}
