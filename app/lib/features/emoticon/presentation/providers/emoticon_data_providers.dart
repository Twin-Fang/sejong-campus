import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../domain/entities/emoticon.dart';
import '../../emoticon_providers.dart';

/// 둘러보는 묶음. 끝까지 내리면 [EmoticonPacksNotifier.loadMore]로 이어 받는다.
final emoticonPacksProvider = AsyncNotifierProvider.autoDispose
    .family<EmoticonPacksNotifier, EmoticonPackPage, EmoticonSort>(EmoticonPacksNotifier.new);

class EmoticonPacksNotifier extends AsyncNotifier<EmoticonPackPage> {
  EmoticonPacksNotifier(this._sort);

  final EmoticonSort _sort;
  int _page = 0;

  @override
  Future<EmoticonPackPage> build() {
    ref.watch(sessionTokenProvider);
    _page = 0;
    return ref.watch(emoticonRepositoryProvider).getPacks(_sort, 0);
  }

  Future<void> loadMore() async {
    final now = state.value;
    if (now == null || now.packs.length >= now.total) return;
    final next = await ref.read(emoticonRepositoryProvider).getPacks(_sort, _page + 1);
    if (!ref.mounted) return;
    _page++;
    // 그사이 새 묶음이 나와 한 칸씩 밀렸으면 같은 것이 또 올 수 있다
    final packs = {for (final pack in now.packs) pack.id: pack, for (final pack in next.packs) pack.id: pack};
    state = AsyncData((packs: [...packs.values], total: next.packs.isEmpty ? packs.length : next.total));
  }
}

final emoticonPackProvider = FutureProvider.autoDispose.family<EmoticonPack, String>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(emoticonRepositoryProvider).getPack(id);
});

/// 채팅에서 쓸 수 있는 묶음.
final usableEmoticonsProvider = FutureProvider.autoDispose<List<EmoticonPack>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(emoticonRepositoryProvider).getUsable();
});

/// 내가 만들어 신청한 묶음.
final emoticonApplicationsProvider = FutureProvider.autoDispose<List<MyEmoticonPack>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(emoticonRepositoryProvider).getApplications();
});

/// 받거나 빼거나 순서를 바꾼 뒤에 부른다.
void refreshReceived(WidgetRef ref) {
  ref.invalidate(usableEmoticonsProvider);
  ref.invalidate(emoticonPacksProvider);
}
