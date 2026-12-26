import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/event_remote_data_source.dart';
import 'data/repositories/event_repository_impl.dart';
import 'domain/entities/event.dart';
import 'domain/repositories/event_repository.dart';

final eventRepositoryProvider = Provider<EventRepository>(
  (ref) => EventRepositoryImpl(EventRemoteDataSource(ref.watch(dioProvider))),
);

final eventsProvider = FutureProvider.autoDispose<Events>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(eventRepositoryProvider).getEvents();
});

final eventOptionsProvider = FutureProvider.autoDispose<EventOptions>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(eventRepositoryProvider).getOptions();
});

/// 고치는 화면이 한 번 받는 행사. 신청하는 화면은 시계를 맞추느라 따로 갖는다.
final eventToEditProvider = FutureProvider.autoDispose.family<CampusEvent, String>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(eventRepositoryProvider).getEvent(id);
});

/// 끝난 행사와 내가 맡은 행사.
enum EventList { past, hosted }

final eventListProvider = AsyncNotifierProvider.autoDispose
    .family<PagedNotifier<EventSummary>, Paged<EventSummary>, EventList>(
      (list) => PagedNotifier(
        (repository, page) => switch (list) {
          EventList.past => repository.getPast(page),
          EventList.hosted => repository.getHosted(page),
        },
        (event) => event.id,
      ),
    );

typedef PeopleQuery = ({String eventId, String query});

/// 이름이나 학과로 찾은 신청한 사람.
final eventPeopleProvider = AsyncNotifierProvider.autoDispose
    .family<PagedNotifier<EventPerson>, Paged<EventPerson>, PeopleQuery>(
      (it) => PagedNotifier((repository, page) => repository.getPeople(it.eventId, it.query, page), (one) => one.id),
    );

/// 한 쪽씩 이어 받는 목록.
class PagedNotifier<T> extends AsyncNotifier<Paged<T>> {
  PagedNotifier(this._load, this._idOf);

  final Future<Paged<T>> Function(EventRepository repository, int page) _load;
  final String Function(T row) _idOf;
  int _page = 0;

  @override
  Future<Paged<T>> build() {
    ref.watch(sessionTokenProvider);
    _page = 0;
    return _load(ref.watch(eventRepositoryProvider), 0);
  }

  Future<void> loadMore() async {
    final more = await _load(ref.read(eventRepositoryProvider), _page + 1);
    if (!ref.mounted) return;
    _page++;
    // 보는 동안 새로 생긴 것이 있으면 앞의 줄이 다음 쪽에 한 번 더 온다
    final rows = state.requireValue.rows, known = {...rows.map(_idOf)};
    state = AsyncData((
      rows: [...rows, ...more.rows.where((row) => !known.contains(_idOf(row)))],
      hasMore: more.hasMore,
    ));
  }

  /// 바뀐 한 줄만 고친다.
  void replace(T changed) {
    final before = state.value;
    if (before == null) return;
    state = AsyncData((
      rows: [for (final row in before.rows) _idOf(row) == _idOf(changed) ? changed : row],
      hasMore: before.hasMore,
    ));
  }
}
