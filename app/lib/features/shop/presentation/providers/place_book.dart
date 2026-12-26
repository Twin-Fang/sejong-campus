import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/search_text.dart';
import '../../domain/entities/place.dart';
import '../../domain/entities/shop.dart';
import '../../shop_providers.dart';

// 서버가 한 번에 다시 찾아 주는 수, 이름으로 거를 때 한 번에 받는 장소의 수
const liveBatch = 20;
const _maxPlaceIds = 100;

// 카카오가 답하지 않아도 목록은 보여야 한다
const _patience = Duration(seconds: 6);

/// 화면이 지금까지 받은 가게. [lost]는 이름을 받지 못한 가게의 번호이고, 검색어를 대신 보인다.
typedef FoundPlaces = ({Map<String, Place> places, Map<String, LiveState> lost});

const FoundPlaces _nothing = (places: {}, lost: {});

/// 카카오맵에서 받은 가게를 앱이 켜져 있는 동안만 들고 있는다. 같은 것을 거듭 묻지 않으려고 두고, 로그인이 바뀌면 바로 지운다.
/// 기기 저장소, 로그, 이용 통계에 남기지 않는다.
final placeBookProvider = NotifierProvider<PlaceBook, FoundPlaces>(PlaceBook.new);

class PlaceBook extends Notifier<FoundPlaces> {
  final _searches = <(String, int), Future<PlacePage>>{};
  final _asking = <String>{};

  /// 로그인이 바뀔 때마다 는다. 앞 학생이 물은 답이 늦게 와도 담지 않는다.
  int _turn = 0;

  @override
  FoundPlaces build() {
    final session = ref.watch(sessionStoreProvider);
    void forget() {
      _turn++;
      _searches.clear();
      _asking.clear();
      state = _nothing;
    }

    session.addListener(forget);
    ref.onDispose(() => session.removeListener(forget));
    return _nothing;
  }

  /// 가게들의 이름과 위치를 한 번에 물어본다. 이미 받았거나 묻는 중인 것은 빼고, 답을 받지 못했던 것은 [again]일 때만 다시 묻는다.
  Future<void> bring(Iterable<Shop> shops, {bool again = false}) async {
    final ids = [
      for (final shop in shops)
        if (!state.places.containsKey(shop.placeId) &&
            !_asking.contains(shop.id) &&
            switch (state.lost[shop.id]) {
              null => true,
              LiveState.failed => again,
              _ => false,
            })
          shop.id,
    ];
    if (ids.isEmpty) return;
    final turn = _turn;
    _asking.addAll(ids);
    var found = <LiveShop>[];
    try {
      found = await ref.read(shopRepositoryProvider).findLive(ids);
    } on Exception {
      // 이름 자리에 검색어를 보이면 된다
    }
    if (turn != _turn) return;
    _asking.removeAll(ids);
    final byId = {for (final it in found) it.shopId: it};
    state = (
      places: {
        ...state.places,
        for (final it in found)
          if (it.place case final place?) place.placeId: place,
      },
      lost: {
        for (final MapEntry(:key, :value) in state.lost.entries)
          if (!ids.contains(key)) key: value,
        for (final id in ids)
          if (byId[id]?.place == null) id: byId[id]?.state ?? LiveState.failed,
      },
    );
  }

  /// 카카오맵에서 찾는다. 같은 말은 한 번만 묻는다. 한 쪽에 15곳이고 45곳까지 나온다.
  Future<PlacePage> search(String query, [int page = 1]) => _searches[(query, page)] ??= _search(query, page);

  Future<PlacePage> _search(String query, int page) async {
    final turn = _turn;
    try {
      final found = await ref.read(shopRepositoryProvider).searchPlaces(query, page);
      if (turn == _turn) {
        state = (places: {...state.places, for (final place in found.places) place.placeId: place}, lost: state.lost);
      }
      return found;
    } on Exception {
      if (turn == _turn) _searches.remove((query, page))?.ignore();
      rethrow;
    }
  }

  Stream<Place> _searchAll(String query) async* {
    for (var page = 1; ; page++) {
      final found = await search(query, page);
      yield* Stream.fromIterable(found.places);
      if (!found.hasNext) return;
    }
  }

  /// 저장한 말로 다시 찾는다. 가게의 번호가 아직 없는 화면(적는 화면)에서 쓴다.
  Future<Place?> find(PlaceKey key) async {
    if (state.places[key.placeId] case final place?) return place;
    await for (final place in _searchAll(key.query)) {
      if (place.placeId == key.placeId) return place;
    }
    return null;
  }

  /// 친 말로 찾은 장소의 번호를 모두 준다. 카카오는 45곳까지만 주므로, 이미 이름을 받은 가게 가운데 맞는 것도 더한다.
  Future<List<String>> findIds(String query) async {
    final found = await _searchAll(query).map((place) => place.placeId).toList().timeout(_patience);
    final matches = searchMatcher(query);
    return {
      ...found,
      for (final place in state.places.values)
        if (matches([place.name])) place.placeId,
    }.take(_maxPlaceIds).toList();
  }
}

/// 가게 하나를 화면에 어떻게 보일지. [place]가 null이고 [isLost]면 이름 자리에 검색어를 보이고, 아니면 받는 중이다.
typedef ShownPlace = ({Place? place, bool isLost});

final shownPlaceProvider = Provider.autoDispose.family<ShownPlace, ({String shopId, String placeId})>((ref, key) {
  final (:places, :lost) = ref.watch(placeBookProvider);
  return (place: places[key.placeId], isLost: lost.containsKey(key.shopId));
});
