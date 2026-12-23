import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../domain/entities/showcase.dart';
import '../../showcase_providers.dart';

final showcaseListProvider = FutureProvider.autoDispose<ShowcaseList>(
  (ref) => ref.watch(showcaseRepositoryProvider).getShowcases(),
);

final showcaseDetailProvider = FutureProvider.autoDispose.family<Showcase, String>(
  (ref, id) => ref.watch(showcaseRepositoryProvider).getShowcase(id),
);

/// 내 신청. 로그인이 바뀌면 다시 받는다.
final myShowcasesProvider = FutureProvider.autoDispose<List<MyShowcase>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(showcaseRepositoryProvider).getMine();
});
