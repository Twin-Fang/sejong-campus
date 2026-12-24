import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../saves/presentation/providers/saves_provider.dart';
import '../../domain/entities/home_data.dart';
import '../../home_providers.dart';

/// 내 학과. 로그인하지 않았거나 내 정보를 못 읽어도 공개 공지는 보인다.
final _majorProvider = FutureProvider.autoDispose<String?>((ref) async {
  try {
    return (await ref.watch(meProvider.future))?.major;
  } catch (_) {
    return null;
  }
});

final closingTodayProvider = FutureProvider.autoDispose<List<ClosingNotice>>((ref) async {
  final major = await ref.watch(_majorProvider.future);
  final rows = await ref.watch(homeRepositoryProvider).getClosingToday();
  return [
    for (final row in rows)
      if (row.isFor(major)) row,
  ];
});

typedef UrgentNotice = ({Notice notice, String why});

/// 오늘 마감 가운데 첫 화면에 크게 보일 한 건. 저장한 공지, 관심 분야의 공지 순서이고 그 안에서는 먼저 닫히는 것이다.
/// 둘 다 아니면 null이다.
final urgentProvider = FutureProvider.autoDispose<UrgentNotice?>((ref) async {
  final me = await ref.watch(meProvider.future);
  if (me == null) return null;
  final closing = await ref.watch(closingTodayProvider.future);
  final saved = {for (final n in await ref.watch(savesProvider.future)) n.id};
  // 시각을 모르는 마감은 뒤로 간다
  final open = [
    for (final ClosingNotice(:notice) in closing)
      if (notice.applyEndTime == null || closesIn(notice.applyEndTime).isNotEmpty) notice,
  ]..sort((a, b) => (a.applyEndTime ?? '99').compareTo(b.applyEndTime ?? '99'));
  for (final notice in open) {
    if (saved.contains(notice.id)) return (notice: notice, why: '저장한 공지');
  }
  for (final notice in open) {
    if (me.interests.contains(notice.category)) return (notice: notice, why: '내 관심: ${notice.category.label}');
  }
  return null;
});

final upcomingProvider = FutureProvider.autoDispose<List<UpcomingNotice>>(
  (ref) => ref.watch(homeRepositoryProvider).getUpcoming(),
);

/// 지금 진행 중인 행사. 날짜만 있는 시작일은 그날 0시부터다.
final eventsNowProvider = FutureProvider.autoDispose<List<CampusEvent>>((ref) async {
  final events = await ref.watch(homeRepositoryProvider).getCampusEvents();
  final now = seoulNow().toIso8601String().substring(0, 16);
  return [
    for (final e in events)
      if (e.buildings.isNotEmpty && e.start.compareTo(now) <= 0) e,
  ];
});

final scheduleProvider = FutureProvider.autoDispose<List<ScheduleRow>>(
  (ref) => ref.watch(homeRepositoryProvider).getSchedule(),
);

typedef OpenList = ({OpenPage page, Map<NoticeCategory, int> counts, NoticeCategory? category});

final openListProvider = AsyncNotifierProvider.autoDispose<OpenListNotifier, OpenList>(OpenListNotifier.new);

class OpenListNotifier extends AsyncNotifier<OpenList> {
  String? _major;
  NoticeCategory? _category;
  int _loaded = 1;
  // 분야를 빠르게 바꾸면 늦게 온 앞의 응답은 버린다
  int _turn = 0;

  @override
  Future<OpenList> build() async {
    final turn = ++_turn;
    final repository = ref.watch(homeRepositoryProvider);
    final major = await ref.watch(_majorProvider.future);
    final counts = await repository.getOpenCategories(major);
    // 다시 받아도 고른 분야와 펼친 만큼은 그대로다. 학과가 바뀌었거나 그 분야가 비었으면 처음부터다
    if (major != _major || (_category != null && (counts[_category] ?? 0) == 0)) {
      _category = null;
      _loaded = 1;
    }
    _major = major;
    final category = _category;
    var page = await repository.getOpenPage(page: 0, category: category, department: major);
    for (var next = 1; next < _loaded; next++) {
      final more = await repository.getOpenPage(page: next, category: category, department: major);
      page = OpenPage([...page.rows, ...more.rows], more.total);
    }
    // 받는 사이에 분야를 골랐으면 그것을 둔다
    if (turn != _turn && state.hasValue) return state.requireValue;
    return (page: page, counts: counts, category: category);
  }

  /// 분야를 고른다. [more]면 고른 분야의 다음 쪽을 이어 붙인다. 실패하면 AppException을 던지고 목록은 그대로다.
  Future<void> load(NoticeCategory? category, {bool more = false}) async {
    final turn = ++_turn;
    final before = state.requireValue;
    final next = await ref
        .read(homeRepositoryProvider)
        .getOpenPage(page: more ? _loaded : 0, category: category, department: _major);
    if (!ref.mounted || turn != _turn) return;
    _loaded = more ? _loaded + 1 : 1;
    _category = category;
    state = AsyncData((
      page: more ? OpenPage([...before.page.rows, ...next.rows], next.total) : next,
      counts: before.counts,
      category: category,
    ));
  }
}

// 아래는 학생의 값이다. meProvider를 보므로 로그인이나 관심 분야가 바뀌면 다시 받는다

Future<T> _forStudent<T>(Ref ref, T none, Future<T> Function(Me me) load) async {
  final me = await ref.watch(meProvider.future);
  return me == null ? none : load(me);
}

final recommendationsProvider = FutureProvider.autoDispose<List<Recommendation>>(
  (ref) => _forStudent(ref, const [], (_) => ref.read(homeRepositoryProvider).getRecommendations()),
);

/// 공모전과 대외활동은 늦거나 실패할 수 있어 서로 따로 받는다.
final picksProvider = FutureProvider.autoDispose.family<List<ContestPick>, PickKind>(
  (ref, kind) => _forStudent(ref, const [], (_) => ref.read(homeRepositoryProvider).getPicks(kind)),
);

final activityProvider = FutureProvider.autoDispose<Activity?>((ref) {
  // 저장이 바뀌면 보던 값을 둔 채 다시 받는다
  ref.listen(savesRevisionProvider, (_, _) => ref.invalidateSelf());
  return _forStudent<Activity?>(ref, null, (_) => ref.read(homeRepositoryProvider).getActivity());
});
