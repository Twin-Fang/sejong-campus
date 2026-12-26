import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../domain/entities/gathering.dart';
import '../../gather_providers.dart';

// 학생마다 다른 자료라 모두 autoDispose이고, 로그인이 바뀌면 다시 받는다

const _pageSize = 20;
const _homeCount = 3;

/// 종류를 고르지 않았을 때의 묶음. 만날 시각이 정해진 종류, 나머지 종류, 모두.
enum GatherShelf { soon, fresh, all }

/// [type]을 고르면 [shelf]는 보지 않는다.
typedef GatherFilter = ({GatherShelf shelf, GatherType? type, String query});

List<GatherType> _typesOf(GatherFilter filter) => [
  for (final type in GatherType.values)
    if (filter.type != null
        ? type == filter.type
        : filter.shelf == GatherShelf.all || type.isMeeting == (filter.shelf == GatherShelf.soon))
      type,
];

final gatherListProvider = AsyncNotifierProvider.autoDispose.family<GatherListNotifier, Gatherings, GatherFilter>(
  GatherListNotifier.new,
);

class GatherListNotifier extends AsyncNotifier<Gatherings> {
  GatherListNotifier(this.filter);

  final GatherFilter filter;
  var _nextPage = 1;

  @override
  Future<Gatherings> build() {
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
    state = AsyncData((
      items: [...now.items, ...next.items.where((item) => !seen.contains(item.id))],
      total: next.total,
    ));
  }

  Future<Gatherings> _fetch(int page) => ref
      .read(gatherRepositoryProvider)
      .getItems(
        types: _typesOf(filter),
        query: filter.query,
        isSoonFirst: filter.type?.isMeeting ?? filter.shelf == GatherShelf.soon,
        page: page,
        size: _pageSize,
      );
}

/// 커뮤니티 첫 화면에 보일 글. 가장 먼저 만날 글 하나와 새 글이고, 한쪽이 모자라면 다른 쪽으로 채운다.
final homeGatheringsProvider = FutureProvider.autoDispose<List<Gathering>>((ref) async {
  ref.watch(sessionTokenProvider);
  final repository = ref.watch(gatherRepositoryProvider);
  final [soon, fresh] = await Future.wait([
    for (final shelf in const [GatherShelf.soon, GatherShelf.fresh])
      repository.getItems(
        types: _typesOf((shelf: shelf, type: null, query: '')),
        query: '',
        isSoonFirst: shelf == GatherShelf.soon,
        page: 0,
        size: _homeCount,
      ),
  ]);
  final spare = _homeCount - fresh.items.length;
  final meeting = soon.items.take(spare > 1 ? spare : 1).toList();
  return [...meeting, ...fresh.items.take(_homeCount - meeting.length)];
});

final taxiPlacesProvider = FutureProvider.autoDispose<List<TaxiPlace>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(gatherRepositoryProvider).getTaxiPlaces();
});

/// 가는 곳을 골랐을 때의 택시.
final taxisProvider = FutureProvider.autoDispose.family<TaxiList, String>((ref, destination) {
  ref.watch(sessionTokenProvider);
  return ref.watch(gatherRepositoryProvider).getTaxis(destination);
});

final myGatheringsProvider = FutureProvider.autoDispose<List<Gathering>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(gatherRepositoryProvider).getMine();
});

final joinedGatheringsProvider = FutureProvider.autoDispose<List<Gathering>>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(gatherRepositoryProvider).getJoined();
});

final gatherDetailProvider = FutureProvider.autoDispose.family<GatherDetail, String>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(gatherRepositoryProvider).getItem(id);
});

/// 글이 생기거나 바뀌거나 사라진 뒤에 목록을 모두 다시 받는다. [id]를 주면 그 글의 상세도 다시 받는다.
void refreshGather(WidgetRef ref, [String? id]) {
  ref
    ..invalidate(gatherListProvider)
    ..invalidate(homeGatheringsProvider)
    ..invalidate(taxisProvider)
    ..invalidate(myGatheringsProvider)
    ..invalidate(joinedGatheringsProvider);
  if (id != null) ref.invalidate(gatherDetailProvider(id));
}
